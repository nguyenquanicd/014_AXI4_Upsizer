"""TEST-016 (REQ-IF-003): no combinational path from an input port to an output port, on the netlist of Yosys.

  python vlsit_comb_path.py

Both tops are elaborated and flattened (default parameters, and the AXI3 top with interleave depth 1 and 4). Every
output bit is traced backwards through all cells that are not flip-flops; reaching an input port bit is a violation. The
clock and the asynchronous reset only reach the clock and reset pins of the flip-flops, where the trace stops. A
self-test adds a combinational path to a copy of the register slice and has to find it. Yosys with the slang front end is
used (OSS_CAD_SUITE).
"""
import json, os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vlsit_run_sim import SIM, SUITE, rtl_files  # noqa: E402

# profile, parameters, self-test
JOBS = [('axi4', {}, False), ('axi3', {}, False), ('axi3', {'WR_INTERLEAVE_DEPTH': 1}, False),
        ('axi3', {'WR_OUTSTANDING_DEPTH': 8, 'WR_INTERLEAVE_DEPTH': 4}, False), ('axi4', {}, True)]
FF = ('$dff', '$dffe', '$adff', '$adffe', '$sdff', '$sdffe', '$sdffce', '$aldff', '$aldffe', '$dffsr', '$dffsre')


def netlist(idx, tmp):
    prof, params, bug = JOBS[idx]
    files = rtl_files(prof)
    if bug:                                            # self-test: READY of the slice depends on the READY behind it
        src = next(f for f in files if f.endswith('m_vlsit_ups_slice.sv'))
        text = open(src, encoding='utf-8').read()
        old = 'assign o_ready = reg_ready;'
        if text.count(old) != 1:
            raise RuntimeError('self-test: pattern not found in ' + src)
        bad = os.path.join(tmp, 'm_vlsit_ups_slice.sv')
        with open(bad, 'w', encoding='utf-8') as f:
            f.write(text.replace(old, 'assign o_ready = reg_ready | i_ready;'))
        files = [bad if f == src else f for f in files]
    out = os.path.join(tmp, 'n%d.json' % idx).replace(os.sep, '/')
    top = 'm_vlsit_%s_upsizer' % prof
    gen = ' '.join('-G PARA_AXI_%s=%d' % kv for kv in params.items())
    ys = os.path.join(tmp, 'n%d.ys' % idx)
    with open(ys, 'w') as f:
        f.write('read_slang --top %s %s %s\n' % (top, gen, ' '.join(p.replace(os.sep, '/') for p in files)))
        f.write('hierarchy -top %s\nproc\nflatten\nopt_clean\nwrite_json %s\n' % (top, out))
    e = dict(os.environ)
    e['PATH'] = os.pathsep.join([os.path.join(SUITE, 'bin'), os.path.join(SUITE, 'lib'), e.get('PATH', '')])
    exe = shutil.which('yosys', path=e['PATH']) or 'yosys'
    r = subprocess.run([exe, '-m', 'slang', '-s', ys], capture_output=True, text=True, env=e)
    if r.returncode:
        raise RuntimeError('yosys failed: ' + (r.stdout + r.stderr)[-2000:])
    with open(out, encoding='utf-8') as f:
        return json.load(f)['modules'][top]


def trace(mod):
    """Return the number of output bits, of flip-flop cells, and the (output, input) pairs with a combinational path."""
    drv, nff = {}, 0
    for name, c in mod['cells'].items():
        if c['type'] == '$scopeinfo':
            continue
        if c['type'] in FF:
            nff += 1
            for b in c['connections']['Q']:
                drv[b] = ()
            continue
        dirs = c.get('port_directions')
        if not dirs:
            raise RuntimeError('cell without port directions: %s %s' % (name, c['type']))
        ins = tuple(b for p, bs in c['connections'].items() if dirs[p] != 'output' for b in bs if not isinstance(b, str))
        for p, bs in c['connections'].items():
            if dirs[p] == 'output':
                for b in bs:
                    drv[b] = ins
    src = {b: p for p, d in mod['ports'].items() if d['direction'] == 'input' for b in d['bits']}
    bad, nout = set(), 0
    for p, d in mod['ports'].items():
        if d['direction'] != 'output':
            continue
        nout += len(d['bits'])
        todo = [b for b in d['bits'] if not isinstance(b, str)]
        seen = set(todo)
        while todo:
            b = todo.pop()
            if b in src:
                bad.add((p, src[b]))
                continue
            if b not in drv:
                raise RuntimeError('net without a driver behind %s' % p)
            for n in drv[b]:
                if n not in seen:
                    seen.add(n)
                    todo.append(n)
    return nout, nff, sorted(bad)


def main():
    os.makedirs(SIM, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='comb_', dir=SIM)
    good = True
    try:
        with ThreadPoolExecutor(3) as ex:
            mods = list(ex.map(lambda i: netlist(i, tmp), range(len(JOBS))))
        for (prof, params, bug), mod in zip(JOBS, mods):
            nout, nff, bad = trace(mod)
            ok = nff > 0 and (bool(bad) if bug else not bad)
            good &= ok
            print('%s %s%s: %d output bits, %d flip-flop cells, %d combinational input-to-output pairs: %s' % (
                prof, params or 'default', ' SELF-TEST (path added)' if bug else '', nout, nff, len(bad), 'PASS' if ok else 'FAIL'))
            for p in ([] if bug else bad[:10]):
                print('   output %s depends on input %s' % p)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    sys.exit(0 if good else 1)


if __name__ == '__main__':
    main()
