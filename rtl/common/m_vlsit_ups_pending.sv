/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Sonnet 5.5 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-10-28
 * Description  : Store of the accepted write addresses that are not yet bound to a write context,
 *                for the AXI3 write data interleave of the AXI upsizer (MEM-006, REQ-FUNC-018).
 *                Entry 0 is the oldest. A push appends an entry with its AWID and its attributes.
 *                The search finds the oldest entry whose AWID equals i_find_id (o_find_hit,
 *                o_find_entry). The ID compares are done in the cycle before and their results are
 *                registers (DEC-029): i_nxt_load tells that i_nxt_id is the searched ID of the
 *                next cycle, otherwise i_find_id stays and only a pushed entry can add a match;
 *                i_take_en removes that entry and the younger entries move down by one, so the
 *                order of the other entries is kept. A push and a removal can happen in the same
 *                cycle. The caller never pushes when the store is full (the outstanding count of
 *                the write path guarantees it). The ID and attribute registers have no reset and
 *                are read only while the valid flag of the entry is 1 (SEQ-04).
 */
`timescale 1ns/1ps

module m_vlsit_ups_pending #(
  // Parameter Description: width of the AWID.
  // Parameter values: 1 or more; default is 4.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 4,
  // Parameter Description: number of entries of the store, equal to the write outstanding depth.
  // Parameter values: 2 or more; default is 4.
  // Parameter unit: count
  parameter logic [31:0] PARA_PENDING_DEPTH = 4,
  // Parameter Description: width of the attribute vector of one entry.
  // Parameter values: 1 or more; default is 16.
  // Parameter unit: bit
  parameter logic [31:0] PARA_PENDING_ENTRY_W = 16,
  localparam logic [31:0] LPARA_CNT_W = $clog2(PARA_PENDING_DEPTH + 1)
) (
  // Clock and reset
  input  wire                             i_clk_axi,
  input  wire                             i_rst_n_axi,

  // Push
  input  wire                             i_push_en,
  input  wire  [PARA_AXI_ID_W-1:0]        i_push_id,
  input  wire  [PARA_PENDING_ENTRY_W-1:0] i_push_entry,

  // Search and take
  input  wire  [PARA_AXI_ID_W-1:0]        i_find_id,
  input  wire                             i_nxt_load,
  input  wire  [PARA_AXI_ID_W-1:0]        i_nxt_id,
  output logic                            o_find_hit,
  output logic [PARA_PENDING_ENTRY_W-1:0] o_find_entry,
  input  wire                             i_take_en,

  // Status
  output logic [LPARA_CNT_W-1:0]          o_count
);
  // Internal signal declarations
  logic                           reg_valid [PARA_PENDING_DEPTH-1:0];
  logic [PARA_AXI_ID_W-1:0]       reg_id    [PARA_PENDING_DEPTH-1:0];
  logic [PARA_PENDING_ENTRY_W-1:0] reg_entry [PARA_PENDING_DEPTH-1:0];
  logic [LPARA_CNT_W-1:0]         reg_count;
  logic [PARA_PENDING_DEPTH-1:0]  reg_match;
  logic [PARA_PENDING_DEPTH-1:0]  w_nxt_match;
  logic [PARA_PENDING_DEPTH-1:0]  w_oldest;
  logic [PARA_PENDING_DEPTH-1:0]  w_below;
  logic                           w_take;

  // Search: the hit is the oldest match, the one with no match below it (one-hot). w_below is 1 for
  // the hit entry and every entry above it.
  for (genvar gen_ent = 0; gen_ent < PARA_PENDING_DEPTH; gen_ent++) begin : gen_find
    // Compare with the next searched ID, and match of this entry or an older one.
    assign w_nxt_match[gen_ent] = reg_valid[gen_ent] & (reg_id[gen_ent] == i_nxt_id);
    assign w_below[gen_ent] = |reg_match[gen_ent:0];
    if (gen_ent == 0) begin : gen_first
      // The oldest entry has nothing below it.
      assign w_oldest[gen_ent] = reg_match[gen_ent];
    end else begin : gen_other
      // A match with no match in an older entry.
      assign w_oldest[gen_ent] = reg_match[gen_ent] & ~w_below[gen_ent - 1];
    end
  end

  // Hit entry: AND-OR select with the one-hot hit.
  always_comb begin : p_com_entry
    o_find_entry = '0;
    for (int ent = 0; ent < PARA_PENDING_DEPTH; ent++) begin
      o_find_entry = o_find_entry | (reg_entry[ent] & {PARA_PENDING_ENTRY_W{w_oldest[ent]}});
    end
  end

  // Output mapping: the hit flag and the occupancy.
  assign o_find_hit = |reg_match;
  assign o_count    = reg_count;

  // Removal of the hit entry. The caller asks for it only on a hit.
  assign w_take = i_take_en;

  // Occupancy: one more for a push, one less for a removal. Control state, reset to 0.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_count
    if (!i_rst_n_axi)
      reg_count <= '0;
    else if (i_push_en ^ w_take)
      reg_count <= i_push_en ? (reg_count + 1'b1) : (reg_count - 1'b1);
  end

  // One register set per entry: after a removal the entries at or above the removed index take
  // the value of the next entry (the last one is invalidated); a push writes the entry at the
  // new count.
  for (genvar gen_idx = 0; gen_idx < PARA_PENDING_DEPTH; gen_idx++) begin : gen_entry
    logic                            w_src_valid;
    logic [PARA_AXI_ID_W-1:0]        w_src_id;
    logic [PARA_PENDING_ENTRY_W-1:0] w_src_entry;
    logic                            w_valid_nxt;
    logic [PARA_AXI_ID_W-1:0]        w_id_nxt;
    logic [PARA_PENDING_ENTRY_W-1:0] w_entry_nxt;
    logic                            w_shift;
    logic                            w_src_match;
    logic                            w_match_nxt;
    logic                            w_push;

    // Source and condition of a shift: the next entry, or nothing for the last entry.
    if (gen_idx < PARA_PENDING_DEPTH - 1) begin : gen_nxt
      // The next entry (index + 1) supplies the shifted value.
      assign w_src_valid = reg_valid[gen_idx + 1];
      assign w_src_id    = reg_id[gen_idx + 1];
      assign w_src_entry = reg_entry[gen_idx + 1];
      assign w_src_match = w_nxt_match[gen_idx + 1];
      // The entry shifts when the removed entry is this one or an older one.
      assign w_shift     = w_take & w_below[gen_idx];
    end else begin : gen_last
      // The last entry has no next entry: a shift invalidates it.
      assign w_src_valid = 1'b0;
      assign w_src_id    = '0;
      assign w_src_entry = '0;
      assign w_src_match = 1'b0;
      // Every removed entry is this one or an older one.
      assign w_shift     = w_take & w_below[gen_idx];
    end

    // Push select: the pushed entry is written above the last entry, one place lower when an entry
    // is removed in the same cycle. The two compares are independent of the search.
    assign w_push = i_push_en & (w_take ? (reg_count == $bits(reg_count)'($unsigned(gen_idx + 1)))
                                        : (reg_count == $bits(reg_count)'($unsigned(gen_idx))));

    // Next value of the entry: take the pushed entry (first priority), shift after a removal, or
    // hold.
    always_comb begin : p_com_nxt
      w_valid_nxt = reg_valid[gen_idx];
      w_id_nxt    = reg_id[gen_idx];
      w_entry_nxt = reg_entry[gen_idx];
      if (w_push) begin
        w_valid_nxt = 1'b1;
        w_id_nxt    = i_push_id;
        w_entry_nxt = i_push_entry;
      end else if (w_shift) begin
        w_valid_nxt = w_src_valid;
        w_id_nxt    = w_src_id;
        w_entry_nxt = w_src_entry;
      end
    end

    // Match of the next cycle. With a new searched ID: the compare of the value that the entry
    // takes (pushed, shifted or held). With the same ID nothing is removed, so only a push changes
    // it.
    always_comb begin : p_com_match
      w_match_nxt = reg_match[gen_idx];
      case ({i_nxt_load, w_push})
        2'b11:   w_match_nxt = (i_push_id == i_nxt_id);
        2'b10:   w_match_nxt = w_shift ? w_src_match : w_nxt_match[gen_idx];
        2'b01:   w_match_nxt = (i_push_id == i_find_id);
        default: w_match_nxt = reg_match[gen_idx];
      endcase
    end

    // Valid flag of the entry: control state, reset to 0.
    always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_valid
      if (!i_rst_n_axi)
        reg_valid[gen_idx] <= 1'b0;
      else
        reg_valid[gen_idx] <= w_valid_nxt;
    end

    // ID, attributes and match of the entry, resetless: the first two are read only while the valid
    // flag is 1, the match only while the caller searches (after i_nxt_load).
    always_ff @(posedge i_clk_axi) begin : p_ff_payload
      reg_id[gen_idx]    <= w_id_nxt;
      reg_entry[gen_idx] <= w_entry_nxt;
      reg_match[gen_idx] <= w_match_nxt;
    end
  end

endmodule
