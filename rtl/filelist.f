# Master filelist: union of active synthesizable RTL profiles for this IP.
# Select the required top module and profile-specific defines at the tool invocation.
# Paths are relative to this file; invoke the simulator from this directory.
# Shared cells of 000_Common: the tie module and its tie cells.
../../000_Common/rtl_cells/VLSIT_CELL_TIEH.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEL.sv
../../000_Common/rtl_lib/m_vlsit_tie.sv
# Files of this IP.
common/m_vlsit_sfifo_1clk.sv
common/m_vlsit_ups_attribute.sv
common/m_vlsit_ups_beat_first.sv
common/m_vlsit_ups_beat_nxt.sv
common/m_vlsit_ups_beat_eng.sv
common/m_vlsit_ups_classify.sv
common/m_vlsit_ups_limit.sv
common/m_vlsit_ups_rd_unpack.sv
common/m_vlsit_ups_slice.sv
common/m_vlsit_ups_rd_path.sv
common/m_vlsit_ups_pending.sv
common/m_vlsit_ups_wr_interleave.sv
common/m_vlsit_ups_wr_pack.sv
common/m_vlsit_ups_wr_path.sv
axi3/m_vlsit_axi3_upsizer.sv
axi4/m_vlsit_axi4_upsizer.sv
