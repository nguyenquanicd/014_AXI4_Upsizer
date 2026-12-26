/*
 * Project      : VLSIT Common RTL library
 * Author       : Nguyen Quan and Claude Opus 5.6 (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Outstanding limit of the AXI upsizer (REQ-PARAM-003): counts the transactions
 *                between two events and tells when the limit is reached. The full flag is a
 *                register, so it can gate a READY output. The user does not raise i_inc while
 *                o_full is 1, nor i_dec while nothing is counted.
 */
`timescale 1ns/1ps

module m_vlsit_ups_limit #(
  // Parameter Description: largest number of transactions.
  // Parameter values: 1 or more; default is 4.
  // Parameter unit: count
  parameter logic [31:0] PARA_LIMIT_DEPTH = 4,
  localparam logic [31:0] LPARA_CNT_W = $clog2(PARA_LIMIT_DEPTH + 1)
) (
  // Clock and reset
  input  wire  i_clk_axi,
  input  wire  i_rst_n_axi,

  // Events and flag
  input  wire  i_inc,
  input  wire  i_dec,
  output logic o_full
);
  // Internal signal declarations
  logic [LPARA_CNT_W-1:0] reg_count;
  logic                   reg_full;

  // Output mapping.
  assign o_full = reg_full;

  // Count and full flag: control state, reset to 0. They change only when one of the two events
  // comes alone; the full flag is set by the step to the limit and cleared by a step down.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_count
    if (!i_rst_n_axi) begin
      reg_count <= '0;
      reg_full  <= 1'b0;
    end else if (i_inc ^ i_dec) begin
      reg_count <= i_inc ? (reg_count + 1'b1) : (reg_count - 1'b1);
      reg_full  <= i_inc & (reg_count == $bits(reg_count)'(PARA_LIMIT_DEPTH - 1));
    end
  end

endmodule
