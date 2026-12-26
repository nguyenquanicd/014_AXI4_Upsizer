"""Run the simulation of the AXI4 / AXI3 upsizer with Verilator (Windows and Linux).

  python vlsit_run_sim.py regress [--seeds 1,2,3] [--only name,name] [--jobs N] [--report file.md]
                                          configurations of section 4 of the specification, and the coverage goals
  python vlsit_run_sim.py one <config> [--seed N] [--test directed|random|all] [--vcd file]

The testbench is ../env/tb_ups.sv, the RTL list is rtl/filelist.f. Logs and builds go to ../sim/logs and ../sim/build.
Environment: OSS_CAD_SUITE (Verilator) and, on Windows, VLSIT_MSYS (g++ and make). The exit status is non-zero when a run fails.
"""
import argparse, datetime, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
VERIF = os.path.dirname(HERE)
IP = os.path.dirname(VERIF)
ROOT = os.path.dirname(IP)
SIM = os.path.join(VERIF, 'sim')
LOGS = os.path.join(SIM, 'logs')
BUILD = os.path.join(SIM, 'build')
SUITE = os.environ.get('OSS_CAD_SUITE', r'C:\Tools\oss-cad-suite')
MSYS_DIRS = [os.path.join(os.path.expanduser('~'), 'Tools', 'msys64'), r'C:\msys64']
MSYS = os.environ.get('VLSIT_MSYS') or next((d for d in MSYS_DIRS if os.path.isdir(d)), MSYS_DIRS[0])

FILELIST = os.path.join(IP, 'rtl', 'filelist.f')

# configuration name -> (profile folder, parameter overrides of the testbench)
CONFIGS = {
    'axi4_def':   ('axi4', {'PROFILE': 4}),
    'axi3_def':   ('axi3', {'PROFILE': 3, 'IL_DEPTH': 2}),
    'axi3_il4':   ('axi3', {'PROFILE': 3, 'WR_DEPTH': 8, 'IL_DEPTH': 4}),
    'min_ratio':  ('axi4', {'PROFILE': 4, 'S_W': 512, 'M_W': 1024}),
    'max_ratio':  ('axi4', {'PROFILE': 4, 'S_W': 8, 'M_W': 1024, 'NTX': 60}),
    'depth2':     ('axi4', {'PROFILE': 4, 'WR_DEPTH': 2, 'RD_DEPTH': 2}),
    'id1_a12':    ('axi4', {'PROFILE': 4, 'S_W': 64, 'M_W': 256, 'ID_W': 1, 'ADDR_W': 12}),
    'id1_a64':    ('axi4', {'PROFILE': 4, 'S_W': 64, 'M_W': 256, 'ID_W': 1, 'ADDR_W': 64}),
    'r8':         ('axi4', {'PROFILE': 4, 'S_W': 16, 'M_W': 128}),
    'r16':        ('axi4', {'PROFILE': 4, 'S_W': 8, 'M_W': 128}),
    'r32':        ('axi4', {'PROFILE': 4, 'S_W': 32, 'M_W': 1024}),
    'r64':        ('axi4', {'PROFILE': 4, 'S_W': 16, 'M_W': 1024}),
    'id16':       ('axi4', {'PROFILE': 4, 'ID_W': 16}),
    'axi3_id16':  ('axi3', {'PROFILE': 3, 'IL_DEPTH': 2, 'ID_W': 16}),
    'axi3_r128':  ('axi3', {'PROFILE': 3, 'S_W': 8, 'M_W': 1024, 'IL_DEPTH': 3, 'NTX': 60}),
    'axi3_r2':    ('axi3', {'PROFILE': 3, 'S_W': 512, 'M_W': 1024, 'IL_DEPTH': 1}),
}


def env():
    e = dict(os.environ)
    e['VERILATOR_ROOT'] = os.path.join(SUITE, 'share', 'verilator')
    if os.name == 'nt':
        e['PATH'] = os.pathsep.join([os.path.join(MSYS, 'ucrt64', 'bin'), os.path.join(MSYS, 'usr', 'bin'), e.get('PATH', '')])
        os.makedirs(SIM, exist_ok=True)
        e['TMP'] = e['TEMP'] = SIM                     # temporary files of g++ stay in the simulation folder
    return e


def verilator():
    for c in (os.path.join(SUITE, 'bin', 'verilator_bin.exe'), os.path.join(SUITE, 'bin', 'verilator_bin'), 'verilator'):
        if os.path.exists(c) or shutil.which(c):
            return c
    sys.exit('verilator not found')


def rtl_files(profile=None):
    """The files of rtl/filelist.f (shared cells included); with a profile, without the top of the other profile."""
    base = os.path.dirname(FILELIST)
    other = {'axi3': 'axi4/', 'axi4': 'axi3/', None: '#'}[profile]
    out = []
    with open(FILELIST, encoding='utf-8') as f:
        for l in f:
            l = l.strip()
            if l and not l.startswith(('#', '//', '+', other)):
                out.append(os.path.normpath(os.path.join(base, l)))
    missing = [p for p in out if not os.path.exists(p)]
    if missing:
        sys.exit('RTL file not found: ' + ', '.join(missing))
    return out


def build(name, trace=False):
    """Build one configuration. Waveform support makes the build slower, so it is only added for a run with --vcd."""
    params = CONFIGS[name][1]
    mdir = os.path.join(BUILD, name + ('_vcd' if trace else '')).replace(os.sep, '/')
    os.makedirs(mdir, exist_ok=True)
    exe = os.path.join(mdir, 'Vtb_ups.exe' if os.name == 'nt' else 'Vtb_ups')
    cmd = [verilator(), '--binary', '--timing', '--top-module', 'tb_ups', '--Mdir', mdir,
           '-Wno-fatal', '-Wno-WIDTHEXPAND', '-Wno-WIDTHTRUNC', '-Wno-WIDTHCONCAT', '-Wno-UNOPTFLAT', '-Wno-CASEINCOMPLETE',
           '-Wno-INITIALDLY', '-Wno-BLKSEQ', '-Wno-MULTIDRIVEN', '-Wno-LATCH', '-Wno-UNSIGNED', '-Wno-CMPCONST',
           '-DVLSIT_SYNTHESIS', '-O1']
    if trace:
        cmd.append('--trace')
    if os.name == 'nt':
        cmd += ['-CFLAGS', '-D_GLIBCXX_USE_CXX11_ABI=0']
    cmd += ['-G%s=%s' % (k, v) for k, v in params.items()]
    cmd += rtl_files() + [                             # both tops: the testbench names the instances of either one
           os.path.join(HERE, 'ups_axi_chk.sv'), os.path.join(VERIF, 'env', 'tb_ups.sv')]
    os.makedirs(LOGS, exist_ok=True)
    r = subprocess.run(cmd, capture_output=True, text=True, env=env(), cwd=SIM)
    open(os.path.join(LOGS, 'build_%s.log' % name), 'w').write(r.stdout + r.stderr)
    if r.returncode or not os.path.exists(exe):
        print('BUILD FAILED', name)
        print((r.stdout + r.stderr)[-4000:])
        sys.exit(2)
    return exe


def run(name, exe, seed, test='all', vcd=None):
    args = [exe, '+SEED=%d' % seed, '+TEST=%s' % test]
    if vcd:
        args.append('+VCD=%s' % vcd)
    r = subprocess.run(args, capture_output=True, text=True, env=env(), cwd=SIM, timeout=3600)
    out = r.stdout + r.stderr
    path = os.path.join(LOGS, 'regress_%s_seed%d.log' % (name, seed))
    open(path, 'w').write(out)
    ok = (r.returncode == 0 and 'PASS tb_ups' in out and 'assertion failures: 0, assertions never exercised: 0' in out)
    return ok, out


def tool_versions():
    v = subprocess.run([verilator(), '--version'], capture_output=True, text=True, env=env()).stdout.strip()
    g = subprocess.run(['git', '-C', IP, 'describe', '--always', '--dirty'], capture_output=True, text=True).stdout.strip()
    return v or 'Verilator version unknown', g or 'no git revision'


def coverage(outs):
    """Add the coverage counts of all runs of each profile. Return the table rows and the goals not met."""
    tot, miss = {}, []
    for name, seed, out in outs:
        prof = CONFIGS[name][0]
        for key, val, of in re.findall(r'^COV (\S+) (\d+)(?: of (\d+))?', out, re.M):
            val = int(val)
            if of:                                   # every configuration has to reach this goal by itself
                if val < int(of):
                    miss.append('%s seed %d %s: %d of %s' % (name, seed, key, val, of))
                val = 1 if val == int(of) else 0
            tot.setdefault(key, {}).setdefault(prof, 0)
            tot[key][prof] += val
    for r in (2, 4, 8, 16, 32, 64, 128):
        tot.setdefault('COV-002.ratio%d' % r, {})
    rows = []
    for key in sorted(tot, key=lambda k: (k.split('.')[0], int(k[13:]) if '.ratio' in k else 0, k)):
        c = tot[key]
        # the pending store of the AXI3 top always has room, so its AW input slice never stalls
        need = ['axi3'] if key.startswith('COV-006') else ['axi4'] if key == 'COV-004.skid_aw_in' else ['axi4', 'axi3']
        ok = any(c.values()) if '.ratio' in key else all(c.get(p, 0) for p in need)
        rows.append((key, c.get('axi4', '-'), c.get('axi3', '-'), 'hit' if ok else 'MISSED'))
        if not ok:
            miss.append(key)
    return rows, miss


def write_report(path, res, rows, miss, seeds):
    ver, rev = tool_versions()
    with open(path, 'w', encoding='utf-8') as f:
        f.write('# Regression report\n\n- Date: %s\n- Tool: %s\n- Revision: %s\n- Seeds: %s\n\n'
                % (datetime.date.today(), ver, rev, seeds))
        f.write('| Configuration | Seed | Result | Tests | Assertion failures |\n|---|---|---|---|---|\n')
        for n, s, ok, out in res:
            t = re.search(r'tests run (\d+), failed (\d+)', out)
            a = re.search(r'assertion failures: (\d+)', out)
            f.write('| %s | %d | %s | %s | %s |\n' % (n, s, 'PASS' if ok else 'FAIL', '%s run, %s failed' % t.groups() if t else '-',
                                                    a.group(1) if a else '-'))
        f.write('\n## Latency and throughput (TEST-014, first seed)\n\n| Configuration | Measurement |\n|---|---|\n')
        for n, s, ok, out in res:
            if s == res[0][1]:
                for l in re.findall(r'^PERF (.*)$', out, re.M):
                    f.write('| %s | %s |\n' % (n, l.strip()))
        f.write('\n## Coverage (sum of all runs)\n\n| Goal | AXI4 | AXI3 | Result |\n|---|---|---|---|\n')
        for r in rows:
            f.write('| %s | %s | %s | %s |\n' % r)
        f.write('\n%s\n' % ('All coverage goals are hit.' if not miss else 'Not hit: ' + ', '.join(miss)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['regress', 'one'])
    ap.add_argument('config', nargs='?')
    ap.add_argument('--seeds', default='1,2,3')
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--only', default='')
    ap.add_argument('--test', default='all')
    ap.add_argument('--vcd', default=None)
    ap.add_argument('--jobs', type=int, default=max(1, min(3, (os.cpu_count() or 1) // 4)), help='configurations at the same time')
    ap.add_argument('--report', default=os.path.join(LOGS, 'regression_report.md'))
    a = ap.parse_args()
    if a.cmd == 'one':
        exe = build(a.config, bool(a.vcd))
        ok, out = run(a.config, exe, a.seed, a.test, a.vcd)
        print(out[-3000:])
        sys.exit(0 if ok else 1)
    names = a.only.split(',') if a.only else list(CONFIGS)
    seeds = [int(x) for x in a.seeds.split(',')]

    def config(n):
        try:
            exe = build(n)
        except SystemExit:
            return [(n, s, False, 'BUILD FAILED') for s in seeds]
        res = []
        for s in seeds:
            ok, out = run(n, exe, s, a.test)
            print('%-10s seed %-3d %s' % (n, s, 'PASS' if ok else 'FAIL (see sim/logs/regress_%s_seed%d.log)' % (n, s)), flush=True)
            res.append((n, s, ok, out))
        return res

    with ThreadPoolExecutor(a.jobs) as ex:
        res = [r for rs in ex.map(config, names) for r in rs]
    rows, miss = coverage([(n, s, out) for n, s, ok, out in res])
    write_report(a.report, res, rows, miss, a.seeds)
    bad = sum(1 for r in res if not r[2])
    full = not a.only and a.test == 'all'            # the coverage goals are for the complete regression
    print('%d of %d runs passed, coverage goals not hit: %s' % (len(res) - bad, len(res), ', '.join(miss) if miss else 'none'))
    print('report: %s' % a.report)
    sys.exit(1 if bad or (full and miss) else 0)


if __name__ == '__main__':
    main()
