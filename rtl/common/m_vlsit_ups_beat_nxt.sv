/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Opus 5.6 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : State of the next S beat from the state of the current one (OP-007,
 *                implementation form of section 10.2; state vector as in m_vlsit_ups_beat_first).
 *                The registers around this module hold the state of the beat that comes next, so
 *                the slot, the end-of-word flag and the last-beat flag of a beat are register
 *                outputs when the beat arrives (DEC-029).
 */
`timescale 1ns/1ps

module m_vlsit_ups_beat_nxt #(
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
  localparam logic [31:0] LPARA_PRE_LAST_SLOT = LPARA_RATIO - 2,
  localparam logic [31:0] LPARA_STATE_W = 6 + (3 * LPARA_ADDR_LOW_W) + PARA_AXI_LEN_W
) (
  // State of the current beat
  input  wire  [LPARA_STATE_W-1:0] i_state,

  // State of the next beat
  output logic [LPARA_STATE_W-1:0] o_state
);
  // Internal signal declarations
  logic                        w_pack;
  logic                        w_small_wrap;
  logic                        w_is_wrap;
  logic                        w_is_fixed;
  logic [LPARA_ADDR_LOW_W-1:0] w_size_mask;
  logic [LPARA_ADDR_LOW_W-1:0] w_wrap_mask;
  logic [PARA_AXI_LEN_W-1:0]   w_rem;
  logic [LPARA_ADDR_LOW_W-1:0] w_cur_low;
  logic                        w_unused_word_last;
  logic                        w_unused_last;
  logic [LPARA_ADDR_LOW_W-1:0] w_step;
  logic [LPARA_ADDR_LOW_W-1:0] w_nxt_low;
  logic                        w_nxt_last;
  logic                        w_nxt_word_last;

  // Fields of the current state.
  assign {w_pack, w_small_wrap, w_is_wrap, w_is_fixed, w_size_mask, w_wrap_mask, w_rem, w_cur_low, w_unused_word_last, w_unused_last} = i_state;

  // Next transfer address: the address aligned to the transfer size plus the transfer size, as an
  // increment of the address with the bits below the size set to 1.
  assign w_step = (w_cur_low | w_size_mask) + 1'b1;

  // Next low address: FIXED keeps the address, WRAP keeps the bits above its container, every other
  // code (INCR, reserved) takes the next transfer address.
  always_comb begin : p_com_nxt_low
    w_nxt_low = w_step;
    case ({w_is_fixed, w_is_wrap})
      2'b10:   w_nxt_low = w_cur_low;
      2'b01:   w_nxt_low = (w_cur_low & ~w_wrap_mask) | (w_step & w_wrap_mask);
      default: w_nxt_low = w_step;
    endcase
  end

  // Next flags: the next beat is the last one when one beat is left. The slot of a packed INCR goes
  // up by one, so the next beat is in the last slot when this one is in the slot before it.
  assign w_nxt_last      = (w_rem == $bits(w_rem)'(1'b1));
  assign w_nxt_word_last = ~w_pack | w_nxt_last
                           | (~w_small_wrap & (w_cur_low[LPARA_M_BYTES_LOG2-1:LPARA_S_BYTES_LOG2] == LPARA_RATIO_LOG2'(LPARA_PRE_LAST_SLOT)));

  // Output mapping: the attributes stay, the beat fields advance.
  assign o_state = {w_pack, w_small_wrap, w_is_wrap, w_is_fixed, w_size_mask, w_wrap_mask, w_rem - 1'b1, w_nxt_low, w_nxt_word_last, w_nxt_last};

endmodule
