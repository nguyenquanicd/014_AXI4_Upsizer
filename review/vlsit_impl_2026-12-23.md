# Implementation review of 014_AXI4_Upsizer - 2026-12-23

## 1. Summary

**EN.** The data path is correct for the traffic that the specification allows: conversion, packing, unpacking, slices, queues and reset match it, and the regression passes in a repaired copy (24 of 24 runs, 16 of 17 mutants detected). Two High problems remain at the M side, both shown by simulation. The AXI3 top can send first data items out of AW order, which breaks IHI 0022B 8.5. Reads with different IDs that the downstream legally answers in another order are corrupted without an error; the RTL follows the specification here, and the user decided on 2026-12-24 to keep the IDs and state in-order read data as a condition of use (DEC-027). The verification does not run as delivered (F-01, High). Verdict: **Conditional, weighted score 2.89 of 5 (one card for specification and RTL)**. Do not integrate the AXI3 top with interleave, before PB-01 is fixed, and never place either top behind a downstream that reorders reads.

**VI.** Đường dữ liệu đúng với các giao dịch mà spec cho phép; regression pass trong bản sao đã sửa đường dẫn (24/24 lần chạy, phát hiện 16/17 mutant). Còn hai lỗi High ở phía M, đều đã xác nhận bằng mô phỏng: top AXI3 có thể phát dữ liệu đầu tiên sai thứ tự AW (trái IHI 0022B 8.5), và dữ liệu đọc bị sai mà không báo lỗi khi phía M trả về khác thứ tự giữa các ID. Bộ kiểm tra giao kèm không chạy được (F-01). Kết luận: **Conditional, weighted score 2.89 of 5 (one card for specification and RTL)**.

| Item | Value |
|---|---|
| Design | `014_AXI4_Upsizer` |
| Review | Implementation review |
| Date | 2026-12-23 |
| Revision | commit 5d450de; the review changed no RTL, specification or testbench file. After the review, the user decision on PB-02 was added to the specification (DEC-027, not committed) |
| Review items | 15 |
| Items with issues | 8 |
| Potential bugs | 2 |
| Findings | 8 |
| Critical | 0 |
| High | 1 |
| Medium | 3 |
| Low | 4 |
| Waivable | 0 |
| Fixable | 8 |
| Engineer confirmed | 10 |
| Pending confirmation | 0 |

The severity rows count the findings (F) only. Potential bugs by severity: High 2, Medium 0, Low 0. Scores are in `scorecard.md`.

| Check run by the review | Result |
|---|---|
| Lint of both tops, Verilator 5.055 and slang | no error; warnings in F-07 |
| Existing regression, 8 configurations, 3 seeds | 24 of 24 runs pass |
| Review tests, 14 configurations, 3 seeds | 42 of 42 runs without a data or protocol assertion failure |
| Order of first data items, AXI3 M side | fails (PB-01) |
| Read data returned in another order, directed | fails (PB-02) |
| Existing mutants | 16 of 17 detected; number 14 survives and is equivalent for legal traffic (RI-14) |

## 2. Review items

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | Classification and attribute conversion | pass | none |
| RI-02 | Beat address and slot | pass | none |
| RI-03 | Write packing and lane steering (AXI4) | pass | none |
| RI-04 | Read unpacking and lane steering | issue | PB-02 |
| RI-05 | AXI3 write interleave and pending store | issue | PB-01 |
| RI-06 | Register slices and handshakes | pass | none |
| RI-07 | Queues and outstanding limits | pass | none |
| RI-08 | ID and ordering rules | issue | PB-01, PB-02 |
| RI-09 | Error responses | pass | none |
| RI-10 | Reset | issue | F-06 |
| RI-11 | Parameters | issue | F-03 |
| RI-12 | Latency and throughput | issue | F-08 |
| RI-13 | SDC and timing paths | not-assessable | F-05 |
| RI-14 | Verification quality | issue | F-01, F-04, PB-01 |
| RI-15 | Documents, file list and lint | issue | F-01, F-02, F-07 |

### RI-01 Classification and attribute conversion

- Scope: REQ-FUNC-002 to 006, 015, 017; OP-001
- RTL: `m_vlsit_ups_attribute.sv:86-149`
- Behaviour: Combinational. The pack flag needs AxCACHE[1], no lock, full S size, and INCR or a WRAP that is either smaller than one M word or aligned to it. INCR gives ceil((first slot + beats) / ratio) M beats; the largest sum is 510 and fits the 10-bit adder. A small WRAP moves the address to the wrap boundary and becomes one INCR beat. A large WRAP keeps the address and becomes INCR only when one beat is left. Any other transaction, reserved burst code included, passes unchanged through the default branch.
- Expected: REQ-FUNC-002 to REQ-FUNC-006; no 4KB crossing and never more beats than the S side
- Result: `pass`
- Related: none

### RI-02 Beat address and slot

- Scope: REQ-FUNC-007, REQ-RTL-004; OP-007
- RTL: `m_vlsit_ups_beat_addr.sv:81-124`
- Behaviour: A packed burst derives the slot from the first slot plus the beat index, with a wrap mask for a small WRAP. A burst that is not packed uses an address register: beat 0 takes the start address, later beats take the aligned address plus the size, FIXED holds it and WRAP wraps in the container. For 16 beats of 64 bytes the 10-bit container overflows to 0 and the mask becomes all ones, which is the wanted mask. Last is index equal to length, so the counter cannot run past the burst.
- Expected: AXI beat address definition and the slot rule of REQ-FUNC-007
- Result: `pass`
- Related: none

### RI-03 Write packing and lane steering (AXI4)

- Scope: REQ-FUNC-008, 009, 010; OP-002, OP-003
- RTL: `m_vlsit_ups_wr_pack.sv:84-131`
- Behaviour: WREADY needs a queue entry and, for a beat that completes an M word, a ready W slice; it uses registers only. Each accepted beat replaces the data and strobes of its slot. When the word is complete the merged beat goes to the slice and the accumulation register is cleared, so unwritten slots stay zero. The last beat pops the queue in the same cycle and the next transaction can start in the next cycle. Under back-pressure only completing beats stall. After reset the counter and the accumulation register are zero.
- Expected: REQ-FUNC-008 to REQ-FUNC-010, one S beat per cycle
- Result: `pass`
- Related: none

### RI-04 Read unpacking and lane steering

- Scope: REQ-FUNC-012, 013; REQ-ERR-001; OP-005, OP-006
- RTL: `m_vlsit_ups_rd_unpack.sv:91-152`
- Behaviour: An M beat is loaded when the word register is empty and the queue has an entry, or in the cycle of the last S beat of the word; if that beat also ends the transaction, a second queue entry is required. The slot of the beat address selects the data, RRESP and RID are copied, and RLAST comes from the length of the queue head. The incoming RID is stored but never compared with the transaction at the head, so a beat of another transaction is unpacked with the wrong attributes.
- Expected: REQ-FUNC-012 and REQ-FUNC-013 for the transaction that owns the read data
- Result: `issue`
- Related: PB-02

### RI-05 AXI3 write interleave and pending store

- Scope: REQ-FUNC-018, REQ-PARAM-005; OP-009
- RTL: `m_vlsit_ups_wr_interleave.sv:144-187`, `m_vlsit_ups_pending.sv:65-151`
- Behaviour: A W beat enters a one-beat stage. In the next cycle it uses the context with its ID or binds a free context to the oldest pending AW with that ID. The stage waits when neither exists, so a late AW is recovered (directed test D3), while more streams than contexts block the channel for good, as ERR-006 says. The store shifts on a take, and a push in the same cycle lands behind the shift. An M beat leaves as soon as its word is complete, with no memory of the AW order.
- Expected: REQ-FUNC-018 and the first-data-item order of IHI 0022B 8.5 on the M side
- Result: `issue`
- Related: PB-01

### RI-06 Register slices and handshakes

- Scope: REQ-IF-002, REQ-IF-003, REQ-RTL-002
- RTL: `m_vlsit_ups_slice.sv:56-110`
- Behaviour: READY is a register that falls one cycle after the skid register fills. A beat goes to the output register when that is free or consumed, otherwise to the skid register; when the output is consumed the skid beat moves up first, so order is kept. VALID holds and the payload is stable until READY. The two load selects cannot be 1 together. No top-level output depends on an input of the same cycle; I checked this by following each output back to registers, not with a tool.
- Expected: REQ-IF-002, REQ-IF-003 and one beat per cycle
- Result: `pass`
- Related: none

### RI-07 Queues and outstanding limits

- Scope: REQ-PARAM-003, REQ-FUNC-010
- RTL: `m_vlsit_sfifo_1clk.sv:61-101`, `m_vlsit_ups_wr_path.sv:162-163`, `m_vlsit_ups_wr_path.sv:313-325`
- Behaviour: The FIFO registers full, empty and count from the next occupancy; a push when full and a pop when empty are ignored. The AW or AR goes to the queue and the slice in the same cycle, because each is offered only when the other can take it. In AXI3 a counter of accepted and not fully converted AWs gives the limit. An entry is freed with the last W beat, not with the B response, so writes that wait for B are not limited; the specification asks for no more than that.
- Expected: AWREADY and ARREADY are 0 while the queue is full; no overflow
- Result: `pass`
- Related: none

### RI-08 ID and ordering rules

- Scope: REQ-FUNC-011, 014, 015; ASM-002, DEP-004
- RTL: `m_vlsit_ups_rd_path.sv:135-146`, `m_vlsit_ups_wr_interleave.sv:153-168`
- Behaviour: AW and AR leave in the order of acceptance with their IDs unchanged. The read queue entry does not hold the ID and nothing stops two ARs with different IDs from being outstanding, although AXI lets the other side answer them in any order. In AXI3 the W beats of different IDs leave in the order in which their words complete, which can differ from the AW order. B responses pass in the order received and need no state.
- Expected: AXI ordering rules on both interfaces
- Result: `issue`
- Related: PB-01, PB-02

### RI-09 Error responses

- Scope: REQ-ERR-001 to 004, REQ-FUNC-011
- RTL: `m_vlsit_ups_wr_path.sv:223-234`, `m_vlsit_ups_rd_unpack.sv:94-98`
- Behaviour: BID and BRESP go through the B slice as one vector. RRESP is loaded with the M word and given to every S beat made from it. No logic creates a response and no error changes the state of a counter or a queue, so traffic continues after SLVERR or DECERR. WLAST and RLAST inputs are not read (DEC-026); a wrong count of beats from outside is therefore not seen, which the specification accepts as an illegal input.
- Expected: REQ-ERR-001 to REQ-ERR-004
- Result: `pass`
- Related: none

### RI-10 Reset

- Scope: REQ-RESET-001, REQ-RESET-002, REQ-IF-004, REQ-RTL-003
- RTL: `m_vlsit_ups_slice.sv:94-104`, `m_vlsit_ups_wr_interleave.sv:257-278`
- Behaviour: Reset clears all valid flags, counters, pointers and the READY registers asynchronously. READY of AW, W, AR, B and R is 0 in reset and in the first cycle after the release. Payload registers have no reset and are read behind a valid flag. The accumulation registers of the AXI3 contexts also have no reset, although the memory table says so; this is safe, because a new context starts from zero data and strobes and not from the register.
- Expected: Values of section 7.3 and MEM-007
- Result: `issue`
- Related: F-06

### RI-11 Parameters

- Scope: REQ-PARAM-001 to 005
- RTL: `m_vlsit_axi4_upsizer.sv:154-159`, `m_vlsit_ups_attribute.sv:42-49`
- Behaviour: Ports, directions, defaults and parameter names agree with the specification for both tops; WID and the interleave parameter exist only in the AXI3 top, as intended. Ratios 2 to 128 give legal slot widths. With an ID width of 40 the AXI3 top elaborates, but the AXI4 top selects bits outside a 32-bit constant in the tie module. The header comment of the parameter says 1 or more. Nothing checks a value at elaboration, as REQ-PARAM-004 states.
- Expected: Every value of section 8 elaborates and works
- Result: `issue`
- Related: F-03

### RI-12 Latency and throughput

- Scope: REQ-PERF-001, REQ-PERF-002
- RTL: `m_vlsit_ups_wr_pack.sv:88-98`, `m_vlsit_ups_rd_unpack.sv:101-111`
- Behaviour: From the code: AW, AR, B and AXI4 W take one register stage, AXI3 W two (stage and slice) and R two (word register and slice). The word register reloads in the cycle of its last S beat and the write queue head changes at the edge of the last beat, so no idle cycle is needed between beats or transactions while the queue has room. Measured in 42 review runs with back-to-back traffic: W and R moved one S beat per cycle for packed, steered and single-beat transactions, except single beats at depth 2 (F-08); latency was AW 1, AR 1, B 1 and R 2. Directed single beats gave W 1 cycle (AXI4) and 2 cycles (AXI3).
- Expected: One S beat per cycle without a bubble; latency 1, 1, 1 or 2, 1 and 2 cycles
- Result: `issue`
- Related: F-08

### RI-13 SDC and timing paths

- Scope: REQ-PD-001, REQ-CLK-001, TBD-001
- RTL: `m_vlsit_ups_wr_interleave.sv:140-226`, `m_vlsit_ups_rd_unpack.sv:108`
- Behaviour: The SDC file creates one clock with a period that the SoC must set, stops when it is missing and declares no exception. No frequency and no synthesis result exist, so slack cannot be judged. By reading, the longest candidates are the AXI3 path from the stage ID through the pending search, the attribute select, the slot logic and the M-wide merge to a slice, and the read path from the beat index through slot and last logic to RREADY. Both grow with the depth and the ratio.
- Expected: Constraints complete for a stated clock, with a timing report
- Result: `not-assessable`
- Related: F-05

### RI-14 Verification quality

- Scope: REQ-VER-001, REQ-VER-002, sections 15.2 and 15.3
- RTL: `m_vlsit_ups_wr_interleave.sv:164`, `m_vlsit_ups_rd_unpack.sv:141`
- Behaviour: The RTL lines above are the two points that no delivered check covers. The testbench has manager and subordinate models, a byte memory, reference functions, 33 assertions and 17 mutants. It does not start from the repository, because the files were renamed and the file lists are missing. In a repaired copy: the 8 configurations with 3 seeds gave 24 passes in 24 runs. 16 of 17 mutants were detected. By reading, the survivor (number 14, RREADY high without a second queue entry) is equivalent for legal traffic: an R beat for a later read cannot arrive before its AR is in the queue. It shows no RTL bug, but it proves nothing about REQ-FUNC-014 and should be replaced. It checks the WID and the data of the M side, but not the order of the first data items, and its subordinate always answers reads in order.
- Expected: Every requirement has a check that can run and can fail
- Result: `issue`
- Related: F-01, F-04, PB-01

### RI-15 Documents, file list and lint

- Scope: Sections 14.1 to 14.3, REQ-RTL-001 to 003
- RTL: `m_vlsit_axi4_upsizer.sv:154`, `m_vlsit_axi3_upsizer.sv:157`, `m_vlsit_ups_pending.sv:126`
- Behaviour: Both tops are structural and the modules follow the hierarchy of section 14.2. The delivered file list lacks the tie module, so neither top elaborates from it. With the library files added, Verilator 5.055 with all warnings gives no error, 8 warnings for the AXI3 top and 5 for the AXI4 top, and slang gives no error. There is no latch, no combinational loop reported and no multiple driver. The structural script lists only resetless payload registers and constant divisions in parameters, which are intended.
- Expected: Section 14 and a file list that builds the design
- Result: `issue`
- Related: F-01, F-02, F-07

## 3. Potential bugs

### PB-01 AXI3: the first data items on the M side can leave out of AW order

- Location: `m_vlsit_ups_wr_interleave.sv:153`, `m_vlsit_ups_wr_interleave.sv:164`
- Trigger: AXI3 top, interleave depth 2 or more. AW id 1 (packed, 4 beats), then AW id 2 (1 beat, not packable). The manager sends W data in the legal order id 1, id 2, id 1, id 1, id 1.
- Behaviour: The beat of id 2 completes its M word at once and leaves in cycle 12 with WID 2. The first M beat of id 1 leaves only when its fourth S beat arrives, in cycle 15. So the M side shows AW 1, AW 2, W 2, W 1. In random review runs, transactions whose first M beat overtook an older one, per configuration over 3 seeds: axi3_def: 59 of 1641; axi3_il4: 165 of 1641; axi3_r128: 315 of 921; axi3_r2: 0 of 1295. The S-side stimulus was out of order 0 times.
- Expected: IHI 0022B 8.5: the first data item of each transaction arrives in the order of the addresses. The specification quotes this rule in ASM-008 and demands it from its own S-side manager in ASM-003.
- Impact: The M side violates the AXI3 protocol for legal S-side traffic. A subordinate that uses the first-item order to link data with addresses can write to the wrong address or hang; a protocol checker reports an error.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Done: directed test D1 in `logs/directed.log` of the review folder. For the regression, add a monitor that stores the AW order and compares it with the first W beat of each transaction.
- Verdict: `fix`
- Fix: Send the M-side AW when the first M beat of its transaction is ready, so that the AW order follows the first-data order. AXI3 sets no order between AWs of different IDs, and the order within one ID is kept because the oldest entry binds first. The pending store must then hold the converted AW payload, and REQ-FUNC-014 changes for the AXI3 write path. Holding back the W beat instead is not enough: the single stage would block the older transaction and deadlock. This proposal has not been simulated. Until then, use interleave depth 1 with a manager that does not interleave; the review runs at depth 1 showed no overtaking.
- Why: The first M beat of a transaction then never overtakes the address of an older one, because both are issued by the same event.
- VI: AXI3: dữ liệu đầu tiên của transaction sau có thể ra M side trước transaction cũ hơn, trái IHI 0022B 8.5. Đã xác nhận bằng mô phỏng. Hướng sửa: phát AW phía M cùng lúc với beat M đầu tiên của transaction đó (chưa mô phỏng).

```systemverilog
// store the AW payload in the pending entry; issue AW with the first M beat (sketch)
assign w_first_m = w_word_last & ~w_ctx_aw_sent;                // first M beat of this context
assign w_proc    = w_use & (~w_word_last | (i_beat_ready & (~w_first_m | i_aw_slice_ready)));
assign o_aw_send = w_proc & w_first_m;                         // to the AW slice
```

### PB-02 Read data returned out of AR order is corrupted without an error

- Location: `m_vlsit_ups_rd_unpack.sv:94`, `m_vlsit_ups_rd_unpack.sv:141`, `m_vlsit_ups_rd_path.sv:142`
- Trigger: Two outstanding ARs with different IDs, for example id 1 with 4 beats and id 2 with 2 beats, and a subordinate or interconnect that answers id 2 first. AXI allows this answer.
- Behaviour: The word of id 2 is unpacked with the length, address and slots of id 1. The S side gets 4 beats with RID 2 instead of 2, starting at the wrong slot, then 2 beats with RID 1 instead of 4. RRESP stays OKAY. Seen in directed test D2.
- Expected: Either the data are linked by RID, or the M side cannot reorder. The RTL follows REQ-FUNC-014 and ASM-002, which put the duty on the downstream; the IP itself still sends different IDs, which permits reordering.
- Impact: Silent data corruption and a broken S-side protocol when the IP is connected to an ordinary interconnect or a memory controller that reorders by ID. Nothing in the hardware reports it.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Done: directed test D2. In the regression, let the subordinate model answer different ARIDs in random order; it must fail, which shows that the condition of use is needed. For the SoC, check the condition for each instance.
- Verdict: `fix`
- Fix: User decision of 2026-12-24: the IDs stay unchanged and the RTL does not change. The specification now states in-order read data as a condition of use (section 1.2, section 6.3, ERR-004, DEC-027). A single M-side ARID was offered and not chosen.
- Why: The integrator sees the condition and two ways to meet it before connecting the IP. The hardware still does not detect a violation, so the risk stays with the SoC integration.
- VI: Hai lệnh đọc khác ID mà phía M trả dữ liệu đảo thứ tự (AXI cho phép) thì dữ liệu phía S sai mà không báo lỗi. Đã xác nhận bằng mô phỏng. RTL đúng theo ASM-002, nhưng giả định này không được phần cứng bảo đảm. Người dùng quyết định ngày 2026-12-24: giữ nguyên ID, không sửa RTL, ghi rõ điều kiện sử dụng trong spec (DEC-027). Phần cứng vẫn không phát hiện vi phạm.

## 4. Findings

**Findings register.** The engineer replaces `Pending` with one of `Fix RTL`, `Update document`, `Waive`, `Need more info` and fills Engineer, Date (YYYY-MM-DD) and Resolution.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| F-01 | High | The delivered verification does not run | `verification/tests/verificationvlsit_run_sim.py:11`, `verification/tests/verificationvlsit_run_sim.py:47`, `verification/tests/verificationvlsit_run_sim.py:69`, `Makefile:19-40` | fix | Fix RTL | Nguyen Quan | 2026-12-25 | Done: runner and file names fixed in commit f9e1351; make lint, comb, verify and mutants work, make rule needs SKILL=<checker folder> when the skill is not under HOME |
| F-02 | Medium | The RTL file list does not elaborate | `rtl/filelist.f:4-15`, `rtl/axi3/m_vlsit_axi3_upsizer.sv:157`, `rtl/axi4/m_vlsit_axi4_upsizer.sv:154` | fix | Fix RTL | Nguyen Quan | 2026-12-25 | Done: rtl/filelist.f lists the tie module and the tie cells; both tops elaborate from it (make lint) |
| F-03 | Low | ID width above 32 breaks only the AXI4 top | `rtl/axi4/m_vlsit_axi4_upsizer.sv:154-159`, `rtl/axi4/m_vlsit_axi4_upsizer.sv:32` | fix | Update document | Nguyen Quan | 2026-12-25 | Done: ID width 1 to 32 in REQ-PARAM-002 and REQ-PARAM-004 (DEC-025) |
| F-04 | Medium | Evidence for several requirements is missing | `spec/AXI4_Upsizer_Design_Specification.md:713-721`, `spec/AXI4_Upsizer_Design_Specification.md:740-744`, `README.md:7` | fix | Fix RTL | Nguyen Quan | 2026-12-25 | Done: TEST-012, TEST-014, TEST-016, TEST-019, the late AW case and COV-001 to COV-006 added; 16 configurations, result in verification/docs/regression_report.md; no functional RTL change |
| F-05 | Medium | No clock target and no timing result | `sdc/m_vlsit_axi_upsizer.sdc:9-16`, `spec/AXI4_Upsizer_Design_Specification.md:918` | fix | Need more info | Nguyen Quan | 2026-12-25 | Open: technology and clock target needed from the SoC owner (TBD-001) |
| F-06 | Low | AXI3 context accumulation registers have no reset | `rtl/common/m_vlsit_ups_wr_interleave.sv:265-278`, `spec/AXI4_Upsizer_Design_Specification.md:592` | fix | Update document | Nguyen Quan | 2026-12-25 | Done: MEM-007, REQ-RESET-001 and RST-AXI say that only the valid flags of the contexts are reset; RTL kept |
| F-07 | Low | Lint warnings remain | `rtl/common/m_vlsit_ups_pending.sv:126`, `rtl/common/m_vlsit_ups_wr_path.sv:266`, `rtl/axi3/m_vlsit_axi3_upsizer.sv:206` | fix | Fix RTL | Nguyen Quan | 2026-12-25 | Done: lint warnings removed from the RTL; only the unused LAST inputs stay, reason in verification/tests/vlsit_lint.vlt (DEC-026) |
| F-08 | Low | One beat per cycle is not reached at depth 2 with single-beat transactions | `rtl/common/m_vlsit_ups_rd_path.sv:146`, `rtl/common/m_vlsit_ups_rd_unpack.sv:103`, `spec/AXI4_Upsizer_Design_Specification.md:163` | fix | Update document | Nguyen Quan | 2026-12-25 | Done: depth condition added to REQ-PERF-001 and PERF-001; RTL kept |
| PB-01 | High | AXI3: the first data items on the M side can leave out of AW order | `m_vlsit_ups_wr_interleave.sv:153`, `m_vlsit_ups_wr_interleave.sv:164` | fix | Fix RTL | Nguyen Quan | 2026-12-25 | Done: DEC-028, commit ae1ca02; regression 42 of 42 pass |
| PB-02 | High | Read data returned out of AR order is corrupted without an error | `m_vlsit_ups_rd_unpack.sv:94`, `m_vlsit_ups_rd_unpack.sv:141`, `m_vlsit_ups_rd_path.sv:142` | fix | Update document | Nguyen Quan | 2026-12-25 | Done: condition of use DEC-027, commit 3777100; RTL kept, not detected by the hardware |

### F-01 The delivered verification does not run

- Severity: `High`
- Evidence: `verification/tests/verificationvlsit_run_sim.py:11`, `verification/tests/verificationvlsit_run_sim.py:47`, `verification/tests/verificationvlsit_run_sim.py:69`, `Makefile:19-40`
- Assessment: FACT. The runner expects `tb_ups.sv` and `ups_axi_chk.sv` beside it and `rtl/<profile>/filelist.f`. The files are now `env/verificationtb_ups.sv` and `tests/verificationups_axi_chk.sv`, the profile lists do not exist, and the IP path `..` points to `verification/`. `make verify` compiles one top with Icarus and leaves out the checker and the tie module. Two Makefile paths belong to one PC. The README gives commands that no longer exist.
- Verdict: `fix`
- Fix: Restore the four file names, put the runner, testbench and checker in one folder, add one file list per profile, and correct the IP path. Let `make verify` call the runner.
- Why: The regression passes in the copy where only these points were repaired, so nothing else stops it.
- VI: Môi trường kiểm tra không chạy được từ repo vì file bị đổi tên, thiếu filelist và sai đường dẫn.

### F-02 The RTL file list does not elaborate

- Severity: `Medium`
- Evidence: `rtl/filelist.f:4-15`, `rtl/axi3/m_vlsit_axi3_upsizer.sv:157`, `rtl/axi4/m_vlsit_axi4_upsizer.sv:154`
- Assessment: FACT. The list has no `m_vlsit_tie` and no tie cells. Verilator stops with a missing module for both tops. The specification promises one list per profile.
- Verdict: `fix`
- Fix: Add the library files to the list, or deliver `rtl/axi4/filelist.f` and `rtl/axi3/filelist.f` with them.
- Why: The same sources elaborate without an error once the library files are listed.
- VI: `rtl/filelist.f` thiếu module `m_vlsit_tie`, cả hai top đều không elaborate được.

```systemverilog
// rtl/filelist.f
../../000_Common/rtl_cells/VLSIT_CELL_TIEH.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEL.sv
../../000_Common/rtl_lib/m_vlsit_tie.sv
```

### F-03 ID width above 32 breaks only the AXI4 top

- Severity: `Low`
- Evidence: `rtl/axi4/m_vlsit_axi4_upsizer.sv:154-159`, `rtl/axi4/m_vlsit_axi4_upsizer.sv:32`
- Assessment: FACT. At 40 bits lint reports a select outside a 32-bit constant in `m_vlsit_tie`. DEC-025 limits the ID to 32, but REQ-PARAM-002 and the RTL comment say no upper limit. The tied value feeds a port that the AXI4 path does not use.
- Verdict: `fix`
- Fix: Correct the comment to 1 to 32, or tie the port with a fill literal, which removes the limit.
- Why: A fill literal has the width of its target, so no constant is indexed.
- VI: ID rộng hơn 32 bit chỉ làm hỏng top AXI4; comment RTL ghi "1 or more" là sai.

```systemverilog
assign w_tie_wid = '0;   // needs the user's agreement, because the rules ask for the tie module
```

### F-04 Evidence for several requirements is missing

- Severity: `Medium`
- Evidence: `spec/AXI4_Upsizer_Design_Specification.md:713-721`, `spec/AXI4_Upsizer_Design_Specification.md:740-744`, `README.md:7`
- Assessment: FACT. There is no log, lint, coverage, synthesis or formal result in the folder. TEST-014 and TEST-016 have no implementation, TEST-022 runs on the Python model and not on the RTL, and TEST-019 has no run with ID width 16. COV-002 to COV-004 are not collected, and ratios 8 to 64 have no configuration. The longest INCR burst of the testbench has 64 beats. The review closed part of this in its own copy: ratios 8, 16, 32 and 64, bursts of 256 beats (S widths up to 64 bits) and the latency were simulated without a data error (42 of 42 runs).
- Verdict: `fix`
- Fix: Replace mutant 14 by one that legal traffic can expose, for example a queue head released one beat early. Add the latency test, a 256-beat burst, ratios 8 to 64 and an ID width of 16 to the regression, run a structural path check for REQ-IF-003, and store the logs with tool versions.
- Why: Each requirement then has a result that another person can repeat.
- VI: Thiếu bằng chứng: không có log, chưa có TEST-014, TEST-016, tỉ lệ 8 đến 64, burst 256 beat.

### F-05 No clock target and no timing result

- Severity: `Medium`
- Evidence: `sdc/m_vlsit_axi_upsizer.sdc:9-16`, `spec/AXI4_Upsizer_Design_Specification.md:918`
- Assessment: FACT. The frequency is open (TBD-001) and the design was never synthesized here. INFERENCE: the AXI3 stage-to-slice path is the first candidate to fail at a high clock with a 1024-bit M side, because one stage does the search, the slot logic and the merge.
- Verdict: `fix`
- Fix: Choose a technology and a clock, then synthesize the default and the largest configuration of both tops. If the AXI3 path fails, register the search result in the stage.
- Why: Only a report with a stated clock can show that one register stage is enough.
- VI: Chưa có tần số đích và chưa tổng hợp nên không đánh giá được timing.

### F-06 AXI3 context accumulation registers have no reset

- Severity: `Low`
- Evidence: `rtl/common/m_vlsit_ups_wr_interleave.sv:265-278`, `spec/AXI4_Upsizer_Design_Specification.md:592`
- Assessment: FACT. MEM-007 and REQ-RESET-001 ask for a reset to zero. The RTL gives a new context zero data and strobes instead, so the function is right and the registers are cheaper.
- Verdict: `fix`
- Fix: Change MEM-007 and section 7.3 to say that only the valid flags of the contexts are reset; keep the RTL.
- Why: The document then describes the safe behaviour that the RTL has.
- VI: Thanh ghi tích lũy của context AXI3 không reset như MEM-007 ghi; chức năng vẫn đúng, nên sửa tài liệu.

### F-07 Lint warnings remain

- Severity: `Low`
- Evidence: `rtl/common/m_vlsit_ups_pending.sv:126`, `rtl/common/m_vlsit_ups_wr_path.sv:266`, `rtl/axi3/m_vlsit_axi3_upsizer.sv:206`
- Assessment: FACT. Verilator: for the last pending entry the index compare is always true; six output pins are left open across the two tops; `i_axi_wlast`, `i_axi_rlast` and the internal `i_s_w_id` of the AXI4 build are unused. The unused LAST inputs are protocol ports and cannot be removed (DEC-026). slang adds sign and width style warnings on casts and loop indices; I found none that changes a value.
- Verdict: `fix`
- Fix: Give the last entry its own shift condition, connect open outputs to named unused signals, and use unsigned loop constants. Record the reason for the LAST inputs in the lint setup.
- Why: The remaining list then holds only the protocol inputs, so a new warning is visible.
- VI: Còn cảnh báo lint: một phép so sánh luôn đúng, các output để hở, input LAST không dùng (là port của giao thức).

```systemverilog
logic w_shift;                                   // per entry
if (gen_idx < PARA_PENDING_DEPTH - 1) begin : gen_shift
  assign w_shift = w_take & (w_hit_idx <= $bits(w_hit_idx)'(gen_idx));
end else begin : gen_shift_last
  assign w_shift = w_take;                       // every hit index is at or below the last entry
end
```

### F-08 One beat per cycle is not reached at depth 2 with single-beat transactions

- Severity: `Low`
- Evidence: `rtl/common/m_vlsit_ups_rd_path.sv:146`, `rtl/common/m_vlsit_ups_rd_unpack.sv:103`, `spec/AXI4_Upsizer_Design_Specification.md:163`
- Assessment: FACT. With both depths at 2, 32 single-beat reads took 62 cycles and 32 single-beat writes took 47 cycles, without back-pressure. The 8-beat bursts ran at full rate, and depth 4 ran at full rate in all tests. INFERENCE: a read entry stays in the queue for about 4 cycles (AR slice, answer, word register, last beat), so two entries give one beat in two cycles. The write figure may also include the delay of the testbench manager between AW and W.
- Verdict: `fix`
- Fix: Limit REQ-PERF-001 to a depth that covers the round trip of the downstream, and state the rule: depth at least round-trip cycles divided by the S beats of one transaction. The RTL needs no change.
- Why: The requirement then promises what a finite queue can give, and the integrator knows how to choose the depth.
- VI: Với độ sâu 2 và giao dịch 1 beat, IP không đạt 1 beat mỗi chu kỳ (đọc 62, ghi 47 chu kỳ cho 32 beat). Nên bổ sung điều kiện về độ sâu vào REQ-PERF-001.

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Decide the fix of PB-01 together with the specification owner | RTL and specification | yes |
| Check the read-order condition of use for each instance (PB-02) | SoC integration | yes |
| Repair the runner, file names and file lists (F-01, F-02) | Verification and RTL | yes |
| Add the order monitor, a reordering read model and the missing tests (F-04) | Verification | yes |
| Choose a clock and synthesize (F-05) | SoC owner | yes |
| Correct documents and lint (F-03, F-06, F-07, F-08) | RTL and specification | no |

**Audit of the review.** The gate script selected F-02. Its evidence was opened again and the finding is correct (true positive).

## 6. Limits

- Tests ran on an unmodified copy of the RTL. In the copy, file names, folder layout and file lists were repaired and the Python path was given to the simulator; the repository was not changed.
- The review test selection is shorter than the full regression. 32 of its 42 runs are marked FAIL by the testbench only because two assertions were never triggered (AXI-05 and AXI-06 on the M side, B held while BREADY is low); no data check and no assertion failed in 42 runs.
- One review configuration (12-bit address) first failed the 4KB assertion on both sides, because the added 256-beat read was illegal there. The test was corrected and the three seeds were run again; the table counts the repeated runs.
- The fix proposed for PB-01 was not simulated. PB-02 is handled in the specification only.
- No synthesis, timing, formal or CDC tool was run. The claim that no output depends on an input of the same cycle comes from reading. An ID width of 16 was not simulated.
- IHI 0022B 8.3 and 8.5 were read. IHI 0022H.c was not available, so its clauses are cited only through the specification.
- Registers, interrupts, CDC, power intent, security and a market comparison were left out as agreed.
