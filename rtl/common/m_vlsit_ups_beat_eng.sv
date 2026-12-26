/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Opus 5.6 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Beat engine of the W packer and of the R unpacker. It holds the transaction in
 *                work, taken from the head of the queue, and the state of its next S beat: slot
 *                (one-hot), end-of-word flag and last-beat flag are registers (DEC-029). A new
 *                transaction is loaded when the engine is empty or in the cycle of the last S beat
 *                of the current one, so the next transaction follows without a bubble when its
 *                queue entry is there. The state has no reset and is used only while o_valid is 1
 *                (SEQ-04).
 */
`timescale 1ns/1ps

module m_vlsit_ups_beat_eng #(
  // Parameter Description: data width of the subordinate side.
  // Parameter values: a power of 2 of 8 to 512; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_S_DATA_W = 32,
  // Parameter Description: data width of the manager side. Larger than PARA_AXI_S_DATA_W.
  // Parameter values: a power of 2 of 16 to 1024; default is 128.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_M_DATA_W = 128,
  // Parameter Description: width of the burst length field: 8 for AXI4, 4 for AXI3.
  // Parameter values: 4 or 8; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_LEN_W = 8,
  localparam logic [31:0] LPARA_RATIO = PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W,
  localparam logic [31:0] LPARA_RATIO_LOG2 = $clog2(PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W),
  localparam logic [31:0] LPARA_S_BYTES_LOG2 = $clog2(PARA_AXI_S_DATA_W / 8),
  localparam logic [31:0] LPARA_M_BYTES_LOG2 = $clog2(PARA_AXI_M_DATA_W / 8),
  localparam logic [31:0] LPARA_ADDR_LOW_W = (LPARA_M_BYTES_LOG2 > (LPARA_S_BYTES_LOG2 + 4)) ? LPARA_M_BYTES_LOG2 : (LPARA_S_BYTES_LOG2 + 4),
  localparam logic [31:0] LPARA_STATE_W = 6 + (3 * LPARA_ADDR_LOW_W) + PARA_AXI_LEN_W
) (
  // Clock and reset
  input  wire                         i_clk_axi,
  input  wire                         i_rst_n_axi,

  // Head of the transaction queue
  input  wire                         i_head_valid,
  input  wire                         i_head_pack,
  input  wire  [LPARA_ADDR_LOW_W-1:0] i_head_addr_low,
  input  wire  [2:0]                  i_head_size,
  input  wire  [PARA_AXI_LEN_W-1:0]   i_head_len,
  input  wire  [1:0]                  i_head_burst,
  output logic                        o_head_pop,

  // Next S beat: o_valid is 1 while a transaction is in work, i_advance is 1 when its beat is done
  input  wire                         i_advance,
  output logic                        o_valid,
  output logic [LPARA_RATIO-1:0]      o_slot_dec,
  output logic                        o_word_last,
  output logic                        o_last
);
  // Internal signal declarations
  logic                        reg_valid;
  logic [LPARA_STATE_W-1:0]    reg_state;
  logic [LPARA_RATIO-1:0]      reg_slot_dec;
  logic [LPARA_STATE_W-1:0]    w_state_first;
  logic [LPARA_STATE_W-1:0]    w_state_step;
  logic [LPARA_STATE_W-1:0]    w_state_nxt;
  logic [LPARA_RATIO_LOG2-1:0] w_slot_nxt;
  logic                        w_load;

  // Output mapping: registers only. The last-beat flag is bit 0 and the end-of-word flag bit 1.
  assign o_valid     = reg_valid;
  assign o_slot_dec  = reg_slot_dec;
  assign o_word_last = reg_state[1];
  assign o_last      = reg_state[0];

  // Load of the next transaction, and release of its queue entry.
  assign w_load     = ~reg_valid | (i_advance & o_last);
  assign o_head_pop = w_load & i_head_valid;

  // Next state: the first beat of the queue head on a load, the next beat otherwise. The slot is in
  // the low address, which starts at bit 2 of the state.
  assign w_state_nxt = w_load ? w_state_first : w_state_step;
  assign w_slot_nxt  = w_state_nxt[2 + LPARA_S_BYTES_LOG2 +: LPARA_RATIO_LOG2];

  // Valid flag: control state, reset to 0.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_valid
    if (!i_rst_n_axi)
      reg_valid <= 1'b0;
    else if (w_load)
      reg_valid <= i_head_valid;
  end

  // Beat state and decoded slot, resetless: used only while reg_valid is 1.
  always_ff @(posedge i_clk_axi) begin : p_ff_state
    if (w_load | i_advance) begin
      reg_state    <= w_state_nxt;
      reg_slot_dec <= $bits(reg_slot_dec)'(1'b1) << w_slot_nxt;
    end
  end

  // State of the first beat of the queue head.
  m_vlsit_ups_beat_first #(
    .PARA_AXI_S_DATA_W (PARA_AXI_S_DATA_W),
    .PARA_AXI_M_DATA_W (PARA_AXI_M_DATA_W),
    .PARA_AXI_LEN_W    (PARA_AXI_LEN_W)
  ) u_beat_first (
    .i_pack     (i_head_pack),
    .i_addr_low (i_head_addr_low),
    .i_len      (i_head_len),
    .i_size     (i_head_size),
    .i_burst    (i_head_burst),
    .o_state    (w_state_first)
  );

  // State of the beat after the current one.
  m_vlsit_ups_beat_nxt #(
    .PARA_AXI_S_DATA_W (PARA_AXI_S_DATA_W),
    .PARA_AXI_M_DATA_W (PARA_AXI_M_DATA_W),
    .PARA_AXI_LEN_W    (PARA_AXI_LEN_W)
  ) u_beat_nxt (
    .i_state (reg_state),
    .o_state (w_state_step)
  );

endmodule
