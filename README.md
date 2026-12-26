# 014_AXI4_Upsizer

## IP overview and status

AXI3/AXI4 data-width upsizer supporting multiple bus-width profiles.

**Status:** Inventory: 12 RTL source file(s), 2 specification/reference artifact(s), and 43 verification file(s) are present. Functional, lint, CDC/RDC, formal, and synthesis status was not rerun or re-certified by this directory reorganization.

## Standard directory structure

~~~text
<IP>/
├── README.md             Overall IP description and current status
├── LICENSE               Usage terms and retained upstream notices
├── spec/
│   ├── README.md          Index of key specifications, registers, and figures
│   └── spec/figures/           Block diagrams, waveforms, and specification figures
├── rtl/                   Active synthesizable RTL; the sole filelist is filelist.f
├── lint/                  Lint setup and retained lint evidence
├── cdc/                   Clock-domain-crossing analysis and reports
├── rdc/                   Reset-domain-crossing analysis and reports
├── sdc/                   Timing constraints and timing collateral
├── syn/                   Synthesis setup and evidence
├── research/              Source research and external references
├── verification/          Exactly five direct categories
│   ├── docs/              Flat folder for plans, reports, and documentation
│   ├── tests/             Reusable testcase sources and generators
│   ├── models/            Independent reference models
│   ├── env/               Testbench, BFMs, scripts, and configuration
│   └── sim/               Isolated runs and preserved run archives
├── review/
│   ├── reference/         Supporting review evidence
│   └── *.md               One Markdown report per review step
└── archive/               Historical source snapshots and inactive collateral
~~~

000_Common is a shared-library exception and does not use this per-IP layout. Existing self-contained simulation workspaces remain atomic under verification/sim/ where moving their internal files would invalidate recorded run inputs or relative-path assumptions. formal/ is used when a standalone formal environment can be separated safely; otherwise formal collateral remains inside that self-contained verification package.

## Tổng quan IP và trạng thái

AXI3/AXI4 data-width upsizer supporting multiple bus-width profiles.

**Trạng thái:** Inventory: 12 RTL source file(s), 2 specification/reference artifact(s), and 43 verification file(s) are present. Functional, lint, CDC/RDC, formal, and synthesis status was not rerun or re-certified by this directory reorganization.

## Cấu trúc thư mục chuẩn

~~~text
<IP>/
├── README.md             Mô tả IP và trạng thái có bằng chứng
├── LICENSE               Điều khoản sử dụng và thông báo nguồn
├── spec/
│   ├── README.md          Chỉ mục đặc tả, thanh ghi và hình vẽ chính
│   └── spec/figures/           Sơ đồ khối, waveform và hình của đặc tả
├── rtl/                   RTL tổng hợp được; filelist duy nhất là filelist.f
├── lint/                  Cấu hình lint và bằng chứng lint
├── cdc/                   Phân tích và báo cáo crossing clock domain
├── rdc/                   Phân tích và báo cáo crossing reset domain
├── sdc/                   Ràng buộc và tài liệu timing
├── syn/                   Cấu hình và bằng chứng synthesis
├── research/              Nghiên cứu nguồn và tài liệu tham khảo
├── verification/          Đúng năm loại thư mục trực tiếp
│   ├── docs/              Thư mục phẳng chứa plan, report và tài liệu
│   ├── tests/             Testcase và script sinh testcase
│   ├── models/            Reference model độc lập
│   ├── env/               Testbench, BFM, script và cấu hình
│   └── sim/               Run mô phỏng và archive được giữ lại
├── review/
│   ├── reference/         Bằng chứng hỗ trợ review
│   └── *.md               Mỗi bước review có một report Markdown
└── archive/               Snapshot RTL cũ và tài liệu không còn hoạt động
~~~


## English

Design specification of an AXI upsizer: an AXI subordinate of data width S (narrow side) that drives an AXI manager of data width M > S (wide side), with the ratio set by two parameters (power of 2, 2 to 128), AXI4 and AXI3 profile tops, one clock, a register slice on every channel. Modifiable INCR and WRAP bursts of full S width are packed into wide beats; every other transaction keeps its shape and moves its beats to the right byte lane.

Status (2026-12-26): RTL for both AXI4 and AXI3 is present under `rtl/`. The Upsizer-specific single-clock FIFO is local at `rtl/common/m_vlsit_sfifo_1clk.sv`; tie-off cells remain shared from `000_Common`. `verification/tests/vlsit_run_sim.py regress --seeds 1,2,3` runs 16 configurations with 3 seeds (48 runs); the last complete result, with tool version, latency and coverage, is `verification/docs/regression_report.md`. `vlsit_spec_tool.py check` passes (0 errors, 22 sections). Thirteen waveforms and the draw.io block diagram are delivered. The algorithm of section 10.2, including the AXI3 write data interleave (WID contexts, DEC-019), was checked on a Python cycle model and is exercised by the RTL regression. The RTL has the pipeline of DEC-029 for the target frequencies of ASM-010 (1 GHz, and 800 MHz for the large AXI3 configurations): AW and AR take 2 cycles in the AXI4 top, back-to-back single-beat reads need an outstanding depth above 4 to run without idle cycles, and the logic depth is 13 to 15 gate levels by estimate (section 13); no synthesis or timing analysis was run. Open item: TBD-001 (technology, area, power), left as TBD by the user's request. The combinational circuit is specified in an optimized implementation form (section 10.2, REQ-RTL-004, DEC-021). The AXI3 interleave rules were checked against the Arm AXI Protocol Specification v1.0, IHI 0022B, sections 8.4 and 8.5, converted into the `md_doc` of the specification skill (issue F was not read); see `research/axi3_write_interleave_source.md`. ASM-002, ASM-003 and DEP-004 are confirmed by the user.

| Path | Content |
|---|---|
| [spec/AXI4_Upsizer_Design_Specification.md](spec/AXI4_Upsizer_Design_Specification.md) | The specification (22 sections of the VLSIT template) |
| `rtl/` | AXI4 and AXI3 tops and shared Upsizer RTL; local queue module at `rtl/common/m_vlsit_sfifo_1clk.sv` |
| `verification/` | Verilator testbench, assertions, 16-configuration regression runner with coverage goals, lint, combinational path check, and mutation runner; `make help` lists the targets |
| `spec/figures/` | Block diagram (`axi_upsizer_block_diagram.drawio`, `.svg`, `.png`, diagram spec JSON) and the 13 waveforms (`upsizer_wf001_...` to `upsizer_wf013_...`, WaveJSON source and SVG) |
| `verification/models/` | Reference cycle model of the specification (`ups_cycle_model.py`), the waveform generator (`gen_waveforms.py`) and the byte-level checks (`check_model.py`, `check_interleave.py` for the AXI3 write interleave) and the equivalence check of the optimized combinational forms (`check_equivalence.py`); not RTL |
| `sdc/m_vlsit_axi_upsizer.sdc` | Clock definition and the statement that the IP owns no exception (variable `T_CLK_AXI` set by the SoC) |
| `research/reference_ip_log.md` | Reference IP research log (ideas only, nothing copied) |
| `research/axi3_write_interleave_source.md` | Source and paraphrased rules of the AXI3 write data interleaving (Arm IHI 0022B 8.4, 8.5) |
| `research/source_docs/` | Local copy of the Arm PDF (licensed, ignored by git, never committed) |
| `qa_log.md` | Questions and answers with the user that fixed the decisions DEC-001 to DEC-022 |

Run the model check from `verification/models/`:

```bash
python check_model.py 200 1
python check_interleave.py 200 1 2
python check_equivalence.py
```

Environment variables `UPS_S` and `UPS_M` (bits) select other widths, for example `UPS_S=8 UPS_M=1024`. The waveform files are regenerated with `python gen_waveforms.py <dir>` and rendered with `vlsit_waveform_svg.py render <file> --out <file>.svg --cell 54`.

## Tiếng Việt

Đặc tả của bộ upsizer AXI: subordinate AXI độ rộng dữ liệu S (phía hẹp) điều khiển manager AXI độ rộng M > S (phía rộng), tỷ lệ đặt bằng hai tham số (lũy thừa 2, từ 2 đến 128), hai top AXI4 và AXI3, một clock, register slice trên mọi kênh. Burst INCR và WRAP Modifiable có đúng độ rộng S được gép (pack) thành beat rộng; các giao dịch còn lại giữ nguyên hình dạng và chỉ chuyển beat sang đúng byte lane.

Trạng thái (2026-12-26): đã có RTL cho cả AXI4 và AXI3 trong `rtl/`. FIFO một clock chỉ dùng bởi Upsizer được đặt tại `rtl/common/m_vlsit_sfifo_1clk.sv`; các tie-off cell vẫn dùng chung từ `000_Common`. Lệnh `verification/tests/vlsit_run_sim.py regress --seeds 1,2,3` chạy 16 cấu hình với 3 seed (48 lượt); kết quả đầy đủ gần nhất, kèm phiên bản công cụ, độ trễ và coverage, nằm ở `verification/docs/regression_report.md`. `vlsit_spec_tool.py check` pass (0 lỗi, 22 mục). Đã có 13 waveform và sơ đồ khối draw.io. Thuật toán ở mục 10.2, gồm cả interleave write data của AXI3 (ngữ cảnh theo WID, DEC-019), đã được kiểm trên mô hình chu kỳ Python và được chạy trong RTL regression. RTL có pipeline theo DEC-029 cho tần số mục tiêu của ASM-010 (1 GHz, và 800 MHz với cấu hình AXI3 lớn): AW và AR mất 2 chu kỳ ở top AXI4, các lệnh đọc một beat liên tiếp cần độ sâu outstanding lớn hơn 4 để không có chu kỳ trống, và độ sâu logic ước lượng là 13 đến 15 cấp cổng (mục 13); chưa chạy synthesis hay phân tích timing. Việc còn mở: TBD-001 (công nghệ, diện tích, công suất), để TBD theo yêu cầu của người dùng. Mạch tổ hợp được đặc tả theo dạng tối ưu (mục 10.2, REQ-RTL-004, DEC-021). Quy tắc interleave AXI3 đã đối chiếu với Arm AXI Protocol Specification v1.0, IHI 0022B, mục 8.4 và 8.5, đã chuyển vào md_doc của skill (chưa đọc issue F); xem `research/axi3_write_interleave_source.md`. ASM-002, ASM-003 và DEP-004 đã được người dùng xác nhận.

Các file như bảng tiếng Anh ở trên. Chạy kiểm tra mô hình từ thư mục `verification/models/` bằng lệnh `python check_model.py 200 1`.
