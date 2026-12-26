"""Logic depth of both tops in levels of 2-input gates and 2:1 multiplexers (section 13.2 of the specification).

Yosys (slang) and ABC map the flattened top without a library; inverters are not counted. The script prints the longest
register-to-register paths by end register and the depth at the ports. It is an estimate for the architecture, not a
timing result: no cell delay, no fanout and no wire is in it.
Usage: python vlsit_depth.py [--only NAME,...] [--jobs N]
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vlsit_run_sim import SIM, SUITE, rtl_files  # noqa: E402

CONFIGS = [('axi4_def', 'axi4', {}), ('axi3_def', 'axi3', {}),
           ('axi3_d8_il4', 'axi3', {'WR_OUTSTANDING_DEPTH': 8, 'WR_INTERLEAVE_DEPTH': 4}),
           ('axi4_r128', 'axi4', {'S_DATA_W': 8, 'M_DATA_W': 1024}), ('axi3_r128', 'axi3', {'S_DATA_W': 8, 'M_DATA_W': 1024})]


def analyse(mod):
    name, drv, src, ends = {}, {}, {}, []
    for n, d in mod['netnames'].items():
        for b in d['bits']:
            if b not in name or ('reg_' in n and 'reg_' not in name[b]):
                name[b] = n
    for n, d in mod['ports'].items():
        for b in d['bits']:
            if d['direction'] == 'input':
                src[b] = 'IN ' + n
            else:
                ends.append((b, 'OUT ' + n))
    for c in mod['cells'].values():
        k = c['connections']
        if 'Y' in k:
            drv[k['Y'][0]] = (0 if c['type'] in ('$_NOT_', '$_BUF_') else 1, [b for p, v in k.items() if p != 'Y' for b in v])
        elif 'Q' in k:
            for b in k['Q']:
                src[b] = name.get(b, '?')
            ends += [(b, name.get(k['Q'][0], '?')) for p in ('D', 'E', 'EN') for b in k.get(p, [])]
    sys.setrecursionlimit(100000)

    def longest(use):
        memo = {}

        def lev(b):
            if b not in memo:
                if b in drv:
                    w, ins = drv[b]
                    memo[b] = max(((lev(x)[0] + w, lev(x)[1]) for x in ins), default=(-9999, ''))
                else:
                    memo[b] = (0, src[b]) if b in src and use(src[b]) else (-9999, '')
            return memo[b]
        best = {}
        for b, e in ends:
            e = re.sub(r'\[\d+\]', '', e)
            best[e] = max(best.get(e, (-9999, '')), lev(b))
        return best
    reg = longest(lambda s: not s.startswith('IN '))
    out = {e[4:]: v[0] for e, v in reg.items() if e.startswith('OUT ') and v[0] > 0}
    regs = sorted(((v[0], re.sub(r'\[\d+\]', '', v[1]), e) for e, v in reg.items() if not e.startswith('OUT ')), reverse=True)
    ins = {p: max(v[0] for v in longest(lambda s, p=p: s == 'IN ' + p).values())
           for p, d in mod['ports'].items() if d['direction'] == 'input' and not re.search('clk|rst', p)}
    return regs, out, {p: v for p, v in ins.items() if v > 0}


def go(cfg, tmp):
    name, prof, params = cfg
    top = 'm_vlsit_%s_upsizer' % prof
    with open(os.path.join(tmp, name + '.ys'), 'w', encoding='utf-8') as f:
        f.write('read_slang --top %s %s %s\nhierarchy -top %s\nproc\nflatten\nopt\nmemory_map\nopt -full\nalumacc\nshare\nopt\ntechmap\n'
                'opt -fast\nabc -g AND,NAND,OR,NOR,XOR,XNOR,MUX -D 1\nopt_clean\nwrite_json %s.json\n'
                % (top, ' '.join('-G PARA_AXI_%s=%d' % kv for kv in params.items()),
                   ' '.join(p.replace(os.sep, '/') for p in rtl_files(prof)), top, name))
    e = dict(os.environ, TMP=SIM, TEMP=SIM)
    e['PATH'] = os.pathsep.join([os.path.join(SUITE, 'bin'), os.path.join(SUITE, 'lib'), e.get('PATH', '')])
    r = subprocess.run([shutil.which('yosys', path=e['PATH']) or 'yosys', '-m', 'slang', '-q', '-s', name + '.ys'],
                       capture_output=True, text=True, env=e, cwd=tmp, timeout=3600)
    if r.returncode:
        raise RuntimeError('yosys failed: ' + (r.stdout + r.stderr)[-1500:])
    with open(os.path.join(tmp, name + '.json'), encoding='utf-8') as f:
        return (name,) + analyse(json.load(f)['modules'][top])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--only', default='')
    ap.add_argument('--jobs', type=int, default=max(1, min(3, (os.cpu_count() or 1) // 4)))
    a = ap.parse_args()
    os.makedirs(SIM, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='depth_', dir=SIM)
    top = lambda d: ', '.join('%s %d' % x for x in sorted(d.items(), key=lambda x: -x[1])[:8])
    try:
        with ThreadPoolExecutor(a.jobs) as ex:
            for name, regs, out, ins in ex.map(lambda c: go(c, tmp), [c for c in CONFIGS if not a.only or c[0] in a.only.split(',')]):
                print('%s: register to register %d levels' % (name, regs[0][0]))
                for l, s, e in regs[:8]:
                    print('  %2d  %s -> %s' % (l, s, e))
                print('  register to output: %s\n  input to register: %s' % (top(out), top(ins)), flush=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == '__main__':
    main()
