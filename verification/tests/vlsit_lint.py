"""Lint of both tops with Verilator -Wall: every warning is an error.

  python vlsit_lint.py

The file list is rtl/filelist.f as delivered. The exceptions and their reasons are in vlsit_lint.vlt. The default
parameters and the limits of the parameters are checked. Logs go to ../sim/logs/lint_*.log.
"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vlsit_run_sim import FILELIST, LOGS, env, verilator  # noqa: E402

SETS = {
    'default': {},
    'ratio2': {'S_DATA_W': 512, 'M_DATA_W': 1024},
    'ratio128': {'S_DATA_W': 8, 'M_DATA_W': 1024},
    'depth2_id1': {'WR_OUTSTANDING_DEPTH': 2, 'RD_OUTSTANDING_DEPTH': 2, 'ID_W': 1, 'ADDR_W': 12},
    'depth16_id32': {'WR_OUTSTANDING_DEPTH': 16, 'RD_OUTSTANDING_DEPTH': 16, 'ID_W': 32, 'ADDR_W': 64},
}


def lint(job):
    prof, name = job
    top = 'm_vlsit_%s_upsizer' % prof
    cmd = [verilator(), '--lint-only', '-Wall', '--top-module', top, os.path.join(HERE, 'vlsit_lint.vlt'), '-f', 'filelist.f']
    cmd += ['-GPARA_AXI_%s=%d' % kv for kv in SETS[name].items()]
    r = subprocess.run(cmd, capture_output=True, text=True, env=env(), cwd=os.path.dirname(FILELIST))
    out = r.stdout + r.stderr
    with open(os.path.join(LOGS, 'lint_%s_%s.log' % (prof, name)), 'w') as f:
        f.write(out)
    return prof, name, r.returncode == 0 and '%Warning' not in out, out


def main():
    os.makedirs(LOGS, exist_ok=True)
    good = True
    with ThreadPoolExecutor(3) as ex:
        for prof, name, ok, out in ex.map(lint, [(p, n) for p in ('axi4', 'axi3') for n in SETS]):
            print('lint %s %-13s %s' % (prof, name, 'PASS' if ok else 'FAIL'))
            if not ok:
                print(out[-3000:])
            good &= ok
    sys.exit(0 if good else 1)


if __name__ == '__main__':
    main()
