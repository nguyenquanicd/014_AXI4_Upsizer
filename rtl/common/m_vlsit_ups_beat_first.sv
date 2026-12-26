/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Opus 5.6 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : State of the first S beat of a transaction (OP-007, implementation form of
 *                section 10.2). The state vector is {pack flag, small WRAP flag, WRAP flag, FIXED
 *                flag, size mask, wrap mask, beats left after this one, low address, end-of-word
 *                flag, last-beat flag}. The size mask is the transfer size in bytes minus 1 and
 *                the wrap mask is the container size in bytes minus 1. The slot of the beat is in
 *                the low address, for packed bursts too, because a packed burst has the full S
 *                width. m_vlsit_ups_beat_nxt gives the state of the next beat.
 */
`timescale 1ns/1ps

module m_vlsit_ups_beat_first #(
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
  localparam logic [31:0] LPARA_S_BYTES_LOG2 = $clog2(PARA_AXI_S_DATA_W / 8),
  localparam logic [31:0] LPARA_M_BYTES_LOG2 = $clog2(PARA_AXI_M_DATA_W / 8),
  localparam logic [31:0] LPARA_ADDR_LOW_W = (LPARA_M_BYTES_LOG2 > (LPARA_S_BYTES_LOG2 + 4)) ? LPARA_M_BYTES_LOG2 : (LPARA_S_BYTES_LOG2 + 4),
  localparam logic [31:0] LPARA_STATE_W = 6 + (3 * LPARA_ADDR_LOW_W) + PARA_AXI_LEN_W,
  localparam logic [31:0] LPARA_CMP_W = 10,
  localparam logic [31:0] LPARA_BURST_FIXED = 0,
  localparam logic [31:0] LPARA_BURST_WRAP = 2
) (
  // Burst attributes (subordinate side)
  input  wire                         i_pack,
  input  wire  [LPARA_ADDR_LOW_W-1:0] i_addr_low,
  input  wire  [PARA_AXI_LEN_W-1:0]   i_len,
  input  wire  [2:0]                  i_size,
  input  wire  [1:0]                  i_burst,

  // State of the first beat
  output logic [LPARA_STATE_W-1:0]    o_state
);
  // Internal signal declarations
  logic                        w_small_wrap;
  logic                        w_is_wrap;
  logic                        w_is_fixed;
  logic [LPARA_ADDR_LOW_W-1:0] w_size_mask;
  logic [LPARA_ADDR_LOW_W-1:0] w_wrap_mask;
  logic                        w_last;
  logic                        w_word_last;

  // Burst type decode. A small WRAP has a container below the M side width (length + 1 below the
  // ratio) and stays inside one M word.
  assign w_is_wrap    = (i_burst == $bits(i_burst)'(LPARA_BURST_WRAP));
  assign w_is_fixed   = (i_burst == $bits(i_burst)'(LPARA_BURST_FIXED));
  assign w_small_wrap = w_is_wrap & (LPARA_CMP_W'(i_len) < LPARA_CMP_W'(LPARA_RATIO - 1));

  // Masks: transfer size minus 1, and container size (beats x size) minus 1. The second one needs
  // no adder: the length is the beat count minus 1, and the bits below the size are ones.
  assign w_size_mask = ~($bits(w_size_mask)'('1) << i_size);
  assign w_wrap_mask = ($bits(w_wrap_mask)'(i_len) << i_size) | w_size_mask;

  // Flags: a beat of a burst that is not packed is always an M beat; a packed burst completes the
  // word at the last beat or at the last slot, and a small WRAP only at the last beat.
  assign w_last      = (i_len == '0);
  assign w_word_last = ~i_pack | w_last | (~w_small_wrap & (&i_addr_low[LPARA_M_BYTES_LOG2-1:LPARA_S_BYTES_LOG2]));

  // Output mapping: the state vector.
  assign o_state = {i_pack, w_small_wrap, w_is_wrap, w_is_fixed, w_size_mask, w_wrap_mask, i_len, i_addr_low, w_word_last, w_last};

endmodule
