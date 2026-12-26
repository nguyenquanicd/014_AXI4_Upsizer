"""Cycle model of the AXI upsizer defined by the specification (not RTL).

Used to draw the waveforms of the specification and to check the algorithm of section 10.2 at byte level.
Parameters of the drawings: S = 32 bit, M = 128 bit (ratio 4), AXI4 profile. Other widths: environment
variables UPS_S and UPS_M (bits).
"""
import math
import os

S_W = int(os.environ.get('UPS_S', 32))
M_W = int(os.environ.get('UPS_M', 128))
SB, MB = S_W // 8, M_W // 8
LS, LM = int(math.log2(SB)), int(math.log2(MB))          # log2 of SB, MB
RATIO = M_W // S_W
SLOT_N = RATIO
INCR, FIXED, WRAP = 1, 0, 2


# ---------------------------------------------------------------------------------------------------------
# attribute conversion (specification section 10.2, OP-001)
# ---------------------------------------------------------------------------------------------------------
def convert(addr, length, size, burst, lock, cache):
    """Return dict of the M-side attributes and the pack flag. length = AxLEN (beats - 1)."""
    c = (length + 1) << size                     # wrap container in bytes (burst WRAP)
    pack = False
    if (cache >> 1) & 1 and lock == 0 and size == LS and burst in (INCR, WRAP):
        if burst == INCR:
            pack = True
        else:
            pack = (c < MB) or (addr % MB == 0)
    out = dict(addr=addr, len=length, size=size, burst=burst, pack=pack)
    if not pack:
        return out
    if burst == INCR:
        e = (addr >> LS << LS) + ((length + 1) << LS)
        n_m = -(-e // MB) - (addr // MB)
        out.update(size=LM, len=n_m - 1, burst=INCR)
    else:
        if c >= MB:
            n = c // MB
            out.update(size=LM, len=n - 1, burst=WRAP if n > 1 else INCR)
        else:
            out.update(addr=(addr // c) * c, size=LM, len=0, burst=INCR)
    return out


def beat_addr(a, size, length, burst, idx):
    nb = 1 << size
    if burst == FIXED or idx == 0:
        return a
    if burst == INCR:
        return (a // nb) * nb + idx * nb
    c = nb * (length + 1)
    base = (a // c) * c
    return base + ((a - base + idx * nb) % c)


def word_last(txn, idx):
    if not txn['pack']:
        return True
    o = txn['orig']
    if idx == o['length']:
        return True
    cur = beat_addr(o['addr'], o['size'], o['length'], o['burst'], idx)
    nxt = beat_addr(o['addr'], o['size'], o['length'], o['burst'], idx + 1)
    return cur // MB != nxt // MB


# ---------------------------------------------------------------------------------------------------------
# optimized forms of the same functions (specification section 10.2, "implementation form"): only shifts, masks,
# small adders and compares on the low address bits; no division, modulo or multiplication
# ---------------------------------------------------------------------------------------------------------
LR = LM - LS                       # log2 of the ratio
LA = max(LM, LS + 4)               # number of low address bits that the logic needs (LPARA_ADDR_LOW_W)


def convert_fast(addr, length, size, burst, lock, cache):
    r = RATIO
    bl = length + 1
    s0 = (addr >> LS) & (r - 1)                       # first slot
    small = bl < r                                    # container below M (used for WRAP only)
    pack = bool((cache >> 1) & 1) and lock == 0 and size == LS and (
        burst == INCR or (burst == WRAP and (small or (addr & (MB - 1)) == 0)))
    out = dict(addr=addr, len=length, size=size, burst=burst, pack=pack)
    if not pack:
        return out
    if burst == INCR:
        nm = (s0 + bl + r - 1) >> LR                  # number of M beats
        out.update(size=LM, len=nm - 1, burst=INCR)
    elif small:
        mask = (bl << LS) - 1                         # container bytes - 1 (bl is a power of 2)
        out.update(addr=addr & ~mask, size=LM, len=0, burst=INCR)
    else:
        n = bl >> LR
        out.update(size=LM, len=n - 1, burst=WRAP if n > 1 else INCR)
    return out


def slot_fast(addr, length, burst, idx):
    """slot of beat idx of a packable burst: counter and a wrap mask"""
    r = RATIO
    bl = length + 1
    s0 = (addr >> LS) & (r - 1)
    wm = (bl - 1) if (burst == WRAP and bl < r) else (r - 1)
    return (s0 & ~wm & (r - 1)) | ((s0 + idx) & wm)


def word_last_fast(addr, length, burst, idx):
    r = RATIO
    bl = length + 1
    whole = not (burst == WRAP and bl < r)
    return idx == length or (whole and slot_fast(addr, length, burst, idx) == r - 1)


def next_low_fast(cur, size, length, burst):
    """next beat address, low LA bits only, for a beat that is not packed (incremental)"""
    nb = 1 << size
    if burst == FIXED:
        return cur
    nxt = (cur & ~(nb - 1)) + nb
    if burst == WRAP:
        mask = ((length + 1) << size) - 1
        nxt = (cur & ~mask) | (nxt & mask)
    return nxt & ((1 << LA) - 1)


# ---------------------------------------------------------------------------------------------------------
class Slice:
    """Register slice with a registered ready (output register plus skid register), full throughput."""
    def __init__(self):
        self.v = False
        self.d = None
        self.sv = False
        self.sd = None
        self.rdy = False       # registered ready, 0 in reset, 1 from the second cycle after the release

    def reset(self):
        self.__init__()

    def ready_in(self):
        return self.rdy

    def step(self, iv, idata, out_ready):
        consumed = self.v and out_ready
        accept = iv and self.rdy
        v, d, sv, sd = self.v, self.d, self.sv, self.sd
        if sv:
            if consumed:
                v, d, sv, sd = True, sd, False, None
        else:
            if accept:
                if (not v) or consumed:
                    v, d = True, idata
                else:
                    sv, sd = True, idata
            elif consumed:
                v, d = False, None
        self.v, self.d, self.sv, self.sd = v, d, sv, sd
        self.rdy = not sv
        return accept, consumed


class Upsizer:
    """il = 0: AXI4 write path (in-order W). il >= 1: AXI3 write path with WID contexts, depth il."""

    def __init__(self, depth_w=4, depth_r=4, il=0):
        self.depth_w, self.depth_r, self.il = depth_w, depth_r, il
        self.zero = ('--', '0')
        self.reset()

    def reset(self):
        self.wq, self.rq = [], []    # write queue (AXI3: pending store) and read queue
        self.w_out = self.r_out = 0  # accepted AW and AR that are not complete (outstanding limit)
        self.w_eng = None      # AXI4 only: transaction in work in the packer
        self.w_idx = 0
        self.acc = {}          # slot -> (label, strobe)
        self.r_eng = None      # transaction in work in the unpacker
        self.r_idx = 0
        self.word = None       # dict(slots=[labels], resp)
        self.ctxs = []         # AXI3 only: active write contexts (one per interleaved WID)
        self.mrg = None        # AXI3 only: the S beat in the merge step
        self.aw_reg = None     # AXI3 only: AW that goes with the beat of the lookup step before
        self.awq = []          # AXI3 only: AW issued by the contexts, waiting for the AW slice
        self.aw_cnt = 0        # AXI3 only: accepted AW not yet given to the AW slice
        self.aw_in, self.ar_in, self.w_in = Slice(), Slice(), Slice()     # S-side input registers (w_in: AXI3 only)
        self.aw_sl, self.w_sl, self.b_sl = Slice(), Slice(), Slice()
        self.ar_sl, self.r_sl = Slice(), Slice()

    # combinational view of the current cycle --------------------------------------------------------
    def view(self, i):
        v = {}
        v['awready'] = self.aw_in.ready_in() and self.w_out < self.depth_w and (not self.il or self.aw_cnt < self.depth_w)
        v['arready'] = self.ar_in.ready_in() and self.r_out < self.depth_r
        if self.il:
            # lookup step: the beat in the input register finds its context, or starts one
            ctx, bind = None, None
            v['w_mrg_ready'] = self.mrg is None or not self.mrg['word_last'] or self.w_sl.ready_in()
            if self.w_in.v:
                wid = self.w_in.d['wid']
                ctx = next((c for c in self.ctxs if c['id'] == wid), None)
                if ctx is None and len(self.ctxs) < self.il:
                    bind = next((e for e in self.wq if e['orig']['id'] == wid), None)
            v['w_go'] = v['w_mrg_ready'] and (ctx is not None or bind is not None)
            v['w_ctx'], v['w_bind'] = ctx, bind
            v['w_gate'] = len(self.wq) > 0 or len(self.ctxs) > 0
            v['wready'] = self.w_in.ready_in() and v['w_gate']
        else:
            v['w_last_word'] = self.w_eng is not None and word_last(self.w_eng, self.w_idx)
            v['wready'] = self.w_eng is not None and (not v['w_last_word'] or self.w_sl.ready_in())
        v['bready_m'] = self.b_sl.ready_in()
        sx = last_word = txn_last = False
        if self.word is not None and self.r_eng is not None:
            last_word = word_last(self.r_eng, self.r_idx)
            txn_last = (self.r_idx == self.r_eng['orig']['length'])
            sx = self.r_sl.ready_in()
        v['r_s_xfer'], v['r_last_word'], v['r_txn_last'] = sx, last_word, txn_last
        if self.word is None:
            v['rready_m'] = self.r_eng is not None
        else:
            v['rready_m'] = sx and last_word and (not txn_last or len(self.rq) > 0)
        return v

    # clocked behavior -------------------------------------------------------------------------------
    def _slot_pay(self, acc, last, wid=None):
        zero = self.zero
        return dict(data=[acc.get(k, zero)[0] for k in range(SLOT_N)],
                    strb=(''.join(acc.get(k, zero)[1] for k in reversed(range(SLOT_N))) if isinstance(zero[1], str) else None),
                    strb_list=[acc.get(k, zero)[1] for k in range(SLOT_N)], last=last, wid=wid)

    @staticmethod
    def _txn(attr):
        """Transaction of an accepted AW or AR: converted attributes, and the S-side ones in orig."""
        a = dict(attr)
        aid = a.pop('id', 0)
        t = convert(**a)
        t['orig'] = dict(a, id=aid)
        t['id'] = aid
        return t

    @staticmethod
    def _slot(txn, idx):
        o = txn['orig']
        return (beat_addr(o['addr'], o['size'], o['length'], o['burst'], idx) % MB) // SB

    def step(self, v, inp, sink):
        """inp: dict of S-side valid/payload and M-side responses; sink: ready of the outside neighbours."""
        aw_hs = inp['awvalid'] and v['awready']
        ar_hs = inp['arvalid'] and v['arready']
        w_hs = inp['wvalid'] and v['wready']
        mb_hs = inp['m_bvalid'] and v['bready_m']
        mr_hs = inp['m_rvalid'] and v['rready_m']
        # --- W: decisions on the state before the edge
        push, wpay, w_done = False, None, False
        if self.il:
            issued = self.aw_reg
            self.aw_reg = None
            if self.mrg is not None and v['w_mrg_ready']:
                m, c = self.mrg, self.mrg['ctx']
                c['acc'][m['slot']] = (m['w']['label'], m['w']['strb'])
                if m['word_last']:
                    push, wpay = True, self._slot_pay(c['acc'], m['last'], c['id'])
                    c['acc'] = {}
                self.mrg = None
            if v['w_go']:
                w, c = self.w_in.d, v['w_ctx']
                if c is None:
                    self.wq.remove(v['w_bind'])
                    c = dict(id=w['wid'], t=v['w_bind'], idx=0, acc={}, aw_sent=False)
                    self.ctxs.append(c)
                w_done = c['idx'] == c['t']['orig']['length']
                self.mrg = dict(ctx=c, w=w, slot=self._slot(c['t'], c['idx']), word_last=word_last(c['t'], c['idx']), last=w_done)
                if self.mrg['word_last'] and not c['aw_sent']:
                    self.aw_reg = dict(c['t'])
                    c['aw_sent'] = True
                c['idx'] += 1
                if w_done:
                    self.ctxs.remove(c)
            self.w_in.step(inp['wvalid'] and v['w_gate'], dict(inp['w']) if inp['w'] else None, v['w_go'])
        else:
            if w_hs:
                self.acc[self._slot(self.w_eng, self.w_idx)] = (inp['w']['label'], inp['w']['strb'])
                w_done = self.w_idx == self.w_eng['orig']['length']
                if v['w_last_word']:
                    push, wpay = True, self._slot_pay(self.acc, w_done)
                    self.acc = {}
                self.w_idx += 1
            if self.w_eng is None or w_done:       # load of the next transaction
                self.w_eng = self.wq.pop(0) if self.wq else None
                self.w_idx = 0
        self.w_sl.step(push, wpay, sink['m_wready'])
        # --- AW: input register, then the queue (AXI3: pending store) and the AW slice
        in_v, in_d = self.aw_in.v, self.aw_in.d
        in_ready = True if self.il else self.aw_sl.ready_in()
        self.aw_in.step(aw_hs, self._txn(inp['aw']) if aw_hs else None, in_ready)
        if self.il:
            if issued is not None:
                self.awq.append(issued)
            given = bool(self.awq) and self.aw_sl.ready_in()
            self.aw_sl.step(bool(self.awq), self.awq[0] if self.awq else None, sink['m_awready'])
            if given:
                self.awq.pop(0)
            self.aw_cnt += int(aw_hs) - int(given)
        else:
            self.aw_sl.step(in_v, dict(in_d) if in_v else None, sink['m_awready'])
        if in_v and in_ready:
            self.wq.append(in_d)
        self.w_out += int(aw_hs) - int(w_done)
        # --- B
        self.b_sl.step(inp['m_bvalid'], inp['m_b'], sink['s_bready'])
        # --- R: decisions on the state before the edge
        spush, spay = False, None
        r_done = v['r_s_xfer'] and v['r_txn_last']
        if v['r_s_xfer']:
            spush = True
            spay = dict(data=self.word['slots'][self._slot(self.r_eng, self.r_idx)], resp=self.word['resp'], last=v['r_txn_last'])
            if v['r_last_word']:
                self.word = None
            self.r_idx += 1
        if self.r_eng is None or r_done:           # load of the next transaction
            self.r_eng = self.rq.pop(0) if self.rq else None
            self.r_idx = 0
        self.r_sl.step(spush, spay, sink['s_rready'])
        if mr_hs:
            self.word = dict(slots=list(inp['m_r']['slots']), resp=inp['m_r']['resp'])
        # --- AR: input register, then the queue and the AR slice
        in_v, in_d, in_ready = self.ar_in.v, self.ar_in.d, self.ar_sl.ready_in()
        self.ar_in.step(ar_hs, self._txn(inp['ar']) if ar_hs else None, in_ready)
        self.ar_sl.step(in_v, dict(in_d) if in_v else None, sink['m_arready'])
        if in_v and in_ready:
            self.rq.append(in_d)
        self.r_out += int(ar_hs) - int(r_done)
        return dict(aw_hs=aw_hs, ar_hs=ar_hs, w_hs=w_hs, mb_hs=mb_hs, mr_hs=mr_hs)
