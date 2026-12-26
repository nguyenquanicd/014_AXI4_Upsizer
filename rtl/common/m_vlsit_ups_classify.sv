/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Opus 5.6 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Classification of an AW or AR of the AXI upsizer (OP-001, REQ-FUNC-002). It is in
 *                front of the input register of the address channel, and the conversion
 *                (m_vlsit_ups_attribute) is behind it, so the two steps are in different cycles
 *                (DEC-029). The output selects the conversion: bit 2 packable INCR, bit 1 packable
 *                WRAP with a container below the M side width, bit 0 packable WRAP with a
 *                container of the M side width or more; 000 means that the transaction passes
 *                unchanged.
 */
`timescale 1ns/1ps

module m_vlsit_ups_classify #(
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
  // Parameter Description: width of the lock field: 1 for AXI4, 2 for AXI3.
  // Parameter values: 1 or 2; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_LOCK_W = 1,
  localparam logic [31:0] LPARA_RATIO = PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W,
  localparam logic [31:0] LPARA_S_BYTES_LOG2 = $clog2(PARA_AXI_S_DATA_W / 8),
  localparam logic [31:0] LPARA_M_BYTES_LOG2 = $clog2(PARA_AXI_M_DATA_W / 8),
  localparam logic [31:0] LPARA_CMP_W = 10,
  localparam logic [31:0] LPARA_BURST_INCR = 1,
  localparam logic [31:0] LPARA_BURST_WRAP = 2
) (
  // Subordinate-side attributes
  input  wire  [LPARA_M_BYTES_LOG2-1:0] i_addr_low,
  input  wire  [PARA_AXI_LEN_W-1:0]     i_len,
  input  wire  [2:0]                    i_size,
  input  wire  [1:0]                    i_burst,
  input  wire  [PARA_AXI_LOCK_W-1:0]    i_lock,
  input  wire                           i_modifiable,

  // Conversion select (one-hot or none)
  output logic [2:0]                    o_sel
);
  // Internal signal declarations
  logic w_is_incr;
  logic w_is_wrap;
  logic w_small;
  logic w_aligned_m;
  logic w_pack;

  // Burst type decode, and the two WRAP conditions: the container (beats x S bytes) is below the
  // M side width, that is length + 1 below the ratio, and the start address is aligned to the M
  // side width.
  assign w_is_incr   = (i_burst == $bits(i_burst)'(LPARA_BURST_INCR));
  assign w_is_wrap   = (i_burst == $bits(i_burst)'(LPARA_BURST_WRAP));
  assign w_small     = (LPARA_CMP_W'(i_len) < LPARA_CMP_W'(LPARA_RATIO - 1));
  assign w_aligned_m = (i_addr_low == '0);

  // Packable: Modifiable, not locked, full S width, INCR or an allowed WRAP (REQ-FUNC-002).
  assign w_pack = i_modifiable & (i_lock == '0) & (i_size == $bits(i_size)'(LPARA_S_BYTES_LOG2))
                  & (w_is_incr | (w_is_wrap & (w_small | w_aligned_m)));

  // Output mapping: the conversion of the packable transaction.
  assign o_sel = {w_pack & w_is_incr, w_pack & w_is_wrap & w_small, w_pack & w_is_wrap & ~w_small};

endmodule
