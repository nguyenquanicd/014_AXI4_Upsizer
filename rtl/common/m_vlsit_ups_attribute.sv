/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Sonnet 5.5 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-10-28
 * Description  : Attribute conversion of one AW or AR transaction of the AXI upsizer (OP-001, REQ-
 *                FUNC-002 to REQ-FUNC-006), in the implementation form of section 10.2 (REQ-
 *                RTL-004): shifts, masks, one small adder and compares, no multiplication,
 *                division or modulo. Combinational: no clock. m_vlsit_ups_classify gives the
 *                conversion select of the packable transactions in the cycle before (DEC-029).
 *                Packable INCR: size of the M side, length from the number of M words touched.
 *                Packable WRAP: container below M gives one M beat at the wrap boundary, otherwise
 *                a WRAP (or INCR of one beat) of container / M beats. Every other transaction
 *                keeps all attributes (lane steering). The reserved burst code passes unchanged.
 */
`timescale 1ns/1ps

module m_vlsit_ups_attribute #(
  // Parameter Description: data width of the subordinate side.
  // Parameter values: a power of 2 of 8 to 512; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_S_DATA_W = 32,
  // Parameter Description: data width of the manager side. Larger than PARA_AXI_S_DATA_W.
  // Parameter values: a power of 2 of 16 to 1024; default is 128.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_M_DATA_W = 128,
  // Parameter Description: width of the address.
  // Parameter values: 12 to 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32,
  // Parameter Description: width of the burst length field: 8 for AXI4, 4 for AXI3.
  // Parameter values: 4 or 8; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_LEN_W = 8,
  localparam logic [31:0] LPARA_RATIO_LOG2 = $clog2(PARA_AXI_M_DATA_W / PARA_AXI_S_DATA_W),
  localparam logic [31:0] LPARA_S_BYTES_LOG2 = $clog2(PARA_AXI_S_DATA_W / 8),
  localparam logic [31:0] LPARA_M_BYTES_LOG2 = $clog2(PARA_AXI_M_DATA_W / 8),
  localparam logic [31:0] LPARA_SUM_W = 10,
  localparam logic [31:0] LPARA_BURST_INCR = 1,
  localparam logic [31:0] LPARA_BURST_WRAP = 2
) (
  // Subordinate-side attributes
  input  wire  [PARA_AXI_ADDR_W-1:0] i_addr,
  input  wire  [PARA_AXI_LEN_W-1:0]  i_len,
  input  wire  [2:0]                 i_size,
  input  wire  [1:0]                 i_burst,
  input  wire  [2:0]                 i_sel,

  // Manager-side attributes
  output logic                       o_pack,
  output logic [PARA_AXI_ADDR_W-1:0] o_addr,
  output logic [PARA_AXI_LEN_W-1:0]  o_len,
  output logic [2:0]                 o_size,
  output logic [1:0]                 o_burst
);
  // LPARA_SUM_W: the sum of the first slot and the length is at most 127 + 255 = 382, so 10 bits
  // hold it. LPARA_BURST_*: burst codes of AXI (REF-001 A3.4.1).

  // Internal signal declarations
  logic [LPARA_RATIO_LOG2-1:0]   w_s0;
  logic [LPARA_SUM_W-1:0]        w_sum;
  logic [PARA_AXI_LEN_W-1:0]     w_len_wrap;
  logic [LPARA_M_BYTES_LOG2-1:0] w_cmask;

  // Output mapping: the pack flag tells the caller to use the packing path.
  assign o_pack = |i_sel;

  // First slot: the slot of the start address.
  assign w_s0 = i_addr[LPARA_M_BYTES_LOG2-1:LPARA_S_BYTES_LOG2];

  // Packable INCR: the number of M beats is ceil((first slot + beats) / ratio). With beats equal to
  // length + 1, the number of M beats minus 1 is floor((first slot + length) / ratio).
  assign w_sum = $bits(w_sum)'(w_s0) + $bits(w_sum)'(i_len);

  // Packable WRAP with a container of M or more: M beats = beats / ratio, both powers of 2, so the
  // number of M beats minus 1 is floor(length / ratio).
  assign w_len_wrap = i_len >> LPARA_RATIO_LOG2;

  // Packable WRAP with a container below M: the container size in bytes minus 1 is the mask of the
  // low address bits that the wrap boundary clears. The bits below the S width are ones.
  assign w_cmask = ($bits(w_cmask)'(i_len) << LPARA_S_BYTES_LOG2) | ~($bits(w_cmask)'('1) << LPARA_S_BYTES_LOG2);

  // Manager-side attributes: a packable transaction takes the converted values, every other
  // transaction passes the subordinate-side values unchanged.
  always_comb begin : p_com_convert
    o_addr  = i_addr;
    o_len   = i_len;
    o_size  = i_size;
    o_burst = i_burst;
    case (i_sel)
      3'b100: begin
        o_size  = $bits(o_size)'(LPARA_M_BYTES_LOG2);
        o_len   = $bits(o_len)'(w_sum >> LPARA_RATIO_LOG2);
        o_burst = $bits(o_burst)'(LPARA_BURST_INCR);
      end
      3'b010: begin
        o_addr  = {i_addr[PARA_AXI_ADDR_W-1:LPARA_M_BYTES_LOG2], i_addr[LPARA_M_BYTES_LOG2-1:0] & ~w_cmask};
        o_size  = $bits(o_size)'(LPARA_M_BYTES_LOG2);
        o_len   = '0;
        o_burst = $bits(o_burst)'(LPARA_BURST_INCR);
      end
      3'b001: begin
        o_size  = $bits(o_size)'(LPARA_M_BYTES_LOG2);
        o_len   = w_len_wrap;
        o_burst = (w_len_wrap != '0) ? $bits(o_burst)'(LPARA_BURST_WRAP) : $bits(o_burst)'(LPARA_BURST_INCR);
      end
      default: begin
        o_addr  = i_addr;
        o_len   = i_len;
        o_size  = i_size;
        o_burst = i_burst;
      end
    endcase
  end

endmodule
