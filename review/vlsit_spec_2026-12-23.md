# Specification review of 014_AXI4_Upsizer - 2026-12-23

## 1. Summary

**EN.** The specification is detailed and traceable: every requirement has a source and a test, and the conversion formulas are complete. Two High problems concern the M side. REQ-FUNC-018 sends AXI3 write data in the order of completion, against the first-data-item rule that the specification itself quotes. REQ-FUNC-014 relies on a downstream that never reorders reads, while the IP sends different IDs that permit it; the user decided on 2026-12-24 to keep the IDs, and the specification now states this as a condition of use (DEC-027). The clock target is open, and the test plan cannot reach its own ratio coverage. Verdict: **Conditional, weighted score 2.89 of 5 (one card for specification and RTL)**.

**VI.** Spec chi tiết và truy vết tốt, công thức chuyển đổi đầy đủ. Hai vấn đề High ở phía M: REQ-FUNC-018 phát dữ liệu ghi AXI3 theo thứ tự hoàn thành, trái quy tắc mà chính spec đã trích; REQ-FUNC-014 dựa vào giả định phía M không đảo thứ tự đọc trong khi IP vẫn gửi nhiều ID. Chưa có tần số đích, và kế hoạch test không đạt được coverage về tỉ lệ. Kết luận: **Conditional, weighted score 2.89 of 5 (one card for specification and RTL)**.

| Item | Value |
|---|---|
| Design | `014_AXI4_Upsizer` |
| Review | Specification review |
| Date | 2026-12-23 |
| Revision | commit 5d450de; the review changed no RTL, specification or testbench file. After the review, the user decision on PB-02 was added to the specification (DEC-027, not committed) |
| Review items | 15 |
| Items with issues | 12 |
| Potential bugs | 3 |
| Findings | 9 |
| Critical | 0 |
| High | 0 |
| Medium | 3 |
| Low | 6 |
| Waivable | 0 |
| Fixable | 8 |
| Engineer confirmed | 12 |
| Pending confirmation | 0 |

The severity rows count the findings (F) only. Potential bugs by severity: High 2, Medium 0, Low 1. Scores are in `scorecard.md`.

## 2. Review items

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | Classification and attribute conversion | issue | F-09 |
| RI-02 | Beat address and slots | pass | none |
| RI-03 | Write packing | issue | F-05 |
| RI-04 | Read unpacking | issue | F-05, F-08 |
| RI-05 | AXI3 write interleave and pending store | issue | PB-01, PB-03 |
| RI-06 | Register slices and handshakes | pass | none |
| RI-07 | Queues and outstanding limits | issue | F-01 |
| RI-08 | ID and ordering rules | issue | PB-01, PB-02 |
| RI-09 | Error responses | pass | none |
| RI-10 | Reset | issue | F-07 |
| RI-11 | Parameters | issue | F-04 |
| RI-12 | Latency and throughput | issue | F-01, F-06 |
| RI-13 | SDC and timing paths | issue | F-02 |
| RI-14 | Verification quality | issue | F-03, PB-01, PB-02 |
| RI-15 | Documents and traceability | issue | F-08 |

### RI-01 Classification and attribute conversion

- Scope: REQ-FUNC-002 to 006, 015, 017; section 10.2
- Behaviour: The specification gives one packable condition and three conversion cases with formulas for address, size, length and burst. INCR counts the M words touched, a small WRAP becomes one INCR beat at the wrap boundary, a large WRAP must start aligned to the M width. Everything else passes unchanged. The formulas and the implementation form of section 10.2 agree for the first and last beat, unaligned starts and one-beat results. A WRAP of exactly one M word with an unaligned start is sent beat by beat although it fits in one M beat.
- Expected: AXI rules for Modifiable transactions, no 4KB crossing
- Result: `issue`
- Related: F-09

### RI-02 Beat address and slots

- Scope: REQ-FUNC-007, section 9, OP-007
- Behaviour: The beat address is defined for FIXED, INCR and WRAP, the slot is the S-width field of the address inside the M word, and the byte order is stated as unchanged. The implementation form uses only the low address bits and names the mask of a WRAP container. Beat 0 uses the unaligned start address and later beats the aligned one. A burst that crosses 4KB is excluded as illegal, so carrying only the low bits is enough.
- Expected: AXI definition of the beat address
- Result: `pass`
- Related: none

### RI-03 Write packing

- Scope: REQ-FUNC-008, 009, 010; OP-002, OP-003
- Behaviour: A beat is accepted only while an AW is waiting for data. Packed beats collect in slots and an M beat leaves at the last slot of a word or the last S beat; other beats give one M beat each. Unwritten slots carry zero data and strobes. Back-pressure is defined: only a beat that completes a word waits for the slice. REQ-FUNC-008 says that WLAST equals the input, while DEC-026 says that it is generated and the input is not used; the two differ when the input is wrong.
- Expected: One definition of WLAST for the RTL writer
- Result: `issue`
- Related: F-05

### RI-04 Read unpacking

- Scope: REQ-FUNC-001, 012, 013; OP-005, OP-006
- Behaviour: Each M word gives the S beats whose addresses lie in it, one per cycle, with RID and RRESP copied and RLAST on the last beat of the transaction. The word register reloads in the cycle of its last beat. REQ-FUNC-012 links RLAST to the M-side input, against DEC-026. REQ-FUNC-001 says that the same set of bytes is read on both sides; a packed read of a partial word fetches more bytes than asked for, which is legal for a Modifiable read but not what the sentence says.
- Expected: Statements that match the over-fetch and the generated RLAST
- Result: `issue`
- Related: F-05, F-08

### RI-05 AXI3 write interleave and pending store

- Scope: REQ-FUNC-018, OP-009, ERR-006, ASM-003
- Behaviour: A W beat goes to the context of its WID or binds a free context to the oldest pending AW with that ID. M beats leave in the order of completion. That order ignores the AW order, so a short transaction can overtake the first M beat of an older packed one. For a beat that comes before its AW the text gives two answers: REQ-FUNC-018 and TEST-021 let it wait, ERR-006, ASM-003 and section 6.3 call it not specified. More streams than contexts block the channel for good, and this is stated.
- Expected: IHI 0022B 8.5 on both sides and one answer for a late AW
- Result: `issue`
- Related: PB-01, PB-03

### RI-06 Register slices and handshakes

- Scope: REQ-IF-002, REQ-IF-003, REQ-RTL-002, DEC-012
- Behaviour: Each channel has an output register, a skid register and a registered READY. VALID holds with a stable payload, no output depends on an input of the same cycle, and the packer takes a beat that does not complete a word without looking at the slice. The behaviour at a full skid register and its recovery is clear, and it permits full throughput. The invariants INV-005 and INV-006 repeat the rule in a form that can be asserted.
- Expected: AXI handshake rules and full throughput
- Result: `pass`
- Related: none

### RI-07 Queues and outstanding limits

- Scope: REQ-PARAM-003, FEAT-006, DEC-024
- Behaviour: A queue entry lives from the acceptance of the address to the last S beat of its data. AWREADY and ARREADY are 0 while the queue is full. For writes the entry is free before the B response comes, so the count of writes waiting for B has no limit in the IP. The application table says that depth 4 at about 10 ns per entry hides a memory latency of about 100 ns; four such entries cover only 40 ns.
- Expected: A depth rule that follows from latency and burst length
- Result: `issue`
- Related: F-01

### RI-08 ID and ordering rules

- Scope: REQ-FUNC-014, ASM-002, DEC-008, DEP-004
- Behaviour: All transactions stay in the order of acceptance and the IDs pass unchanged. Read data must come back in AR order without interleave; ASM-002 puts this on the downstream and the user confirmed it. AXI gives no such promise for different IDs, so the M side permits exactly what the IP cannot handle, and ERR-004 says that it is not detected. B responses pass in any order and need no rule.
- Expected: An M side whose legal answers the IP can handle
- Result: `issue`
- Related: PB-01, PB-02

### RI-09 Error responses

- Scope: REQ-ERR-001 to 004, section 12
- Behaviour: BRESP passes, RRESP is copied to each S beat of the word, and the IP never creates a response. Illegal inputs and a silent downstream are listed with the statement that they are not detected and that reset is the only recovery. For a packed read an error on over-fetched bytes also reaches the S beats of that word, which follows from the copy rule and is safe. The section leaves no error path undecided, apart from ERR-006, which is handled in item 5.
- Expected: Every error source has a stated result
- Result: `pass`
- Related: none

### RI-10 Reset

- Scope: REQ-RESET-001, 002, REQ-IF-004, section 7.3
- Behaviour: Reset is active low, asserted at any time and released synchronously outside the IP. Outputs are 0 in reset, READY stays 0 for one cycle, and traffic in flight is lost on both sides together. Section 7.3 says that every READY is 1 from the second cycle, but WREADY and the M-side RREADY stay 0 until an address is accepted (REQ-FUNC-010). The text asks for a reset of the context accumulation, which the function does not need.
- Expected: Reset values that agree with the handshake rules
- Result: `issue`
- Related: F-07

### RI-11 Parameters

- Scope: REQ-PARAM-001 to 005, section 8
- Behaviour: Widths, depths and the interleave depth have ranges, defaults and invalid combinations, and illegal values are declared unchecked. REQ-PARAM-002 gives the ID no upper limit, while section 8 and DEC-025 stop at 32. The width table allows 8 to 1024 on both sides, but S = 1024 and M = 8 can never be legal; the usable ranges are 8 to 512 and 16 to 1024, as the RTL comments say.
- Expected: One range per parameter
- Result: `issue`
- Related: F-04

### RI-12 Latency and throughput

- Scope: REQ-PERF-001, REQ-PERF-002, section 13
- Behaviour: Throughput is one S beat per cycle without a bubble, and the latency is given for each channel from handshake to VALID. The W latency is 1 cycle for AXI4 and 2 for AXI3 because of the stage. Row PERF-002 of section 13, marked Hard, gives W as 1 cycle for all. TEST-014 measures only the AXI4 default configuration, so the AXI3 value has no test. The requirement holds for all configurations, but at depth 2 single-beat transactions cannot keep one beat per cycle, because an entry lives for the whole round trip.
- Expected: The same numbers in every table and a test for each
- Result: `issue`
- Related: F-01, F-06

### RI-13 SDC and timing paths

- Scope: REQ-PD-001, section 17, TBD-001
- Behaviour: One clock, no exception, interface delays owned by the SoC. The section names path classes but no budget, and the frequency, corner and library are open (TBD-001, kept open by DEC-022). The application table speaks of 400 MHz and 1 GHz without making them targets. With M = 1024 and 4 contexts the search, slot decode and merge share one cycle, so the architecture cannot be judged until a clock is chosen.
- Expected: A target clock and a timing budget
- Result: `issue`
- Related: F-02

### RI-14 Verification quality

- Scope: REQ-VER-001, 002, section 15
- Behaviour: Every requirement has a test, and 22 tests, 9 assertions and 6 coverage points are listed. COV-002 asks for all ratios from 2 to 128, but the configurations of section 8 give only 2, 4 and 128. TEST-019 asks for ID width 16 on a configuration with width 1. No test or assertion covers the order of the first data items on the M side, and TEST-021 even expects the order of completion. SVA-008 only watches the read order.
- Expected: A plan that can reach its own coverage and test the cited protocol rules
- Result: `issue`
- Related: F-03, PB-01, PB-02

### RI-15 Documents and traceability

- Scope: Sections 2, 6.2, 14, 20
- Behaviour: Requirements, decisions and assumptions have IDs, dates and sources, and the trace to tests is complete. Some texts disagree: section 14.2 says that the tops tie nothing and lists the tie module below; section 2.3 cites issue F for the interleave rules and ASM-008 says issue F was not read; the M-side WREADY input carries the S-side description; section 14.2 promises a file list per profile.
- Expected: No contradiction inside the document
- Result: `issue`
- Related: F-08

## 3. Potential bugs

### PB-01 Order of completion contradicts the AXI3 rule for first data items

- Location: REQ-FUNC-018 (line 146), section 10.4 (line 578), TEST-021 (line 719), DEP-004 (line 891)
- Trigger: AXI3 top with two contexts: an older packed transaction and a younger one whose first beat already completes an M word.
- Behaviour: The specification lets the RTL send the first M beat of the younger transaction before the first M beat of the older one. Simulation of the RTL shows this order (implementation review, PB-01).
- Expected: IHI 0022B 8.5: first data items arrive in the order of the addresses. ASM-008 quotes this rule and ASM-003 demands it from the S-side manager.
- Impact: Every RTL that follows the specification violates the protocol on the M side. A downstream that relies on the rule can mix up write data.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Read IHI 0022B 8.5 together with REQ-FUNC-018; directed test D1 of the review shows the order. Add a requirement and an assertion for it.
- Verdict: `fix`
- Fix: Add to REQ-FUNC-018: the first M beat of each transaction leaves in the order of the M-side AWs. The simplest way to reach it is to issue the M-side AW with the first M beat of its transaction and to relax REQ-FUNC-014 for AXI3 writes with different IDs. Correct TEST-021 and WF-013 to match.
- Why: The rule then holds by construction, and the test plan checks it instead of the opposite.
- VI: "Order of completion" trong REQ-FUNC-018 trái với IHI 0022B 8.5 mà chính spec đã trích ở ASM-008. Cần thêm yêu cầu về thứ tự dữ liệu đầu tiên phía M.

### PB-02 The M side permits read reordering that the IP cannot handle

- Location: REQ-FUNC-014 (line 142), ASM-002 (line 880), ERR-004 (line 616)
- Trigger: Two outstanding reads with different IDs and a downstream that answers them in another order, as AXI allows.
- Behaviour: The IDs pass unchanged and the unpacker uses the attributes of the oldest AR. The specification declares the result not specified and not detected. In simulation the data and the beat counts on the S side were wrong with an OKAY response.
- Expected: An IP that calls its M side an AXI manager should accept every legal answer, or prevent the ones it cannot use.
- Impact: Silent data corruption behind a normal interconnect. The assumption is recorded and was confirmed (DEC-008), but an integrator can miss one line in section 20.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Ask the SoC owner which downstream is planned. Directed test D2 of the review shows the failure.
- Verdict: `fix`
- Fix: User decision of 2026-12-24: keep the IDs and state the condition of use. Done in sections 1.2 and 6.3, ERR-004, ASM-002 and DEC-027. A single M-side ARID was offered and not chosen. Still recommended: bind the read-order assertion (SVA-008) in the SoC simulation of each instance.
- Why: The condition now stands where the integrator reads it, with two ways to meet it and the effect of a violation. The IP still does not detect a violation.
- VI: ID được giữ nguyên nên phía M được phép đảo thứ tự dữ liệu đọc, trong khi IP không xử lý được và không báo lỗi. Đây là giả định đã được xác nhận (ASM-002), nhưng rủi ro tích hợp cao. Người dùng quyết định ngày 2026-12-24: giữ nguyên ID và ghi điều kiện sử dụng vào spec (DEC-027).

### PB-03 Two different answers for a W beat that arrives before its AW

- Location: REQ-FUNC-018 (line 146), section 6.3 (line 354), ERR-006 (line 618), ASM-003 (line 881), TEST-021 (line 719)
- Trigger: AXI3 top: transaction A is active and a W beat of B is offered before the AW of B is accepted.
- Behaviour: REQ-FUNC-018 says that the beat waits without loss, and TEST-021 tests a late AW. ERR-006 and section 6.3 say that the W channel blocks, that the behaviour is not specified, and that reset is the recovery. An RTL writer can choose either.
- Expected: One rule. The present RTL waits and continues when the AW comes (directed test D3).
- Impact: An integrator may add a reset or avoid traffic that works, or a later RTL change may remove the recovery without breaking the text.
- Severity: `Low`
- Confidence: `FACT`
- Confirm: Compare REQ-FUNC-018 with ERR-006 and decide with the author; directed test D3 shows what the RTL does today.
- Verdict: `fix`
- Fix: Split ERR-006: a late AW waits and recovers; only more streams than contexts, or a WID that never gets an AW, block until reset.
- Why: Each case then has one result, and TEST-021 tests a specified behaviour.
- VI: Spec có hai câu trả lời cho beat W đến trước AW của nó. RTL hiện chờ và chạy tiếp đúng khi AW đến; nên ghi rõ như vậy.

## 4. Findings

**Findings register.** The engineer replaces `Pending` with one of `Update specification`, `Fix RTL`, `Waive`, `Need more info` and fills Engineer, Date (YYYY-MM-DD) and Resolution.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| F-01 | Medium | The outstanding depth example does not cover the stated latency | line 86 (FEAT-006), line 156 (REQ-PARAM-003), line 401 | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: depth rule in FEAT-006 and REQ-PARAM-003, depth condition in REQ-PERF-001 |
| F-02 | Medium | No clock, technology, area or power target | line 624, lines 628 to 630, line 918 (TBD-001) | fix | Need more info | Nguyen Quan | 2026-12-25 | Open: technology and clock target needed from the SoC owner (TBD-001) |
| F-03 | Medium | The test plan cannot reach its own coverage | line 721 (TEST-019), line 741 (COV-002), lines 416 to 422, line 713 (TEST-014) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: ratios 8 to 64, ID width 16, AXI3 ratios, AXI3 latency and the longest burst are in the test plan and in the regression; first-item order done (TEST-023, SVA-010) |
| F-04 | Low | Parameter ranges disagree | line 155 (REQ-PARAM-002), line 400, line 916 (DEC-025), lines 397 to 398 | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: ID 1 to 32, S 8 to 512, M 16 to 1024 in REQ-PARAM-001, REQ-PARAM-002, REQ-PARAM-004 and section 8 |
| F-05 | Low | WLAST and RLAST have two definitions | line 136 (REQ-FUNC-008), line 140 (REQ-FUNC-012), line 917 (DEC-026) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: REQ-FUNC-008 and REQ-FUNC-012 say that LAST is generated and the input is not used (DEC-026) |
| F-06 | Low | The AXI3 write latency is wrong in the performance table | line 633 (PERF-002), line 164 (REQ-PERF-002) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: PERF-002 corrected in commit ae1ca02 |
| F-07 | Low | Reset text does not match the handshake rules | line 382, line 137 (REQ-FUNC-010), line 592 (MEM-007) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: READY text of the reset section and the reset of MEM-007 corrected |
| F-08 | Low | Smaller contradictions in the text | line 121 and line 886 (issue F), line 653 and line 669 (tie), line 129 (REQ-FUNC-001), line 312, line 671 | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: source, tie-off, read bytes, M-side WREADY and file list text corrected |
| F-09 | Low | A WRAP of exactly one M word is not packed when unaligned | line 133 (REQ-FUNC-005), line 906 (DEC-015) | none | Waive | Nguyen Quan | 2026-12-25 | Function is correct, only slower; confirmed decision DEC-015 |
| PB-01 | High | Order of completion contradicts the AXI3 rule for first data items | REQ-FUNC-018 (line 146), section 10.4 (line 578), TEST-021 (line 719), DEP-004 (line 891) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: DEC-028, commit ae1ca02 |
| PB-02 | High | The M side permits read reordering that the IP cannot handle | REQ-FUNC-014 (line 142), ASM-002 (line 880), ERR-004 (line 616) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: condition of use DEC-027, commit 3777100; not detected by the hardware |
| PB-03 | Low | Two different answers for a W beat that arrives before its AW | REQ-FUNC-018 (line 146), section 6.3 (line 354), ERR-006 (line 618), ASM-003 (line 881), TEST-021 (line 719) | fix | Update specification | Nguyen Quan | 2026-12-25 | Done: ERR-006 is the late AW that recovers, ERR-007 the case that blocks until reset; tested in TEST-021 |

### F-01 The outstanding depth example does not cover the stated latency

- Severity: `Medium`
- Evidence: line 86 (FEAT-006), line 156 (REQ-PARAM-003), line 401
- Assessment: FACT. Four entries of about 10 ns cover 40 ns, not the 100 ns of the example. The text also reads as if the depth limits all writes in flight, but an entry is free after its last W beat. REQ-PERF-001 has no depth condition; at depth 2, 32 single-beat reads took 62 cycles in simulation.
- Verdict: `fix`
- Fix: State the rule: depth at least latency divided by the data time of one transaction, which gives 10 entries for the example (or bursts of 25 ns with depth 4). Say that writes waiting for B are not counted. Add the same condition to REQ-PERF-001 (line 163).
- Why: The integrator can then size the parameter from the memory latency.
- VI: Ví dụ độ sâu 4 chỉ che được khoảng 40 ns, không phải 100 ns.

### F-02 No clock, technology, area or power target

- Severity: `Medium`
- Evidence: line 624, lines 628 to 630, line 918 (TBD-001)
- Assessment: FACT. The owner keeps this open on purpose (DEC-022). Without it the choice of one register stage per channel and one cycle for the AXI3 search and merge has no basis.
- Verdict: `fix`
- Fix: Set a clock and a library for the default and the largest configuration before RTL sign-off, and give a budget for the four path classes of section 17.1.2.
- Why: Timing and area can then be checked against a number.
- VI: Chưa có tần số, công nghệ, diện tích, công suất (TBD-001).

### F-03 The test plan cannot reach its own coverage

- Severity: `Medium`
- Evidence: line 721 (TEST-019), line 741 (COV-002), lines 416 to 422, line 713 (TEST-014)
- Assessment: FACT. Section 8 has ratios 2, 4 and 128 only, no configuration with ID width 16, and TEST-014 leaves out the AXI3 latency. No test covers a 256-beat burst by name or the first-item order.
- Verdict: `fix`
- Fix: Add configurations for ratios 8, 16, 32 and 64 and for ID width 16, run TEST-014 on the AXI3 top, and add tests for a 256-beat burst and the first-item order.
- Why: Every coverage point then has a configuration that can hit it.
- VI: Kế hoạch test không thể đạt coverage của chính nó: thiếu tỉ lệ 8 đến 64 và ID 16 bit.

### F-04 Parameter ranges disagree

- Severity: `Low`
- Evidence: line 155 (REQ-PARAM-002), line 400, line 916 (DEC-025), lines 397 to 398
- Assessment: FACT. The ID width has no upper limit in one place and 32 in two others. The width rows allow values that can never be legal.
- Verdict: `fix`
- Fix: Write 1 to 32 in REQ-PARAM-002, S 8 to 512 and M 16 to 1024 in section 8.
- Why: Requirement, table and RTL comments then give one range.
- VI: Khoảng giá trị tham số mâu thuẫn (ID width, S, M).

### F-05 WLAST and RLAST have two definitions

- Severity: `Low`
- Evidence: line 136 (REQ-FUNC-008), line 140 (REQ-FUNC-012), line 917 (DEC-026)
- Assessment: FACT. The requirements copy the input, the decision generates the flag and ignores the input. Both agree only for legal traffic.
- Verdict: `fix`
- Fix: Change both requirements to: LAST is generated from the beat counter and the length; the input is not used.
- Why: The requirement then describes the RTL and a checker cannot fail on the difference.
- VI: WLAST và RLAST: yêu cầu ghi "bằng input", còn DEC-026 ghi là tự sinh.

### F-06 The AXI3 write latency is wrong in the performance table

- Severity: `Low`
- Evidence: line 633 (PERF-002), line 164 (REQ-PERF-002)
- Assessment: FACT. The table says 1 cycle for W and is marked Hard; the requirement says 2 cycles for the AXI3 top.
- Verdict: `fix`
- Fix: Write: W 1 cycle (AXI4) or 2 cycles (AXI3).
- Why: Both places then give the same hard limit.
- VI: Bảng PERF-002 thiếu độ trễ W 2 chu kỳ của AXI3.

### F-07 Reset text does not match the handshake rules

- Severity: `Low`
- Evidence: line 382, line 137 (REQ-FUNC-010), line 592 (MEM-007)
- Assessment: FACT. Not every READY is 1 from the second cycle: WREADY and the M-side RREADY wait for an accepted address. MEM-007 asks for a reset of the context accumulation, which the RTL replaces by starting from zero.
- Verdict: `fix`
- Fix: Limit the sentence to AWREADY, ARREADY and the M-side BREADY. Say that only the valid flags of the contexts are reset.
- Why: A reset test written from the text then passes on correct RTL.
- VI: Mục 7.3 ghi mọi READY bằng 1 từ chu kỳ thứ hai, không đúng với WREADY và RREADY.

### F-08 Smaller contradictions in the text

- Severity: `Low`
- Evidence: line 121 and line 886 (issue F), line 653 and line 669 (tie), line 129 (REQ-FUNC-001), line 312, line 671
- Assessment: FACT. The interleave rules are credited to issue F, which was not read. The tops are said to tie nothing, but the tie module is listed. The same bytes read on both sides is not true for packed partial words. The M-side WREADY input has the S-side description. The promised file list per profile is not delivered.
- Verdict: `fix`
- Fix: Cite IHI 0022B 8.4 and 8.5; describe the tie-offs; limit the read sentence to the bytes returned on the S side; correct the port text; name the real file list.
- Why: The text then agrees with its sources and with the delivery.
- VI: Một số mâu thuẫn nhỏ: nguồn issue F, tie-off, câu về byte được đọc, mô tả WREADY phía M, filelist.

### F-09 A WRAP of exactly one M word is not packed when unaligned

- Severity: `Low`
- Evidence: line 133 (REQ-FUNC-005), line 906 (DEC-015)
- Assessment: INFERENCE. A cache fill that starts at the critical word and is as long as one M word takes one M beat per S beat, although one aligned M beat holds all the data. This is a confirmed decision and correct, only slower. Packing it would need the slot order that the small WRAP already has.
- Verdict: `none`
- VI: WRAP dài đúng một từ M mà không căn chỉnh thì không được gộp: đúng chức năng, chỉ chậm hơn (cơ hội cải tiến).

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Decide the M-side write order rule (PB-01) | Specification owner | yes |
| Confirm the condition of use added for PB-02 (DEC-027) | Specification owner | yes |
| State the rule for a late AW (PB-03) | Specification owner | no |
| Set the clock and technology (F-02) | SoC owner | yes |
| Extend configurations and tests (F-03) | Verification | yes |
| Correct ranges, tables and texts (F-01, F-04 to F-08) | Specification owner | no |

**Audit of the review.** The gate script selected F-02 and F-06. Their lines were opened again and both findings are correct (true positives).

## 6. Limits

- IHI 0022H.c was not available; protocol statements of the specification that cite it were checked against general AXI rules and IHI 0022B only.
- The Python models, the waveform sources and the block diagram source were not checked line by line.
- Line numbers refer to the specification file at commit 5d450de.
- Registers, interrupts, CDC, power intent, security and a market comparison were left out as agreed. The application table was not checked against outside sources.
