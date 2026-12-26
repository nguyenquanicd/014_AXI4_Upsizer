# 014_AXI4_Upsizer - RTL lint, rule check, structural check and regression.
# Run with GNU make (MSYS2 or Git Bash on Windows) and Python 3.8 or later. The scripts find Verilator and Yosys in
# OSS_CAD_SUITE (default C:/Tools/oss-cad-suite, then PATH) and, on Windows, g++ in VLSIT_MSYS (default C:/msys64).
# Override on the command line, for example: make verify PY=python3 SEEDS=1 JOBS=2
PY     ?= python
SEEDS  ?= 1,2,3
# Old revision for "make equiv" (default: the last commit; not across a pipeline change such as DEC-029)
REF    ?= HEAD
JOBS   ?= 3
# Folder of vlsit_rtl_check.py (skill vlsit-rtl-generator), used by "make rule" only.
SKILL  ?= $(HOME)/.claude/skills/vlsit-rtl-generator/scripts
TESTS  := verification/tests

.PHONY: help lint rule comb verify mutants equiv depth all

help:
	@echo "make lint     - Verilator -Wall lint of both tops with rtl/filelist.f (no warning allowed)"
	@echo "make rule     - VLSIT RTL rule check (SKILL = folder of vlsit_rtl_check.py)"
	@echo "make comb     - no combinational input-to-output path (TEST-016, Yosys)"
	@echo "make verify   - regression of all configurations and the coverage goals"
	@echo "make mutants  - injected bugs, each one has to be caught"
	@echo "make equiv    - the RTL is equivalent to the RTL of git revision REF"
	@echo "make depth    - logic depth in gate levels (specification section 13.2)"
	@echo "make all      - lint, rule, comb, verify and mutants"

lint:
	$(PY) $(TESTS)/vlsit_lint.py

rule:
	@test -f "$(SKILL)/vlsit_rtl_check.py" || { echo "vlsit_rtl_check.py not found: use make rule SKILL=<its folder>"; exit 1; }
	$(PY) "$(SKILL)/vlsit_rtl_check.py" check rtl

comb:
	$(PY) $(TESTS)/vlsit_comb_path.py

verify:
	$(PY) $(TESTS)/vlsit_run_sim.py regress --seeds $(SEEDS) --jobs $(JOBS)

mutants:
	$(PY) $(TESTS)/vlsit_mutants.py --jobs $(JOBS)

equiv:
	$(PY) $(TESTS)/vlsit_equiv.py --ref $(REF) --jobs $(JOBS)

depth:
	$(PY) $(TESTS)/vlsit_depth.py --jobs $(JOBS)

all: lint rule comb verify mutants
