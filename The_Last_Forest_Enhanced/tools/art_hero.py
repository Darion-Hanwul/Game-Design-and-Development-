"""Sprite pahlawan v3.

- Senjata: KATANA melengkung (bawaan) dan STARSCOURGE GREATSWORD (hadiah Radahn, dipakai di New Game+).
- Animasi (gabungan Sekiro + Ghost of Tsushima + Elden Ring):
    attack  / attack2 / attack3 : kombo katana 3 tebasan mengalir (GoT) -> penutup berputar lebar
    heavy                       : angkat tinggi dua tangan, tahan, lalu hantam (Elden Ring)
    riposte                     : tusukan balasan setelah perfect parry (Sekiro deathblow)
    parry / parry2 / guard      : guard dua tangan -> deflect tajam (Sekiro), dua arah bergantian
- Selain gambar, modul ini mengekspor posisi ujung pedang tiap frame (untuk jejak tebasan di game)
  dan posisi kepala (untuk helm Starscourge Radahn Set).
Jalankan: python3 tools/make_hero_only.py
"""
import math, os, re
import numpy as np
from PIL import Image
from artlib import *
import artlib

CW, CH = 168, 136
FX, FY = 84, 120

C = dict(skin='#f3cba5', hair='#262a45', hairhi='#4a6fa0', band='#e9b94a', tunic='#2f8a63', trim='#f0c75a',
         cape='#1d4e68', capein='#2f86a0', scarf='#c6f1ff', pants='#3b4752', boot='#6b4a36', belt='#7d5836',
         steel='#b9c4d2', blade='#e4f8ff', guard='#f0c75a', glove='#8a5d3c')

DEFAULT = dict(dy=0, lean=0, ff=(6, 0), fb=(-6, 0), arm_f=60, arm_b=110, bend_f=1.0, sword=-20, sw=0.0,
               crouch=0, tilt=0, glow=0.0, sword_len=30, cape_flow=1.0, headdy=0, two_hand=0.0)

# panjang bilah relatif terhadap sword_len
BLADE_MUL = {'kat': 1.12, 'star': 1.22}


def P(x, y):
    return (FX + x, FY + y)


def V(a, deg, r):
    t = math.radians(deg)
    return np.array([a[0] + math.cos(t) * r, a[1] + math.sin(t) * r])


# ------------------------------------------------------------------ geometri (dipakai render + ekspor)
def geom(p):
    q = dict(DEFAULT); q.update(p)
    hip = np.array([0 + q['tilt'] * 0.3, -27 + q['dy'] + q['crouch']], float)
    neck = hip + np.array([q['lean'], -19 + q['crouch'] * 0.3], float)
    head = neck + np.array([2 + q['lean'] * 0.2, -8 + q['headdy']], float)
    sh = neck + np.array([0.5, 2.5])
    af = V(sh, q['arm_f'], 8.5)
    hf = V(af, q['arm_f'] + 25 * q['bend_f'], 8.2)
    return dict(q=q, hip=hip, neck=neck, head=head, sh=sh, af=af, hf=hf)


def tip_of(p, weapon):
    g = geom(p)
    q = g['q']
    L = q['sword_len'] * BLADE_MUL[weapon]
    return V(g['hf'], q['sword'], 3.5 + L)


# ------------------------------------------------------------------ senjata
def draw_weapon(s, hf, th, sword_len, weapon, edge, hb2=None):
    star = weapon == 'star'
    hp_ = np.array(hf, float)
    r = math.radians(th)
    d = np.array([math.cos(r), math.sin(r)])
    nrm = np.array([-math.sin(r), math.cos(r)])
    L = sword_len * BLADE_MUL[weapon]
    w0 = 2.9 if star else 1.75
    sori = 2.3 if star else 1.0
    N = 18
    cs, ws = [], []
    for i in range(N + 1):
        t = i / N
        c = hp_ + d * (3.5 + t * L) - nrm * edge * (sori * math.sin(math.pi * t * 0.92))
        w = w0 * (1.0 - 0.28 * t)
        if t > 0.9:
            w *= max(0.12, (1.0 - t) / 0.1)
        cs.append(c); ws.append(w)
    left = [P(*(c + nrm * w)) for c, w in zip(cs, ws)]
    right = [P(*(c - nrm * w)) for c, w in zip(cs, ws)]
    body = Mask(CW, CH).poly(left + right[::-1])
    spine_col = '#2f2838' if star else '#8ea3b9'
    edge_col = '#a98fd0' if star else '#eefaff'
    s.add(body, spine_col, band=1, hi=False)
    # separuh sisi tajam (lebih terang) -> kesan punggung bilah + shinogi
    sgn = edge
    ed_poly = [P(*(c + nrm * w * sgn)) for c, w in zip(cs, ws)] + [P(*c) for c in cs[::-1]]
    s.add(Mask(CW, CH).poly(ed_poly), edge_col, band=1, hi=False, outline=False)
    if star:
        # fuller emas + rune membara
        a_ = [P(*cs[i]) for i in range(2, 14)]
        s.add(Mask(CW, CH).chain(a_, 0.55, 0.45), '#ff7b3a', flat=True, outline=False)
        for i in (4, 7, 10):
            s.px([P(*(cs[i] + nrm * 1.2))], '#ffd27a')
        # garis emas di sisi tajam
        g_ = [P(*(cs[i] + nrm * ws[i] * sgn * 0.92)) for i in range(1, 16)]
        s.add(Mask(CW, CH).chain(g_, 0.4, 0.25), '#f0c75a', flat=True, outline=False)
    else:
        # hamon (garis temper) putih tipis di sisi tajam
        a_ = [P(*(cs[i] + nrm * ws[i] * sgn * 0.55)) for i in range(1, 15)]
        s.add(Mask(CW, CH).chain(a_, 0.32, 0.22), '#ffffff', flat=True, outline=False)
    # tsuba
    g = hp_ + d * 3.0
    if star:
        s.add(Mask(CW, CH).ell(P(*g), 1.2, 4.6, rot=r), '#d7aa55', band=1)
        for sgn2 in (1, -1):
            s.add(Mask(CW, CH).poly([P(*(g + nrm * 4.4 * sgn2)), P(*(g + nrm * 6.2 * sgn2 - d * 2.2)), P(*(g + nrm * 3.4 * sgn2 - d * 0.5))]), '#d7aa55', band=1)
        s.px([P(*g)], '#ff4a2a')
    else:
        s.add(Mask(CW, CH).ell(P(*g), 1.1, 3.7, rot=r), '#d6b25a', band=1)
        s.add(Mask(CW, CH).ell(P(*(hp_ + d * 2.0)), 0.9, 1.9, rot=r), '#c79a3a', band=1, outline=False)  # habaki
    # tsuka (gagang) berbelit
    hl = 9.0 if star else 7.5
    a = P(*(hp_ + d * 1.2)); b = P(*(hp_ - d * hl))
    s.add(Mask(CW, CH).cap(a, b, 1.55, 1.55), '#7a1f24' if star else '#232a48', band=1)
    for k in range(1, int(hl) , 2):
        pt = P(*(hp_ - d * k))
        s.px([pt], '#e7c25a' if star else '#6f7fb0', alpha=0.9)
    s.add(Mask(CW, CH).ell(P(*(hp_ - d * (hl + 0.6))), 1.8), '#ff5a2a' if star else '#d6b25a', band=1)
    # tangan depan
    s.add(Mask(CW, CH).ell(P(*hp_), 2.3), C['glove'], band=1)
    if hb2 is not None:
        s.add(Mask(CW, CH).ell(P(*hb2), 2.2), C['glove'], band=1)


# ------------------------------------------------------------------ frame pahlawan
def hero_frame(dy=0, lean=0, ff=(6, 0), fb=(-6, 0), arm_f=60, arm_b=110, bend_f=1.0, sword=-20, sw=0.0,
               crouch=0, tilt=0, glow=0.0, sword_len=30, cape_flow=1.0, headdy=0, two_hand=0.0,
               hurt=False, weapon='kat', edge=1):
    s = Sprite(CW, CH)
    p = dict(dy=dy, lean=lean, ff=ff, fb=fb, arm_f=arm_f, arm_b=arm_b, bend_f=bend_f, sword=sword, sw=sw, crouch=crouch,
             tilt=tilt, glow=glow, sword_len=sword_len, cape_flow=cape_flow, headdy=headdy, two_hand=two_hand)
    G = geom(p)
    hip, neck, head, sh, hf = G['hip'], G['neck'], G['head'], G['sh'], G['hf']

    # ---- cape (belakang)
    flow = cape_flow
    cp = [P(*(neck + (-3, 1))), P(*(neck + (3, 3))),
          P(*(hip + (-3 - 13 * flow - 4 * math.sin(sw), 10 + 3 * math.sin(sw + 1)))),
          P(*(hip + (-8 - 18 * flow, 18 + 4 * math.sin(sw)))), P(*(hip + (-1 - 6 * flow, 20)))]
    s.add(Mask(CW, CH).poly(cp), C['capein'])
    cp2 = [P(*(neck + (-3, 1))), P(*(neck + (1, 3))), P(*(hip + (-4 - 10 * flow, 9))), P(*(hip + (-9 - 14 * flow, 16 + 3 * math.sin(sw)))), P(*(hip + (-2, 8)))]
    s.add(Mask(CW, CH).poly(cp2), C['cape'])

    # ---- lengan belakang (dua tangan: menjangkau gagang)
    r_ = math.radians(sword)
    dvec = np.array([math.cos(r_), math.sin(r_)])
    grip2 = hf - dvec * 4.6
    hb2 = None
    if two_hand > 0.01:
        k1, h1 = ik2(sh, grip2, 8.0, 8.0, 1)
        k2, h2 = ik2(sh, grip2, 8.0, 8.0, -1)
        ab_t, hb_t = (k1, h1) if k1[1] >= k2[1] else (k2, h2)
        ab = (1 - two_hand) * V(sh, arm_b, 8) + two_hand * ab_t
        hb = (1 - two_hand) * V(V(sh, arm_b, 8), arm_b + 22, 8) + two_hand * hb_t
        if two_hand > 0.5:
            hb2 = hb
    else:
        ab = V(sh, arm_b, 8)
        hb = V(ab, arm_b + 22, 8)
    s.add(Mask(CW, CH).cap(P(*sh), P(*ab), 2.4, 2.1).cap(P(*ab), P(*hb), 2.1, 1.9), C['tunic'])
    s.add(Mask(CW, CH).cap(P(*ab), P(*hb), 2.1, 1.9).ell(P(*hb), 2.2), C['steel'], band=1)

    # ---- kaki belakang
    def leg(foot, back):
        hp = hip + np.array([-1.5 if back else 2.0, 1])
        ft = np.array(foot, float)
        knee, ft2 = ik2(hp, ft + np.array([0, -3]), 11.5, 11.5, 1)
        s.add(Mask(CW, CH).cap(P(*hp), P(*knee), 4.2, 3.6).cap(P(*knee), P(*ft2), 3.5, 2.9), C['pants'])
        toe = ft + np.array([5, 0])
        s.add(Mask(CW, CH).poly([P(*(ft2 + (-3.5, -1))), P(*(ft2 + (3, -1))), P(*(toe + (1, -1.5))), P(*(toe + (1, 1.5))), P(*(ft + (-4, 1.5)))]), C['boot'])
        s.add(Mask(CW, CH).cap(P(*(knee + (0, -0.5))), P(*(ft2 + (0, -7))), 3.7, 3.6), C['boot'], band=1)
    leg(fb, True)

    # ---- torso
    torso = [P(*(sh + (-5.2, 0))), P(*(sh + (5.2, 0.5))), P(*(hip + (5.2 + lean * 0.1, -1))), P(*(hip + (-5.2, -1)))]
    s.add(Mask(CW, CH).poly(torso), C['tunic'])
    skirt = [P(*(hip + (-5.6, -2))), P(*(hip + (5.6, -2))), P(*(hip + (7.5, 7 + math.sin(sw) * 0.8))), P(*(hip + (0, 9))), P(*(hip + (-7.5, 7)))]
    s.add(Mask(CW, CH).poly(skirt), C['tunic'])
    s.add(Mask(CW, CH).poly([P(*(sh + (-1, 0))), P(*(sh + (2.2, 0.2))), P(*(hip + (2.4, -2))), P(*(hip + (-1, -2)))]), C['trim'], band=1, hi=False)
    s.add(Mask(CW, CH).poly([P(*(hip + (-5.4, -3.5))), P(*(hip + (5.6, -3.5))), P(*(hip + (5.6, -0.5))), P(*(hip + (-5.4, -0.5)))]), C['belt'], band=1)
    s.px([P(*(hip + (0.5, -2)))], '#ffe27a'); s.px([P(*(hip + (1.5, -2)))], '#ffe27a')
    s.add(Mask(CW, CH).ell(P(*(sh + (0.5, 0.8))), 3.9, 3.0), C['steel'], band=1)

    # ---- kaki depan
    leg(ff, False)

    # ---- scarf
    tail = []
    n = 5
    for i in range(1, n + 1):
        tx = neck[0] - i * 3.2 * cape_flow - 1
        ty = neck[1] + 1 + math.sin(sw * 1.7 + i * 0.9) * (1.2 + i * 0.4) + i * 0.7
        tail.append((tx, ty))
    top = [P(*(neck + (3, -1)))] + [P(x, y - 2.2 + i * 0.25) for i, (x, y) in enumerate(tail)]
    bot = [P(x, y + 2.2 - i * 0.2) for i, (x, y) in reversed(list(enumerate(tail)))] + [P(*(neck + (-3, 2.5))), P(*(neck + (3, 3)))]
    s.add(Mask(CW, CH).poly(top + bot), C['scarf'], band=1)
    s.add(Mask(CW, CH).ell(P(*(neck + (0, 0.8))), 5.4, 2.6), C['scarf'], band=1)

    # ---- kepala
    hc = P(*head)
    hair_back = [(hc[0] - 3, hc[1] - 7), (hc[0] - 9, hc[1] - 6 + math.sin(sw) * 0.6), (hc[0] - 16, hc[1] - 3 + math.sin(sw + 1) * 1.2),
                 (hc[0] - 10, hc[1] + 1), (hc[0] - 5, hc[1] + 3)]
    s.add(Mask(CW, CH).poly(hair_back), C['hair'], band=1)
    s.add(Mask(CW, CH).ell(hc, 8.0, 8.2), C['skin'])
    s.add(Mask(CW, CH).poly([(hc[0] - 7.5, hc[1] - 8), (hc[0] + 6, hc[1] - 8.5), (hc[0] + 7.5, hc[1] - 3.4), (hc[0] + 1, hc[1] - 4.5), (hc[0] - 6, hc[1] - 1.5), (hc[0] - 8, hc[1] + 1)]), C['hair'], band=1)
    s.add(Mask(CW, CH).poly([(hc[0] - 4, hc[1] - 7), (hc[0] + 1, hc[1] - 13), (hc[0] + 3, hc[1] - 8), (hc[0] + 8, hc[1] - 10), (hc[0] + 6, hc[1] - 5)]), C['hair'], band=1)
    s.add(Mask(CW, CH).poly([(hc[0] - 7.4, hc[1] - 3.4), (hc[0] + 7.4, hc[1] - 4.4), (hc[0] + 7.4, hc[1] - 2.0), (hc[0] - 7.4, hc[1] - 1.2)]), C['band'], band=1, hi=False)
    eye = '#6af2ff' if not hurt else '#ff7a7a'
    if weapon == 'star' and not hurt:
        eye = '#ffb04a'
    s.px([(hc[0] + 2, hc[1] + 0.5), (hc[0] + 3, hc[1] + 0.5), (hc[0] + 4, hc[1] + 0.5), (hc[0] + 2, hc[1] + 1.5), (hc[0] + 3, hc[1] + 1.5), (hc[0] + 4, hc[1] + 1.5), (hc[0] + 3, hc[1] + 2.5), (hc[0] + 4, hc[1] + 2.5)], eye)
    s.px([(hc[0] + 4, hc[1] + 0.5), (hc[0] + 3, hc[1] + 0.5)], '#ffffff')
    s.px([(hc[0] + 4, hc[1] + 4)], '#d77f6a')
    if hurt:
        s.px([(hc[0] + 3, hc[1] + 3.5), (hc[0] + 4, hc[1] + 3.5), (hc[0] + 5, hc[1] + 3.5)], '#6b2020')

    # ---- lengan depan + senjata
    af = G['af']
    s.add(Mask(CW, CH).cap(P(*sh), P(*af), 2.8, 2.4).cap(P(*af), P(*hf), 2.4, 2.1), C['tunic'])
    s.add(Mask(CW, CH).cap(P(*af), P(*hf), 2.4, 2.3), C['steel'], band=1)
    draw_weapon(s, hf, sword, sword_len, weapon, EDGE_CTX['edge'], P(*hb2) if hb2 is not None else None)

    s.outline('#0b0d18', 1)
    return s.image()


EDGE_CTX = {'edge': 1}


# ------------------------------------------------------------------ keyframe -> parameter per frame
def _ease(name, t):
    if name == 'out':
        return 1 - (1 - t) ** 2
    if name == 'in':
        return t * t
    if name == 'lin':
        return t
    return t * t * (3 - 2 * t)


def _lerp(a, b, t):
    if isinstance(a, tuple):
        return tuple(_lerp(x, y, t) for x, y in zip(a, b))
    return a + (b - a) * t


def anim_from_keys(keys, n):
    """keys: [(idx, {param: nilai}, ease_menuju_key_ini)]. Mengembalikan list n dict parameter."""
    full = []
    for item in keys:
        i, k = item[0], item[1]
        e = item[2] if len(item) > 2 else 'ss'
        d = dict(DEFAULT); d.update(k)
        full.append((i, d, e))
    out = []
    for f in range(n):
        for (i0, k0, _), (i1, k1, e1) in zip(full, full[1:]):
            if i0 <= f <= i1:
                t = 0.0 if i1 == i0 else (f - i0) / float(i1 - i0)
                t = _ease(e1, t)
                out.append({k: _lerp(k0[k], k1[k], t) for k in k0})
                break
        else:
            out.append(dict(full[-1][1]))
    return out


def run_pose(phase, sw):
    S, L = 9.0, 7.0
    def foot(ph):
        return (-S * math.cos(ph) + 2, -L * max(0, math.sin(ph)))
    ff = foot(phase); fb = foot(phase + math.pi)
    bob = -abs(math.sin(phase)) * 2.0
    return dict(dy=bob, lean=3.0, ff=ff, fb=fb, arm_f=70 + 28 * math.sin(phase + math.pi), arm_b=105 + 25 * math.sin(phase),
                sword=-35 + 8 * math.sin(phase), sw=phase, bend_f=0.9, cape_flow=1.35, headdy=0)


# ---- parry: 12 frame. 0-4 = angkat ke guard dua tangan, 5-11 = deflect tajam -> pulih
GUARD_FRAME = 4
PARRY_N = 12
_P0 = dict(lean=0.5, ff=(5, 0), fb=(-5, 0), arm_f=72, arm_b=100, sword=-62, sw=0.0, cape_flow=0.85, crouch=0.0, bend_f=1.0, sword_len=30)
_PG1 = dict(lean=-2.0, ff=(6, 0), fb=(-8, 0), arm_f=-100, arm_b=135, sword=-120, sw=0.3, cape_flow=1.1, crouch=2.0, bend_f=0.5, sword_len=30, two_hand=0.4)
# guard Sekiro: bilah tegak di depan wajah, dua tangan
_PG = dict(lean=-0.5, ff=(8, 0), fb=(-9, 0), arm_f=-52, arm_b=125, sword=-92, sw=0.6, cape_flow=1.3, crouch=2.6, bend_f=0.35, sword_len=31, two_hand=1.0)
_REC = dict(lean=1.5, ff=(7, 0), fb=(-6, 0), arm_f=66, arm_b=108, sword=-45, sw=1.8, cape_flow=1.0, crouch=0.8, bend_f=0.8, sword_len=30)

PARRY_KEYS_A = [   # deflect menebas turun-maju (diagonal tajam)
    (0, _P0), (2, _PG1), (GUARD_FRAME, _PG),
    (6, dict(lean=4.0, ff=(12, 0), fb=(-10, 0), arm_f=-2, arm_b=120, sword=-22, sw=1.0, cape_flow=1.9, crouch=3.2, bend_f=0.3, sword_len=34, glow=1.0, two_hand=0.7), 'out'),
    (8, dict(lean=5.5, ff=(13, 0), fb=(-10, 0), arm_f=34, arm_b=120, sword=34, sw=1.3, cape_flow=1.8, crouch=3.5, bend_f=0.3, sword_len=34, glow=0.7, two_hand=0.3)),
    (PARRY_N - 1, _REC),
]
PARRY_KEYS_B = [   # deflect menyapu naik (bergantian, seperti Sekiro)
    (0, _P0), (2, _PG1), (GUARD_FRAME, _PG),
    (6, dict(lean=3.0, ff=(11, 0), fb=(-10, 0), arm_f=40, arm_b=125, sword=38, sw=1.0, cape_flow=1.7, crouch=4.0, bend_f=0.3, sword_len=34, glow=1.0, two_hand=0.6), 'out'),
    (8, dict(lean=5.0, ff=(13, 0), fb=(-10, 0), arm_f=-28, arm_b=120, sword=-62, sw=1.4, cape_flow=1.9, crouch=3.4, bend_f=0.3, sword_len=34, glow=0.8, two_hand=0.3)),
    (PARRY_N - 1, _REC),
]


def guard_params():
    base = anim_from_keys(PARRY_KEYS_A, PARRY_N)[GUARD_FRAME]
    out = []
    for i in range(4):
        b = math.sin(i / 4 * math.tau)
        p = dict(base)
        p['sword'] = base['sword'] + b * 2.5
        p['crouch'] = base['crouch'] + b * 0.35
        p['sw'] = base['sw'] + i * 0.4
        p['cape_flow'] = base['cape_flow'] + b * 0.1
        out.append(p)
    return out


# ---- serangan
# Kombo 1 (GoT): tebasan diagonal turun, mengalir
ATK1 = [
    (0, dict(lean=-1.5, ff=(7, 0), fb=(-8, 0), arm_f=-125, arm_b=130, sword=-152, sw=0.2, crouch=1.5, bend_f=0.5, cape_flow=1.2)),
    (2, dict(lean=0.0, ff=(9, 0), fb=(-9, 0), arm_f=-88, arm_b=125, sword=-114, sw=0.5, crouch=2.0, bend_f=0.5, cape_flow=1.4, two_hand=0.6)),
    (3, dict(lean=3.5, ff=(12, 0), fb=(-9, 0), arm_f=-28, arm_b=120, sword=-36, sw=0.9, crouch=2.5, bend_f=0.35, cape_flow=1.7, sword_len=33, glow=1.0, two_hand=0.9), 'out'),
    (4, dict(lean=5.0, ff=(13, 0), fb=(-9, 0), arm_f=24, arm_b=120, sword=26, sw=1.2, crouch=3.0, bend_f=0.3, cape_flow=1.8, sword_len=34, glow=0.8, two_hand=0.7), 'out'),
    (5, dict(lean=5.5, ff=(13, 0), fb=(-9, 0), arm_f=38, arm_b=118, sword=44, sw=1.4, crouch=3.0, bend_f=0.3, cape_flow=1.7, sword_len=34, glow=0.5)),
    (6, dict(lean=2.0, ff=(8, 0), fb=(-7, 0), arm_f=56, arm_b=110, sword=12, sw=1.8, crouch=1.0, bend_f=0.6, cape_flow=1.2)),
]
# Kombo 2: tebasan balik menyapu naik dari bawah
ATK2 = [
    (0, dict(lean=2.5, ff=(11, 0), fb=(-9, 0), arm_f=70, arm_b=118, sword=146, sw=0.3, crouch=3.0, bend_f=0.5, cape_flow=1.5)),
    (2, dict(lean=3.0, ff=(12, 0), fb=(-10, 0), arm_f=92, arm_b=120, sword=128, sw=0.6, crouch=4.0, bend_f=0.4, cape_flow=1.6, two_hand=0.7)),
    (3, dict(lean=5.0, ff=(14, 0), fb=(-10, 0), arm_f=26, arm_b=118, sword=14, sw=1.0, crouch=4.0, bend_f=0.3, cape_flow=1.8, sword_len=34, glow=1.0, two_hand=0.9), 'out'),
    (4, dict(lean=4.5, ff=(13, 0), fb=(-9, 0), arm_f=-42, arm_b=118, sword=-62, sw=1.3, crouch=3.2, bend_f=0.3, cape_flow=1.9, sword_len=34, glow=0.9, two_hand=0.8), 'out'),
    (5, dict(lean=3.5, ff=(11, 0), fb=(-9, 0), arm_f=-74, arm_b=116, sword=-98, sw=1.6, crouch=2.5, bend_f=0.35, cape_flow=1.5, sword_len=33, glow=0.5)),
    (6, dict(lean=1.5, ff=(8, 0), fb=(-7, 0), arm_f=40, arm_b=110, sword=-30, sw=1.9, crouch=1.0, bend_f=0.6, cape_flow=1.2)),
]
# Kombo 3: penutup berputar, sapuan lebar (Elden Ring) dengan lunge
ATK3 = [
    (0, dict(lean=-4.0, ff=(5, 0), fb=(-11, 0), arm_f=172, arm_b=150, sword=-176, sw=0.1, crouch=3.5, bend_f=0.3, cape_flow=1.0, two_hand=0.5)),
    (2, dict(lean=-5.0, ff=(6, 0), fb=(-12, 0), arm_f=-152, arm_b=150, sword=-158, sw=0.3, crouch=4.0, bend_f=0.3, cape_flow=0.9, sword_len=34, two_hand=0.8)),
    (3, dict(lean=0.5, ff=(12, 0), fb=(-11, 0), arm_f=-92, arm_b=140, sword=-84, sw=0.8, crouch=4.5, bend_f=0.3, cape_flow=1.7, sword_len=35, glow=1.0, two_hand=1.0)),
    (4, dict(lean=6.5, ff=(15, 0), fb=(-11, 0), arm_f=-10, arm_b=135, sword=-6, sw=1.2, crouch=5.0, bend_f=0.2, cape_flow=2.1, sword_len=36, glow=1.0, two_hand=1.0), 'out'),
    (5, dict(lean=8.0, ff=(16, 0), fb=(-11, 0), arm_f=30, arm_b=130, sword=40, sw=1.4, crouch=5.5, bend_f=0.2, cape_flow=2.2, sword_len=36, glow=0.9, two_hand=0.9)),
    (6, dict(lean=8.0, ff=(16, 0), fb=(-12, 0), arm_f=44, arm_b=125, sword=48, sw=1.6, crouch=5.5, bend_f=0.25, cape_flow=2.0, sword_len=36, glow=0.6, two_hand=0.7)),
    (7, dict(lean=5.0, ff=(13, 0), fb=(-10, 0), arm_f=56, arm_b=118, sword=44, sw=1.8, crouch=3.5, bend_f=0.4, cape_flow=1.5)),
    (8, dict(lean=2.0, ff=(8, 0), fb=(-7, 0), arm_f=62, arm_b=110, sword=18, sw=2.0, crouch=1.0, bend_f=0.6, cape_flow=1.2)),
]
# Serangan berat (Elden Ring): angkat dua tangan, tahan, hantam dalam
HEAVY = [
    (0, dict(lean=-1.0, ff=(7, 0), fb=(-8, 0), arm_f=68, arm_b=112, sword=-58, sw=0.1, crouch=1.0, bend_f=0.8, cape_flow=1.0)),
    (1, dict(lean=-2.5, ff=(7, 0), fb=(-9, 0), arm_f=-60, arm_b=128, sword=-104, sw=0.2, crouch=2.0, bend_f=0.5, cape_flow=1.0, glow=0.6, two_hand=0.6)),
    (2, dict(lean=-4.5, ff=(6, 0), fb=(-10, 0), arm_f=-122, arm_b=150, sword=-142, sw=0.3, crouch=3.5, bend_f=0.3, cape_flow=0.9, sword_len=35, glow=1.0, two_hand=1.0)),
    (3, dict(lean=-5.5, ff=(6, 0), fb=(-11, 0), arm_f=-128, arm_b=155, sword=-150, sw=0.45, crouch=4.2, bend_f=0.3, cape_flow=0.85, sword_len=36, glow=1.0, two_hand=1.0)),
    (4, dict(lean=1.0, ff=(12, 0), fb=(-10, 0), arm_f=-100, arm_b=140, sword=-112, sw=0.9, crouch=4.5, bend_f=0.3, cape_flow=1.8, sword_len=36, glow=1.0, two_hand=1.0), 'in'),
    (5, dict(lean=6.0, ff=(15, 0), fb=(-11, 0), arm_f=-38, arm_b=135, sword=-40, sw=1.2, crouch=6.0, bend_f=0.2, cape_flow=2.2, sword_len=37, glow=1.0, two_hand=1.0), 'out'),
    (6, dict(lean=8.5, ff=(16, 0), fb=(-12, 0), arm_f=14, arm_b=128, sword=38, sw=1.5, crouch=8.0, bend_f=0.2, cape_flow=2.3, sword_len=37, glow=1.0, two_hand=1.0), 'out'),
    (7, dict(lean=9.0, ff=(16, 0), fb=(-12, 0), arm_f=22, arm_b=125, sword=46, sw=1.6, crouch=8.5, bend_f=0.25, cape_flow=2.0, sword_len=36, glow=0.7, two_hand=1.0)),
    (8, dict(lean=5.0, ff=(13, 0), fb=(-10, 0), arm_f=54, arm_b=118, sword=40, sw=1.9, crouch=4.0, bend_f=0.4, cape_flow=1.4, two_hand=0.5)),
    (9, dict(lean=2.0, ff=(9, 0), fb=(-8, 0), arm_f=60, arm_b=112, sword=8, sw=2.1, crouch=1.5, bend_f=0.6, cape_flow=1.2)),
]
# Riposte (Sekiro deathblow): tarik, tusuk lurus, seret naik
RIPOSTE = [
    (0, dict(lean=-2.5, ff=(8, 0), fb=(-11, 0), arm_f=150, arm_b=135, sword=-8, sw=0.2, crouch=3.5, bend_f=1.0, cape_flow=1.2, sword_len=33, two_hand=0.9)),
    (1, dict(lean=-3.5, ff=(7, 0), fb=(-12, 0), arm_f=168, arm_b=140, sword=-4, sw=0.3, crouch=4.0, bend_f=1.0, cape_flow=1.0, sword_len=33, two_hand=0.9, glow=0.6)),
    (2, dict(lean=9.0, ff=(17, 0), fb=(-12, 0), arm_f=6, arm_b=130, sword=2, sw=0.9, crouch=5.0, bend_f=0.05, cape_flow=2.4, sword_len=37, glow=1.0, two_hand=1.0), 'out'),
    (3, dict(lean=10.0, ff=(18, 0), fb=(-12, 0), arm_f=8, arm_b=128, sword=-2, sw=1.0, crouch=5.4, bend_f=0.05, cape_flow=2.3, sword_len=37, glow=1.0, two_hand=1.0)),
    (4, dict(lean=7.5, ff=(16, 0), fb=(-11, 0), arm_f=-12, arm_b=125, sword=-38, sw=1.3, crouch=4.5, bend_f=0.15, cape_flow=2.0, sword_len=36, glow=0.9, two_hand=0.8), 'out'),
    (5, dict(lean=4.5, ff=(13, 0), fb=(-10, 0), arm_f=-48, arm_b=120, sword=-78, sw=1.6, crouch=3.5, bend_f=0.3, cape_flow=1.6, sword_len=35, glow=0.6, two_hand=0.5)),
    (6, dict(lean=3.0, ff=(10, 0), fb=(-8, 0), arm_f=-10, arm_b=114, sword=-40, sw=1.9, crouch=2.0, bend_f=0.5, cape_flow=1.3)),
    (7, dict(lean=1.5, ff=(7, 0), fb=(-6, 0), arm_f=62, arm_b=108, sword=-30, sw=2.1, crouch=1.0, bend_f=0.8, cape_flow=1.1)),
]


def build_params():
    out = {}
    # idle (6)
    fr = []
    for i in range(6):
        t = i / 6 * math.tau
        b = math.sin(t) * 0.9
        fr.append(dict(dy=b * 0.5, lean=0.5, ff=(5, 0), fb=(-5, 0), arm_f=72 + b * 3, arm_b=100, sword=-62 + b * 3, sw=t, headdy=-b * 0.3, cape_flow=0.85, crouch=-b * 0.3))
    out['idle'] = fr
    out['run'] = [run_pose(i / 8 * math.tau, i / 8 * math.tau) for i in range(8)]
    out['jump'] = [dict(dy=-2, lean=1.5, ff=(8, -9), fb=(-6, -4), arm_f=-60, arm_b=60, sword=-95, sw=1.0, cape_flow=1.1, bend_f=0.6)]
    out['fall'] = [dict(dy=0, lean=0.5, ff=(5, -6), fb=(-6, -9), arm_f=-40, arm_b=40, sword=-70, sw=2.0, cape_flow=1.8, bend_f=0.7)]
    out['attack'] = anim_from_keys(ATK1, 7)
    out['attack2'] = anim_from_keys(ATK2, 7)
    out['attack3'] = anim_from_keys(ATK3, 9)
    out['heavy'] = anim_from_keys(HEAVY, 10)
    out['riposte'] = anim_from_keys(RIPOSTE, 8)
    out['dash'] = [dict(dy=2, lean=9, ff=(10, -2), fb=(-12, -3), arm_f=-5, arm_b=-20, sword=-8, sw=0.5, crouch=5, tilt=6, bend_f=0.2, cape_flow=2.6, glow=0.8, sword_len=32)]
    out['parry'] = anim_from_keys(PARRY_KEYS_A, PARRY_N)
    out['parry2'] = anim_from_keys(PARRY_KEYS_B, PARRY_N)
    out['guard'] = guard_params()
    out['hurt'] = [dict(dy=-1, lean=-5, ff=(2, -2), fb=(-9, 0), arm_f=-100, arm_b=140, sword=-150, sw=0.2, cape_flow=1.4, bend_f=0.4)]
    return out


# arah sisi tajam per animasi (tebasan naik = sisi tajam di sisi sebaliknya)
EDGE = {'attack2': -1, 'riposte': -1, 'parry2': -1}


def build(weapon='kat'):
    P_ = build_params()
    out = {}
    for name, plist in P_.items():
        EDGE_CTX['edge'] = EDGE.get(name, 1)
        out[name] = [hero_frame(weapon=weapon, hurt=(name == 'hurt'), **p) for p in plist]
    EDGE_CTX['edge'] = 1
    return out


# ------------------------------------------------------------------ ekspor
def _v(a, b):
    return 'Vector2(%.1f, %.1f)' % (a, b)


def export_all(assets_dir, scripts_dir, detail=True):
    """Render kedua varian senjata, tulis PNG + hero_data.gd + armor_data.gd, patch art_data.gd. Mengembalikan dict HERO."""
    P_ = build_params()
    anim_counts = {k: len(v) for k, v in P_.items()}
    for weapon, folder in (('kat', 'hero'), ('star', 'hero_star')):
        d = os.path.join(assets_dir, folder)
        os.makedirs(d, exist_ok=True)
        fr = build(weapon)
        for name, frames in fr.items():
            sheet = strip([detail_pass(f, seed=5) for f in frames]) if detail else strip(frames)
            sheet.save(os.path.join(d, name + '.png'))
    # --- data posisi ujung pedang + gagang (relatif ke telapak kaki, menghadap kanan)
    lines = ['extends RefCounted', '# DIHASILKAN OTOMATIS oleh tools/art_hero.py (export_all) - jangan diedit manual.',
             '# Per frame: [tangan, ujung pedang] relatif ke telapak kaki (menghadap kanan), satuan logika.', '']
    for const, wp in (('TIP', 'kat'), ('TIP_STAR', 'star')):
        parts = []
        for name, plist in P_.items():
            items = []
            for p in plist:
                g = geom(p)
                tip = tip_of(p, wp)
                items.append('[%s, %s]' % (_v(*g['hf']), _v(*tip)))
            parts.append('"%s": [%s]' % (name, ', '.join(items)))
        lines.append('const %s := {%s}' % (const, ', '.join(parts)))
    lines.append('')
    open(os.path.join(scripts_dir, 'hero_data.gd'), 'w').write('\n'.join(lines) + '\n')
    # --- armor_data.gd: posisi wajah per frame (rumus + offset hasil kalibrasi terhadap sprite)
    heads = []
    for name, plist in P_.items():
        items = []
        for p in plist:
            h = geom(p)['head']
            items.append(_v(h[0] - 1.0, h[1] + 1.8))
        heads.append('    "%s": [%s]' % (name, ', '.join(items)))
    ad = ['extends RefCounted',
          '# Posisi wajah hero per frame (relatif ke telapak kaki, satuan logika). DIHASILKAN oleh tools/art_hero.py (export_all).',
          '# Dipakai untuk menempelkan helm Starscourge Radahn tepat di kepala pada semua animasi.', '',
          'const HEAD := {', ',\n'.join(heads), '}', '',
          'static func head_at(anim: String, frame: int) -> Vector2:',
          '    var arr: Array = HEAD.get(anim, HEAD["idle"])',
          '    return arr[clampi(frame, 0, arr.size() - 1)]', '']
    open(os.path.join(scripts_dir, 'armor_data.gd'), 'w').write('\n'.join(ad))
    hero = dict(cell=[CW, CH], foot=[FX, FY], anims=anim_counts)
    # --- patch art_data.gd bila sudah ada
    pth = os.path.join(scripts_dir, 'art_data.gd')
    if os.path.exists(pth):
        src = open(pth).read()
        new = 'const HERO := {"cell": Vector2(%d, %d), "foot": Vector2(%d, %d), "anims": {%s}}' % (
            CW, CH, FX, FY, ', '.join('"%s": %d' % (k, v) for k, v in anim_counts.items()))
        src = re.sub(r'^const HERO := .*$', new, src, flags=re.M)
        open(pth, 'w').write(src)
    return hero


if __name__ == '__main__':
    artlib.set_scale(2)
    o = build('kat')
    order = ['attack', 'attack2', 'attack3', 'heavy', 'riposte', 'parry', 'parry2']
    rows = [strip([detail_pass(f, seed=5) for f in o[k]]) for k in order]
    W = max(r.width for r in rows); H = sum(r.height for r in rows)
    sheet = Image.new('RGBA', (W, H), (46, 62, 78, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y)); y += r.height
    sheet.save('/tmp/hero_preview.png')
    print(sheet.size)
