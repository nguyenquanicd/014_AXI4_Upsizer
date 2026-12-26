# Verification of the AXI4 / AXI3 upsizer

Testbench written from `../../spec/AXI4_Upsizer_Design_Specification.md` (REQ-FUNC, REQ-IF, REQ-PARAM, REQ-ERR, TEST-001..023,
SVA-001..010, COV-001..006) and from AMBA AXI (IHI 0022). The RTL was read only for port names, widths and parameters.
Simulator: Verilator 5 (`--binary --timing`), the OSS CAD Suite of the machine.

| File | Content |
|---|---|
| `env/tb_ups.sv` | Testbench: AXI manager on the S side, AXI subordinate with a byte memory on the M side, reference functions of the specification, golden memory, scoreboard, directed and random tests |
| `tests/ups_axi_chk.sv` | 33 protocol assertions, instantiated on the S interface and on the M interface (hit and failure counters) |
| `tests/vlsit_run_sim.py` | `regress` (all configurations and seeds) and `one <config>`; logs in `sim/logs/`, builds in `sim/build/` |
| `tests/vlsit_mutants.py` | 26 bugs injected on a copy of the RTL; result in `sim/logs/mutation_result.md`; the exit status is non-zero when a bug is not caught |
| `tests/vlsit_lint.py`, `tests/vlsit_lint.vlt` | Verilator `-Wall` lint of both tops with `rtl/filelist.f` on five parameter sets; the exceptions and their reasons |
| `tests/vlsit_comb_path.py` | TEST-016: no combinational path from an input to an output, on the flattened Yosys netlist, with a self-test |
| `tests/vlsit_equiv.py` | Equivalence of the full tops with the RTL of an older git revision (`--ref`), 7 configurations and a self-test; for changes that keep the registers, so not across DEC-029 |
| `tests/vlsit_depth.py` | Logic depth of both tops in gate levels, for section 13.2 of the specification; an estimate, not a timing result |
| `docs/regression_report.md` | Result, tool version, latency, throughput and coverage of the last complete regression |

## Run

From `verification/tests/`:

```
python vlsit_lint.py
python vlsit_comb_path.py
python vlsit_equiv.py --ref HEAD
python vlsit_depth.py
python vlsit_run_sim.py regress --seeds 1,2,3 --jobs 3
python vlsit_run_sim.py one axi3_il4 --seed 5 --vcd waves.vcd
python vlsit_mutants.py
```

The same steps are `make lint`, `make comb`, `make verify` and `make mutants` in the IP folder. `regress` adds the coverage counts of
all runs and fails when a goal of COV-001 to COV-006 is not hit; its report is `sim/logs/regression_report.md` (`--report` selects
another file).

On Windows run from PowerShell (the runner puts `msys64\ucrt64\bin` in front of PATH for the C++ build; it looks for
`~/Tools/msys64` and `C:\msys64`, or set `VLSIT_MSYS`). `OSS_CAD_SUITE` selects the Verilator installation.
A run passes when the last lines are `assertion failures: 0, assertions never exercised: 0` and `PASS tb_ups`.

## Configurations (specification section 4)

`axi4_def` (CFG-AXI4-DEF), `axi3_def` (CFG-AXI3-DEF), `axi3_il4` (CFG-AXI3-IL4), `min_ratio` (S 512, M 1024), `max_ratio` (S 8, M 1024),
`depth2` (CFG-DEPTH-2), `id1_a12` and `id1_a64` (CFG-ID-1, address width 12 and 64),
`r8`, `r16`, `r32`, `r64` (CFG-RATIO-MID), `axi3_r128` and `axi3_r2` (CFG-AXI3-RATIO), `id16` and `axi3_id16` (CFG-ID-16).

## What is checked

- Final memory: every byte written on the S side (golden memory, direct S-side access) is in the memory of the M-side
  subordinate with the same value, and nothing else was written (REQ-FUNC-001, SVA-007).
- Manager-side AW and AR attributes against the reference functions of REQ-FUNC-002..006, 015, 017 (SVA-004).
- Read data, RID, RLAST and RRESP of every S beat, with the mapping S beat to M beat of REQ-FUNC-013.
- B response equal to the M-side response in the order received (REQ-FUNC-011).
- Order (REQ-FUNC-014), W after AW (REQ-FUNC-010 for the AXI4 top; REQ-FUNC-018 W stage for the AXI3 top),
  outstanding limit (REQ-PARAM-003), READY and VALID low in reset and READY low in the first cycle after the release (REQ-IF-004).
- AXI3: the first M-side W beat of every transaction comes in the order of the M-side AW (REQ-FUNC-014, SVA-010, IHI 0022B 8.5). The M-side AW
  attributes are compared per AWID, because AW of different IDs may leave in another order than they arrived.
- 33 AXI assertions per interface (handshake stability, VALID hold, no X, encodings, 4KB, WRAP, WLAST and RLAST position, B after
  AW and the last W beat, reset). The run fails when an assertion fails or never fires.

- Latency and throughput against REQ-PERF-001 and REQ-PERF-002 (TEST-014). The subordinate takes W data without waiting for the AW in
  this test. Throughput is compared only when the outstanding depth holds at least 4 S beats (W) or 5 S beats (R); below that, for
  example single-beat reads with the default depth 4, it is only printed (depth condition of REQ-PERF-001).

Directed tests: TEST-002, 003, 004, 005 (and 005b), 006, 007, 009, 010, 011, 012 (start slots, longest bursts), 014, 021 and 023 (AXI3). Random: TEST-001, 012, 013, 019, 020
(four batches with different delay and error settings, with `+SEED`).

## Not done

- WF-001..WF-013 waveform evidence (`waveforms_sim`, R-033) is not produced; the directed tests reproduce the scenarios but not the
  exact cycle pattern of the figures. On 2026-12-26 the inputs of the 13 figures were applied once to the RTL and every output value they
  show was the same in every cycle; the script of that check is not part of this folder.
- No formal proof of the assertions and no synthesis, timing or area run (no technology or clock target yet, TBD-001). TEST-016 is a structural analysis.
- ID widths above 16 are not simulated (ID width 32 is linted only).
