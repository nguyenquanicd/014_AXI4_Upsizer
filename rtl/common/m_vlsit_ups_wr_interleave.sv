/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Sonnet 5.5 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-10-28
 * Description  : W path of the AXI3 upsizer with write data interleave (OP-009, REQ-FUNC-018,
 *                DEC-029). The S-side W beat goes into a register slice; WREADY is 1 when the
 *                slice has room and an AW is pending or a context is active, so it depends on
 *                registers only. Step 1, the lookup: the beat finds its context, the active one
 *                with the same ID, or, when there is none and one is free, a new context bound to
 *                the oldest pending AW with the same AWID (found in the pending store, then taken
 *                out of it). A beat that finds no context stays in the slice. The ID compares of a
 *                beat are done in the cycle before it reaches this step and their results are
 *                registers. Each context holds the state of its next beat (slot, end-of-word flag,
 *                last-beat flag), calculated in the cycle before; the pending store holds the
 *                state of the first two beats, so a new context needs no calculation either. The
 *                context advances in this step and is released with the last beat of its
 *                transaction (o_txn_done). Step 2, the merge: the beat is put into its slot of the
 *                accumulation register of its context, or gives the M beat when its M word is
 *                complete; it waits there when the W slice is busy. M beats of different contexts
 *                come in the order of completion with the WID of the context. The converted AW is
 *                kept in its context and is given out for one cycle when the beat of its first M
 *                beat enters step 2, so the M-side AW order is always the order of the first data
 *                items (IHI 0022B 8.5) and a busy AW channel never stalls the data. The registers
 *                other than the valid flags have no reset and are read only while the flag is 1
 *                (SEQ-04).
 */
`timescale 1ns/1ps

module m_vlsit_ups_wr_interleave #(
  // Parameter Description: data width of the subordinate side.
  // Parameter values: a power of 2 of 8 to 512; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_S_DATA_W = 32,
  // Parameter Description: data width of the manager side. Larger than PARA_AXI_S_DATA_W.
  // Parameter values: a power of 2 of 16 to 1024; default is 128.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_M_DATA_W = 128,
  // Parameter Description: width of the AXI ID fields.
  // Parameter values: 1 or more; default is 4.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 4,
  // Parameter Description: width of the burst length field: 8 for AXI4, 4 for AXI3.
  // Parameter values: 4 or 8; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_LEN_W = 8,
  // Parameter Description: number of write contexts: the number of write transactions whose data
  // may be interleaved. At most PARA_AXI_WR_OUTSTANDING_DEPTH.
  // Parameter values: 1 or more; default is 2.
  // Parameter unit: count
  parameter logic [31:0] PARA_AXI_WR_INTERLEAVE_DEPTH = 2,
  // Parameter Description: width of the converted AW payload kept until the first M beat.
  // Parameter values: 1 or more; default is 64.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AW_PAYLOAD_W = 64,
  localparam logic [31:0] LPARA_RATIO = PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W,
  localparam logic [31:0] LPARA_RATIO_LOG2 = $clog2(PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W),
  localparam logic [31:0] LPARA_S_BYTES_LOG2 = $clog2(PARA_AXI_S_DATA_W / 8),
  localparam logic [31:0] LPARA_M_BYTES_LOG2 = $clog2(PARA_AXI_M_DATA_W / 8),
  localparam logic [31:0] LPARA_ADDR_LOW_W = (LPARA_M_BYTES_LOG2 > (LPARA_S_BYTES_LOG2 + 4)) ? LPARA_M_BYTES_LOG2 : (LPARA_S_BYTES_LOG2 + 4),
  localparam logic [31:0] LPARA_S_STRB_W = PARA_AXI_S_DATA_W / 8,
  localparam logic [31:0] LPARA_M_STRB_W = PARA_AXI_M_DATA_W / 8,
  localparam logic [31:0] LPARA_STATE_W = 6 + (3 * LPARA_ADDR_LOW_W) + PARA_AXI_LEN_W,
  localparam logic [31:0] LPARA_IN_W = PARA_AXI_ID_W + PARA_AXI_S_DATA_W + LPARA_S_STRB_W
) (
  // Clock and reset
  input  wire                          i_clk_axi,
  input  wire                          i_rst_n_axi,

  // Pending store
  input  wire                          i_pend_any,
  output logic [PARA_AXI_ID_W-1:0]     o_find_id,
  output logic                         o_nxt_load,
  output logic [PARA_AXI_ID_W-1:0]     o_nxt_id,
  input  wire                          i_find_hit,
  input  wire  [LPARA_RATIO_LOG2-1:0]  i_find_slot,
  input  wire                          i_find_word_last,
  input  wire                          i_find_last,
  input  wire  [LPARA_STATE_W-1:0]     i_find_state,
  input  wire  [PARA_AW_PAYLOAD_W-1:0] i_find_aw,
  output logic                         o_take_en,

  // Manager-side AW, issued when the first M beat of its transaction is complete; always taken
  // (the write path reserves a place in the AW queue when it accepts the AW)
  output logic                         o_aw_valid,
  output logic [PARA_AW_PAYLOAD_W-1:0] o_aw_data,

  // Subordinate-side W beat
  input  wire                          i_wvalid,
  input  wire  [PARA_AXI_ID_W-1:0]     i_wid,
  input  wire  [PARA_AXI_S_DATA_W-1:0] i_wdata,
  input  wire  [LPARA_S_STRB_W-1:0]    i_wstrb,
  output logic                         o_wready,

  // Manager-side W beat (to the W slice)
  output logic                         o_beat_valid,
  output logic [PARA_AXI_ID_W-1:0]     o_beat_id,
  output logic [PARA_AXI_M_DATA_W-1:0] o_beat_data,
  output logic [LPARA_M_STRB_W-1:0]    o_beat_strb,
  output logic                         o_beat_last,
  input  wire                          i_beat_ready,

  // Transaction status
  output logic                         o_txn_done
);
  // Internal signal declarations: the input slice
  logic                          w_gate;
  logic                          w_in_ready;
  logic                          w_in_valid;
  logic [PARA_AXI_ID_W-1:0]      w_in_id;
  logic [PARA_AXI_S_DATA_W-1:0]  w_in_data;
  logic [LPARA_S_STRB_W-1:0]     w_in_strb;
  logic [PARA_AXI_ID_W-1:0]      reg_skid_id;
  logic [PARA_AXI_ID_W-1:0]      w_nxt_id;
  logic                          w_nxt_load;
  logic                          w_nxt_same;

  // Internal signal declarations: the write contexts. The state vector is the one of
  // m_vlsit_ups_beat_first and belongs to the next beat of the context.
  logic [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0] reg_ctx_valid;
  logic [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0] reg_ctx_aw_sent;
  logic [PARA_AXI_ID_W-1:0]      reg_ctx_id       [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0];
  logic [LPARA_STATE_W-1:0]      reg_ctx_state    [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0];
  logic [PARA_AW_PAYLOAD_W-1:0]  reg_ctx_aw       [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0];
  logic [PARA_AXI_M_DATA_W-1:0]  reg_ctx_acc_data [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0];
  logic [LPARA_M_STRB_W-1:0]     reg_ctx_acc_strb [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0];

  // Internal signal declarations: step 1, the lookup
  logic [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0] reg_ctx_match;
  logic [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0] w_ctx_free;
  logic                          w_any_match;
  logic                          w_step_en;
  logic                          w_start;
  logic                          w_go;
  logic [LPARA_RATIO_LOG2-1:0]   w_slot;
  logic                          w_word_last;
  logic                          w_last;
  logic                          w_aw_sent;
  logic [PARA_AW_PAYLOAD_W-1:0]  w_aw;

  // Internal signal declarations: step 2, the merge
  logic                          reg_mrg_valid;
  logic [PARA_AXI_WR_INTERLEAVE_DEPTH-1:0] reg_mrg_ctx;
  logic                          reg_mrg_new;
  logic [LPARA_RATIO_LOG2-1:0]   reg_mrg_slot;
  logic                          reg_mrg_word_last;
  logic                          reg_mrg_last;
  logic [PARA_AXI_ID_W-1:0]      reg_mrg_id;
  logic [PARA_AXI_S_DATA_W-1:0]  reg_mrg_data;
  logic [LPARA_S_STRB_W-1:0]     reg_mrg_strb;
  logic                          reg_aw_valid;
  logic [PARA_AW_PAYLOAD_W-1:0]  reg_aw;
  logic                          w_mrg_ready;
  logic [LPARA_RATIO-1:0]        w_slot_dec;
  logic [PARA_AXI_M_DATA_W-1:0]  w_acc_data;
  logic [LPARA_M_STRB_W-1:0]     w_acc_strb;
  logic [PARA_AXI_M_DATA_W-1:0]  w_data_merged;
  logic [LPARA_M_STRB_W-1:0]     w_strb_merged;

  // S-side ready: the input slice has room, and an AW is pending or a context is active. Only
  // registers drive it (no dependence on i_wvalid).
  assign w_gate   = i_pend_any | (|reg_ctx_valid);
  assign o_wready = w_in_ready & w_gate;

  // Next beat of the input slice: the slice takes a new beat into its output when it is empty or
  // its beat goes on, from the skid register when that is in use (its ready is 0), else from the
  // input. The copy of the skid ID follows the input while the slice is ready.
  assign w_nxt_load = ~w_in_valid | w_go;
  assign w_nxt_id   = w_in_ready ? i_wid : reg_skid_id;
  assign w_nxt_same = (w_nxt_id == w_in_id);

  // Copy of the ID in the skid register of the input slice, resetless as that register.
  always_ff @(posedge i_clk_axi) begin : p_ff_skid_id
    if (w_in_ready)
      reg_skid_id <= i_wid;
  end

  // Lookup result: a context exists for the beat when one has its ID, or when a free context can
  // bind the oldest pending AW with that ID. The beat goes on when step 2 can take it.
  assign w_any_match = |reg_ctx_match;
  assign w_step_en   = w_in_valid & w_mrg_ready;
  assign w_start     = w_step_en & ~w_any_match & i_find_hit & ~(&reg_ctx_valid);
  assign w_go        = w_start | (w_step_en & w_any_match);

  // Step 2 is free, or its beat leaves: a beat that completes an M word needs the W slice. The AW
  // channel never stalls it.
  assign w_mrg_ready = ~reg_mrg_valid | ~reg_mrg_word_last | i_beat_ready;

  // Output mapping.
  assign o_find_id    = w_in_id;
  assign o_nxt_load   = w_nxt_load;
  assign o_nxt_id     = w_nxt_id;
  assign o_take_en    = w_start;
  assign o_txn_done   = w_go & w_last;
  assign o_aw_valid   = reg_aw_valid;
  assign o_aw_data    = reg_aw;
  assign o_beat_valid = reg_mrg_valid & reg_mrg_word_last;
  assign o_beat_id    = reg_mrg_id;
  assign o_beat_data  = w_data_merged;
  assign o_beat_strb  = w_strb_merged;
  assign o_beat_last  = reg_mrg_last;

  // Beat fields of step 1: AND-OR select of the matching context; a beat that starts a context
  // takes the fields of the first beat from the pending entry. The slot is in the low address,
  // which starts at bit 2 of the state.
  always_comb begin : p_com_sel
    w_slot      = i_find_slot & {LPARA_RATIO_LOG2{~w_any_match}};
    w_word_last = i_find_word_last & ~w_any_match;
    w_last      = i_find_last & ~w_any_match;
    w_aw_sent   = 1'b0;
    w_aw        = i_find_aw & {PARA_AW_PAYLOAD_W{~w_any_match}};
    for (int ctx = 0; ctx < PARA_AXI_WR_INTERLEAVE_DEPTH; ctx++) begin
      w_slot      = w_slot | (reg_ctx_state[ctx][2 + LPARA_S_BYTES_LOG2 +: LPARA_RATIO_LOG2] & {LPARA_RATIO_LOG2{reg_ctx_match[ctx]}});
      w_word_last = w_word_last | (reg_ctx_state[ctx][1] & reg_ctx_match[ctx]);
      w_last      = w_last | (reg_ctx_state[ctx][0] & reg_ctx_match[ctx]);
      w_aw_sent   = w_aw_sent | (reg_ctx_aw_sent[ctx] & reg_ctx_match[ctx]);
      w_aw        = w_aw | (reg_ctx_aw[ctx] & {PARA_AW_PAYLOAD_W{reg_ctx_match[ctx]}});
    end
  end

  // Valid flags of step 2 and of the AW that goes with the first M beat: control state, reset to 0.
  // The AW is given out for one cycle, also when its beat waits for the W slice.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_mrg_ctrl
    if (!i_rst_n_axi) begin
      reg_mrg_valid <= 1'b0;
      reg_aw_valid  <= 1'b0;
    end else begin
      if (w_mrg_ready)
        reg_mrg_valid <= w_go;
      reg_aw_valid <= w_go & w_word_last & ~w_aw_sent;
    end
  end

  // Payload of step 2, resetless: used only while the valid flags are 1.
  always_ff @(posedge i_clk_axi) begin : p_ff_mrg_payload
    if (w_mrg_ready) begin
      reg_mrg_ctx       <= w_any_match ? reg_ctx_match : w_ctx_free;
      reg_mrg_new       <= ~w_any_match;
      reg_mrg_slot      <= w_slot;
      reg_mrg_word_last <= w_word_last;
      reg_mrg_last      <= w_last;
      reg_mrg_id        <= w_in_id;
      reg_mrg_data      <= w_in_data;
      reg_mrg_strb      <= w_in_strb;
      reg_aw            <= w_aw;
    end
  end

  // Slot decode: one write enable per slot (one-hot).
  assign w_slot_dec = $bits(w_slot_dec)'(1'b1) << reg_mrg_slot;

  // Merge: the beat replaces the data and the strobes of its slot in the accumulation register of
  // its context; the first beat of a transaction starts from zero.
  always_comb begin : p_com_merge
    w_acc_data = '0;
    w_acc_strb = '0;
    for (int ctx = 0; ctx < PARA_AXI_WR_INTERLEAVE_DEPTH; ctx++) begin
      w_acc_data = w_acc_data | (reg_ctx_acc_data[ctx] & {PARA_AXI_M_DATA_W{reg_mrg_ctx[ctx] & ~reg_mrg_new}});
      w_acc_strb = w_acc_strb | (reg_ctx_acc_strb[ctx] & {LPARA_M_STRB_W{reg_mrg_ctx[ctx] & ~reg_mrg_new}});
    end
    w_data_merged = w_acc_data;
    w_strb_merged = w_acc_strb;
    for (int slt = 0; slt < LPARA_RATIO; slt++) begin
      if (w_slot_dec[slt]) begin
        w_data_merged[slt*PARA_AXI_S_DATA_W +: PARA_AXI_S_DATA_W] = reg_mrg_data;
        w_strb_merged[slt*LPARA_S_STRB_W +: LPARA_S_STRB_W]       = reg_mrg_strb;
      end
    end
  end

  // One register set per context. Step 1 binds it or advances its state; step 2 updates its
  // accumulation register.
  for (genvar gen_idx = 0; gen_idx < PARA_AXI_WR_INTERLEAVE_DEPTH; gen_idx++) begin : gen_ctx
    logic                     w_bind;
    logic                     w_advance;
    logic                     w_acc_upd;
    logic                     w_match_nxt;
    logic [LPARA_STATE_W-1:0] w_state_nxt;

    // Match of the next beat of the slice: with the ID that the context gets when it starts with
    // the current beat, else with its own ID while it stays active. A beat that waits keeps its
    // match, because only the beat in this step changes a context.
    always_comb begin : p_com_match
      w_match_nxt = reg_ctx_match[gen_idx];
      if (w_nxt_load) begin
        case ({w_bind, w_advance})
          2'b10:   w_match_nxt = ~i_find_last & w_nxt_same;
          2'b01:   w_match_nxt = ~reg_ctx_state[gen_idx][0] & (reg_ctx_id[gen_idx] == w_nxt_id);
          default: w_match_nxt = reg_ctx_valid[gen_idx] & (reg_ctx_id[gen_idx] == w_nxt_id);
        endcase
      end
    end

    // Match register, resetless: read only while the slice holds a beat.
    always_ff @(posedge i_clk_axi) begin : p_ff_match
      reg_ctx_match[gen_idx] <= w_match_nxt;
    end

    if (gen_idx == 0) begin : gen_first
      // The first context is taken when it is free.
      assign w_ctx_free[gen_idx] = ~reg_ctx_valid[gen_idx];
    end else begin : gen_other
      // The free context with the lowest index is taken (one-hot).
      assign w_ctx_free[gen_idx] = ~reg_ctx_valid[gen_idx] & (&reg_ctx_valid[gen_idx-1:0]);
    end

    // Update selects: this context starts with the beat, converts it, or keeps its merged data.
    assign w_bind    = w_start & w_ctx_free[gen_idx];
    assign w_advance = w_step_en & reg_ctx_match[gen_idx];
    assign w_acc_upd = reg_mrg_valid & w_mrg_ready & reg_mrg_ctx[gen_idx];

    // Valid flag of the context: control state, reset to 0. A transaction of one beat never makes
    // its context active.
    always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_valid
      if (!i_rst_n_axi)
        reg_ctx_valid[gen_idx] <= 1'b0;
      else if (w_bind)
        reg_ctx_valid[gen_idx] <= ~i_find_last;
      else if (w_advance)
        reg_ctx_valid[gen_idx] <= ~reg_ctx_state[gen_idx][0];
    end

    // Context payload, resetless: read only while the valid flag of the context is 1. A context
    // that is not active follows the pending entry of the beat, so the binding only sets the valid
    // flag and the search result is not in the enable of the payload.
    always_ff @(posedge i_clk_axi) begin : p_ff_payload
      if (w_in_valid & ~reg_ctx_valid[gen_idx]) begin
        reg_ctx_id[gen_idx]      <= w_in_id;
        reg_ctx_aw[gen_idx]      <= i_find_aw;
        reg_ctx_state[gen_idx]   <= i_find_state;
        reg_ctx_aw_sent[gen_idx] <= i_find_word_last;
      end else if (w_advance) begin
        reg_ctx_state[gen_idx]   <= w_state_nxt;
        reg_ctx_aw_sent[gen_idx] <= reg_ctx_aw_sent[gen_idx] | reg_ctx_state[gen_idx][1];
      end
    end

    // Accumulation register, resetless: read only after the first beat of the transaction wrote it.
    // It is cleared when the beat completes an M word.
    always_ff @(posedge i_clk_axi) begin : p_ff_acc
      if (w_acc_upd) begin
        reg_ctx_acc_data[gen_idx] <= reg_mrg_word_last ? '0 : w_data_merged;
        reg_ctx_acc_strb[gen_idx] <= reg_mrg_word_last ? '0 : w_strb_merged;
      end
    end

    // State of the beat after the next one.
    m_vlsit_ups_beat_nxt #(
      .PARA_AXI_S_DATA_W (PARA_AXI_S_DATA_W),
      .PARA_AXI_M_DATA_W (PARA_AXI_M_DATA_W),
      .PARA_AXI_LEN_W    (PARA_AXI_LEN_W)
    ) u_beat_nxt (
      .i_state (reg_ctx_state[gen_idx]),
      .o_state (w_state_nxt)
    );
  end

  // Input slice of the S-side W channel.
  m_vlsit_ups_slice #(
    .PARA_SLICE_W (LPARA_IN_W)
  ) u_in_slice (
    .i_clk_axi   (i_clk_axi),
    .i_rst_n_axi (i_rst_n_axi),
    .i_valid     (i_wvalid & w_gate),
    .i_data      ({i_wid, i_wdata, i_wstrb}),
    .o_ready     (w_in_ready),
    .o_valid     (w_in_valid),
    .o_data      ({w_in_id, w_in_data, w_in_strb}),
    .i_ready     (w_go)
  );

endmodule
