"""Equivalence of the RTL in the working tree with the RTL of an older git revision, for the full tops (Yosys, slang, ABC).

Every flip-flop becomes a port of its register name, so ABC compares all outputs and all next-state functions for every
register value; no reset state is assumed. It fits changes that keep the registers and their names. The self-test puts a
bug into the new RTL and has to find a difference. A change of the pipeline (DEC-029 of the specification) moves registers,
so the RTL after it cannot be compared with the RTL before it.
Usage: python vlsit_equiv.py [--ref REV] [--only NAME,...] [--jobs N]     (OSS_CAD_SUITE selects the tools)
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
IP = os.path.dirname(os.path.dirname(HERE))
SIM = os.path.join(IP, 'verification', 'sim')
SUITE = os.environ.get('OSS_CAD_SUITE', 'C:/Tools/oss-cad-suite')
BUG = ('common/m_vlsit_ups_pending.sv', 'end else if (w_shift) begin', 'end else if (w_take) begin')
CONFIGS = [  # name, profile, parameters, self-test
    ('axi3_def', 'axi3', {}, False),
    ('axi3_selftest', 'axi3', {}, True),
    ('axi3_d8_il4', 'axi3', {'WR_OUTSTANDING_DEPTH': 8, 'WR_INTERLEAVE_DEPTH': 4, 'S_DATA_W': 8, 'M_DATA_W': 16}, False),
    ('axi3_r128_il3', 'axi3', {'S_DATA_W': 8, 'M_DATA_W': 1024, 'WR_INTERLEAVE_DEPTH': 3}, False),
    ('axi3_r2_il1', 'axi3', {'S_DATA_W': 512, 'M_DATA_W': 1024, 'WR_INTERLEAVE_DEPTH': 1}, False),
    ('axi3_id16', 'axi3', {'ID_W': 16}, False),
    ('axi4_def', 'axi4', {}, False),
    ('axi4_r128', 'axi4', {'S_DATA_W': 8, 'M_DATA_W': 1024}, False),
]


def tool(name):
    for c in (os.path.join(SUITE, 'bin', name + '.exe'), os.path.join(SUITE, 'bin', name)):
        if os.path.exists(c):
            return c
    return shutil.which(name) or sys.exit(name + ' not found')


def env():
    e = dict(os.environ)
    e['PATH'] = os.pathsep.join([os.path.join(SUITE, 'bin'), os.path.join(SUITE, 'lib'), e.get('PATH', '')])
    e['TMP'] = e['TEMP'] = SIM
    return e


def file_list():
    """Files of rtl/filelist.f: (shared cells with their full path, files of this IP relative to rtl/)."""
    with open(os.path.join(IP, 'rtl', 'filelist.f'), encoding='utf-8') as f:
        lines = [l.strip() for l in f if l.strip().endswith('.sv')]
    lib = [os.path.normpath(os.path.join(IP, 'rtl', l)).replace(os.sep, '/') for l in lines if l.startswith('..')]
    return lib, [l for l in lines if not l.startswith('..')]


def prove(cfg, work, lib, own):
    name, prof, params, bug = cfg
    t0 = time.time()
    top = 'm_vlsit_%s_upsizer' % prof
    other = 'axi4/' if prof == 'axi3' else 'axi3/'
    par = ' '.join('-G PARA_AXI_%s=%s' % kv for kv in params.items())
    ys = ''
    for side, base in (('gold', os.path.join(work, 'ref')), ('gate', os.path.join(work, 'bug') if bug else os.path.join(IP, 'rtl'))):
        files = lib + [os.path.join(base, f).replace(os.sep, '/') for f in own if not f.startswith(other)]
        ys += ('read_slang --top %s %s %s\nhierarchy -top %s\nproc\nflatten\nmemory_map\nopt_dff -nodffe -nosdff\ndffunmap\n'
               'opt_clean\nrename %s %s\ndesign -stash %s\n' % (top, par, ' '.join(files), top, top, side, side))
    ys += ('design -copy-from gold -as gold gold\ndesign -copy-from gate -as gate gate\n'
           'expose -evert-dff -shared gold gate\nopt_clean\n'
           'select -assert-none t:$dff* t:$adff* t:$aldff* t:$sdff* t:$dlatch* t:$mem*\n'   # every register is matched
           'miter -equiv -flatten gold gate miter\nhierarchy -top miter\nsetundef -undriven -zero\nsetundef -zero\n'
           'techmap\nopt -fast\nabc -g AND\nopt_clean\nwrite_aiger %s.aig\n' % name)
    with open(os.path.join(work, name + '.ys'), 'w', encoding='utf-8') as f:
        f.write(ys)
    try:
        r = subprocess.run([tool('yosys'), '-m', 'slang', '-s', name + '.ys'], capture_output=True, text=True, env=env(), cwd=work, timeout=900)
        if r.returncode:
            return name, False, 'YOSYS ERROR ' + (r.stdout + r.stderr)[-600:], time.time() - t0
        a = subprocess.run([tool('yosys-abc'), '-c', 'read %s.aig; strash; iprove' % name], capture_output=True, text=True, env=env(), cwd=work, timeout=900)
    except subprocess.TimeoutExpired:
        return name, False, 'TIMEOUT', time.time() - t0
    out = a.stdout + a.stderr
    res = 'equivalent' if 'UNSATISFIABLE' in out else 'DIFFERENT' if 'SATISFIABLE' in out else 'UNKNOWN'
    return name, res == ('DIFFERENT' if bug else 'equivalent'), res + (' (bug added on purpose)' if bug else ''), time.time() - t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ref', default='HEAD', help='git revision of the old RTL (default: the last commit)')
    ap.add_argument('--only', default='')
    ap.add_argument('--jobs', type=int, default=max(1, min(3, (os.cpu_count() or 1) // 4)))
    a = ap.parse_args()
    lib, own = file_list()
    os.makedirs(SIM, exist_ok=True)
    work = tempfile.mkdtemp(prefix='equiv_', dir=SIM)
    try:
        for f in own:
            old = subprocess.run(['git', '-C', IP, 'show', '%s:rtl/%s' % (a.ref, f)], capture_output=True)
            if old.returncode:
                sys.exit('%s has no rtl/%s' % (a.ref, f))
            with open(os.path.join(IP, 'rtl', f), 'rb') as g:
                new = g.read()
            for d, data in (('ref', old.stdout), ('bug', new)):
                p = os.path.join(work, d, f)
                os.makedirs(os.path.dirname(p), exist_ok=True)
                if d == 'bug' and f == BUG[0]:
                    if data.count(BUG[1].encode()) != 1:
                        sys.exit('self-test: pattern not found in ' + f)
                    data = data.replace(BUG[1].encode(), BUG[2].encode())
                with open(p, 'wb') as g:
                    g.write(data)
        sel = [c for c in CONFIGS if not a.only or c[0] in a.only.split(',')]
        with ThreadPoolExecutor(a.jobs) as ex:
            ok = True
            for name, good, text, sec in ex.map(lambda c: prove(c, work, lib, own), sel):
                ok &= good
                print('equiv %-14s %-4s %s, %.0f s' % (name, 'PASS' if good else 'FAIL', text, sec), flush=True)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    sys.exit(0 if ok and sel else 1)


if __name__ == '__main__':
    main()
