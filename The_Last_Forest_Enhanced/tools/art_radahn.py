"""Sprite boss: STARSCOURGE RADAHN (di atas MALIKETH, lalu berjalan kaki) dan TREE SENTINEL (rig bagian terpisah)."""
import math, numpy as np
from PIL import Image
import artlib
from artlib import Mask, Sprite, detail_pass, ik2


def curve(pts, n=22):
    P = [np.array(p, float) for p in pts]
    P = [P[0]] + P + [P[-1]]
    out = []
    seg = max(2, n // max(1, len(pts) - 1))
    for i in range(1, len(P) - 2):
        for t in np.linspace(0, 1, seg, endpoint=False):
            t2, t3 = t * t, t * t * t
            q = 0.5 * ((2 * P[i]) + (-P[i - 1] + P[i + 1]) * t + (2 * P[i - 1] - 5 * P[i] + 4 * P[i + 1] - P[i + 2]) * t2 + (-P[i - 1] + 3 * P[i] - 3 * P[i + 1] + P[i + 2]) * t3)
            out.append(tuple(q))
    out.append(tuple(P[-2]))
    return out


def V(a, deg, r):
    t = math.radians(deg)
    return (a[0] + math.cos(t) * r, a[1] + math.sin(t) * r)


class Pen:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.s = Sprite(w, h)
        self.glows = []

    def M(self): return Mask(self.w, self.h)
    def poly(self, pts, col, **kw): self.s.add(self.M().poly(pts), col, **kw); return self
    def ell(self, c, rx, ry, col, rot=0.0, **kw): self.s.add(self.M().ell(c, rx, ry, rot), col, **kw); return self
    def chain(self, pts, r0, r1, col, **kw): self.s.add(self.M().chain(pts, r0, r1), col, **kw); return self
    def cap(self, a, b, r0, r1, col, **kw): self.s.add(self.M().cap(a, b, r0, r1), col, **kw); return self
    def strand(self, pts, r0, r1, col, n=22, **kw): return self.chain(curve(pts, n), r0, r1, col, **kw)

    def line(self, a, b, w, col, **kw):
        kw.setdefault('flat', True); kw.setdefault('outline', False)
        self.s.add(self.M().line(a, b, w), col, **kw); return self

    def px(self, pts, col, alpha=1.0): self.s.px(pts, col, alpha); return self
    def glow(self, c, r, col, st=0.5): self.glows.append((c, r, col, st)); return self

    def done(self, seed=3):
        self.s.outline('#0b0d18', 1)
        im = detail_pass(self.s.image(), seed=seed)
        if self.glows:
            sp = Sprite(self.w, self.h); sp.img = np.array(im)
            for g in self.glows: sp.glow(*g)
            im = sp.image()
        return im


# ------------------------------------------------------------------ MALIKETH
MB_W, MB_H = 440, 290
SADDLE = (205, 92)
MB_LEG_PIVOT_F, MB_LEG_PIVOT_B = (282, 170), (112, 170)
MB_LEG, MB_LEG_ANCHOR = (72, 150), (36, 12)
MB_MANE, MB_MANE_ANCHOR, MB_MANE_POS = (150, 110), (140, 90), (300, 96)


def maliketh_body():
    p = Pen(MB_W, MB_H)
    DK, MD, LT = '#1c1824', '#2a2433', '#3b3249'
    p.poly([(170, 118), (120, 40), (140, 78), (96, 52), (122, 100), (70, 92), (128, 128), (178, 140)], '#17121f', band=3)
    p.poly([(215, 112), (190, 22), (206, 62), (178, 40), (200, 96), (160, 84), (196, 124)], '#1c1626', band=3)
    for a, b in (((170, 118), (112, 44)), ((170, 122), (84, 94)), ((210, 112), (186, 30))):
        p.line(a, b, 1.1, '#4a3d63')
    p.strand([(88, 150), (52, 146), (24, 164), (10, 200), (22, 238)], 11, 2.2, DK, n=30, band=2)
    p.glow((22, 238), 16, '#ff5a3a', 0.5)
    p.ell((190, 150), 126, 54, MD, -0.05, band=3)
    p.ell((278, 140), 56, 52, MD, 0.1, band=3)
    p.ell((176, 176), 100, 18, LT, band=2, hi=False)
    for k in range(6):
        x = 130 + k * 17
        p.line((x, 132), (x + 4, 158 + (k % 2) * 4), 1.1, '#4a3d63')
    p.chain([(296, 128), (326, 98), (344, 70)], 38, 25, MD, band=3)
    p.poly([(326, 62), (368, 50), (410, 66), (424, 84), (408, 98), (366, 102), (336, 92)], MD, band=3)
    p.poly([(352, 94), (408, 98), (396, 116), (360, 112)], DK, band=2)
    for k in range(5):
        x = 372 + k * 8
        p.poly([(x, 98), (x + 3, 107), (x + 6, 98)], '#e9e0c9', band=1, outline=False)
    p.poly([(332, 56), (342, 34), (352, 58)], '#32283f', band=1)
    p.strand([(338, 60), (318, 34), (292, 16), (262, 14)], 7, 1.0, '#d9ccb0', n=28, band=2)
    p.strand([(354, 58), (342, 30), (322, 10), (298, 2)], 6, 1.0, '#cfc2a4', n=28, band=2)
    p.glow((394, 72), 18, '#ff4a38', 0.7)
    p.px([(392, 70), (393, 70), (394, 70), (395, 70), (393, 71), (394, 71)], '#ffe0a0')
    p.poly([(236, 112), (316, 120), (322, 170), (292, 196), (246, 186)], '#46332a', band=2)
    p.line((240, 120), (312, 128), 3.4, '#c99b56')
    p.line((246, 184), (292, 194), 2.6, '#c99b56')
    for k in range(5):
        p.ell((254 + k * 14, 142 + k * 3), 3.0, 3.0, '#e7bd75', band=1, outline=False)
    p.ell((286, 156), 13, 13, '#c99b56', band=1)
    p.ell((286, 156), 7.5, 7.5, '#7a2a2a', band=1)
    p.poly([(120, 108), (214, 96), (232, 112), (232, 138), (126, 140)], '#5b3a2a', band=2)
    p.line((122, 112), (228, 100), 2.2, '#c99b56')
    for k in range(6):
        x = 118 + k * 22
        p.poly([(x, 108 - abs(k - 3)), (x + 8, 84 - 3 * (k % 2)), (x + 14, 110 - abs(k - 3))], '#3a3050', band=1)
    return p.done(seed=11)


def maliketh_leg(front):
    w, h = MB_LEG
    p = Pen(w, h)
    hip = (36, 12); foot = (38, 134)
    knee, ft = ik2(hip, foot, 62, 62, 1 if front else -1)
    p.cap(hip, knee, 20, 13, '#2a2433', band=3)
    p.cap(knee, (ft[0], ft[1] - 6), 11, 7.5, '#1c1824', band=2)
    p.poly([(knee[0] - 12, knee[1] - 8), (knee[0] + 12, knee[1] - 8), (knee[0] + 9, knee[1] + 10), (knee[0] - 9, knee[1] + 10)], '#8a6a38', band=1)
    p.poly([(ft[0] - 11, ft[1] - 8), (ft[0] + 11, ft[1] - 8), (ft[0] + 16, ft[1] + 6), (ft[0] - 14, ft[1] + 6)], '#4a3d57', band=1)
    p.poly([(ft[0] + 8, ft[1] + 2), (ft[0] + 20, ft[1] + 8), (ft[0] + 8, ft[1] + 8)], '#d9ccb0', band=1, outline=False)
    p.line((ft[0] - 9, ft[1] - 6), (ft[0] + 10, ft[1] - 6), 1.6, '#c99b56')
    return p.done(seed=13)


def maliketh_mane():
    w, h = MB_MANE
    p = Pen(w, h)
    for k in range(11):
        y0 = 92 - k * 6.5
        L = 100 - k * 3 + (k % 3) * 8
        pts = [(8, y0), (8 + L * 0.35, y0 - 14 - k * 1.2), (8 + L * 0.7, y0 - 6 + (k % 2) * 8), (8 + L, y0 + 8 + (k % 3) * 6)]
        p.strand(pts, 5.2, 0.8, '#241c2e' if k % 2 == 0 else '#2f2540', n=20, band=1)
    for k in range(6):
        y0 = 86 - k * 10; L = 84 - k * 4
        p.strand([(10, y0), (10 + L * 0.4, y0 - 15 - k * 2), (10 + L * 0.8, y0 - 4)], 1.4, 0.4, '#d6483a', n=14, flat=True, outline=False)
    from PIL import ImageOps
    return ImageOps.mirror(p.done(seed=17))   # helai mengalir ke belakang (kiri)


# ------------------------------------------------------------------ RADAHN
RT_W, RT_H = 170, 210
RT_PIVOT, RT_NECK, RT_SH_F, RT_SH_B = (85, 204), (86, 34), (116, 54), (50, 56)
RH_W, RH_H, RH_PIVOT = 150, 170, (70, 122)
RA_W, RA_H, RA_PIVOT, RA_HAND = 150, 120, (16, 24), (128, 70)
RS_W, RS_H, RS_PIVOT = 90, 330, (45, 292)


def radahn_torso(omen=False):
    p = Pen(RT_W, RT_H)
    BR, BD, GD = '#b77c42', '#7a4a26', '#e0b25a'
    p.poly([(60, 40), (20, 90), (6, 170), (18, 206), (64, 196), (88, 90)], '#4a1a22', band=3)
    p.poly([(46, 142), (126, 142), (140, 200), (84, 208), (32, 200)], '#5b2328', band=2)
    for k in range(4):
        x = 40 + k * 26
        p.poly([(x, 150), (x + 22, 150), (x + 18, 200), (x + 2, 200)], '#8a4a2a' if k % 2 == 0 else '#6b3a22', band=1)
    p.line((36, 146), (134, 146), 4.6, GD)
    p.ell((86, 146), 9, 9, GD, band=1); p.ell((86, 146), 4.5, 4.5, '#7a2a2a', band=1)
    p.poly([(36, 54), (136, 50), (146, 144), (86, 154), (30, 144)], BR, band=3)
    p.poly([(52, 64), (122, 62), (130, 130), (86, 140), (48, 130)], BD, band=2, hi=False)
    p.ell((90, 96), 19, 19, GD, band=2)
    for k in range(12):
        a = k / 12 * 360
        p.poly([V((90, 96), a - 8, 19), V((90, 96), a, 27), V((90, 96), a + 8, 19)], '#c98a3a', band=1, outline=False)
    p.ell((90, 97), 11, 11, '#e9c97a', band=1)
    p.px([(86, 94), (87, 94), (94, 94), (95, 94), (90, 99), (89, 100), (91, 100)], '#4a2a16')
    for k in range(5):
        p.line((44, 58 + k * 17), (132, 56 + k * 17), 1.0, '#6a3a1e')
    for cx, cy, sg in ((54, 50, -1), (120, 50, 1)):
        p.ell((cx, cy), 23, 16, GD, 0.15 * sg, band=3)
        p.ell((cx, cy - 2), 15, 8, '#f3d78f', 0.15 * sg, band=1, outline=False)
        for k in range(4):
            p.poly([(cx + sg * (k * 6 - 8), cy - 14), (cx + sg * (k * 6 - 5), cy - 26 - (k % 2) * 5), (cx + sg * (k * 6 - 1), cy - 14)], '#c98a3a', band=1)
    p.poly([(68, 40), (104, 40), (108, 58), (64, 58)], '#8a5a30', band=1)
    if omen:
        for sg in (-1, 1):
            p.poly([(86 + sg * 40, 140), (86 + sg * 70, 118), (86 + sg * 52, 150)], '#d9ccb0', band=1)
            p.poly([(86 + sg * 30, 56), (86 + sg * 64, 30), (86 + sg * 44, 64)], '#d9ccb0', band=1)
    return p.done(seed=21)


def radahn_head(omen=False):
    p = Pen(RH_W, RH_H)
    BR, GD = '#b77c42', '#e0b25a'
    cols = ['#8f2024', '#c23b2e', '#e0563a', '#a52b2b', '#ff7a3a']
    for k in range(14):
        y0 = 54 + k * 4.6; L = 64 + (k % 4) * 9
        p.strand([(58, y0), (58 - L * 0.4, y0 - 12 + k * 0.6), (58 - L * 0.75, y0 + 6 + (k % 3) * 5), (58 - L, y0 + 22 + (k % 2) * 10 + k)], 6.0, 0.9, cols[k % 5], n=20, band=1)
    for k in range(6):
        y0 = 62 + k * 9
        p.strand([(52, y0), (30, y0 - 4 + k), (10, y0 + 16 + k * 3)], 1.1, 0.3, '#ffc07a', n=12, flat=True, outline=False)
    p.ell((78, 78), 36, 40, BR, band=3)
    p.poly([(44, 70), (60, 32), (98, 28), (116, 62), (108, 92), (50, 96)], '#c08a4e', band=2)
    p.poly([(54, 38), (74, 6), (90, 36)], '#c98a3a', band=1)
    p.poly([(88, 34), (112, 14), (110, 44)], '#c98a3a', band=1)
    p.ell((54, 42), 10, 11, GD, band=1); p.ell((54, 43), 5, 6, '#7a2a2a', band=1, outline=False)
    p.poly([(82, 70), (116, 62), (120, 100), (96, 126), (76, 112)], '#9a6a38', band=2)
    p.line((84, 74), (116, 68), 3.2, '#2a1810')
    p.px([(96, 72), (97, 72), (98, 72), (104, 71), (105, 71), (106, 71)], '#ffd060')
    p.glow((101, 71), 14, '#ffb040', 0.55)
    p.line((100, 78), (100, 112), 1.4, '#6a3a1e')
    if omen:
        for sg, (a, b) in enumerate(((60, 30), (96, 24))):
            p.chain([(a, b + 8), (a - 10 + sg * 18, b - 14), (a - 14 + sg * 26, b - 28)], 5, 1.0, '#d9ccb0', band=1)
    return p.done(seed=23)


def radahn_arm(omen=False):
    p = Pen(RA_W, RA_H)
    sh = RA_PIVOT; el = (68, 52); hand = RA_HAND
    p.cap(sh, el, 15, 12, '#7a2a2a', band=2)
    p.cap(el, hand, 12, 10, '#b77c42', band=2)
    p.poly([(el[0] + 10, el[1] - 16), (hand[0] - 6, hand[1] - 18), (hand[0] - 4, hand[1] + 16), (el[0] + 8, el[1] + 14)], '#d6a85a', band=2)
    for k in range(3):
        p.line((el[0] + 14 + k * 13, el[1] - 12 + k * 4), (el[0] + 12 + k * 13, el[1] + 12 + k * 4), 1.2, '#7a4a26')
    p.ell(hand, 13, 12, '#9a6a38', band=2)
    p.ell(el, 13, 13, '#e0b25a', band=2)
    if omen:
        p.poly([(el[0] + 4, el[1] + 10), (el[0] + 16, el[1] + 34), (el[0] + 22, el[1] + 8)], '#d9ccb0', band=1)
        p.poly([(el[0] + 24, el[1] - 10), (el[0] + 40, el[1] - 36), (el[0] + 38, el[1] - 8)], '#d9ccb0', band=1)
    return p.done(seed=25)


def radahn_sword():
    p = Pen(RS_W, RS_H)
    cx = 45
    p.cap((cx, 296), (cx, 322), 4.2, 4.0, '#4a1a1a', band=1)
    p.ell((cx, 326), 7, 6, '#e0b25a', band=1)
    for k in range(5):
        p.line((cx - 4, 298 + k * 5), (cx + 4, 301 + k * 5), 1.0, '#c23b2e')
    p.poly([(cx - 28, 282), (cx + 28, 282), (cx + 22, 294), (cx - 22, 294)], '#e0b25a', band=2)
    p.ell((cx, 288), 6, 6, '#7a2a2a', band=1)
    left = [(cx - 12, 282), (cx - 20, 230), (cx - 22, 170), (cx - 18, 110), (cx - 8, 56), (cx + 6, 14), (cx + 14, 2)]
    right = [(cx + 12, 282), (cx + 14, 230), (cx + 12, 170), (cx + 10, 110), (cx + 12, 60), (cx + 14, 22), (cx + 14, 2)]
    p.poly(left + right[::-1], '#cfc9bb', band=3)
    p.line((cx - 1, 276), (cx + 1, 30), 2.2, '#ff7a3a')
    p.glow((cx, 150), 40, '#ff7a3a', 0.35)
    for k in range(6):
        y = 250 - k * 34
        p.px([(cx - 7, y), (cx + 7, y), (cx - 6, y + 1), (cx + 6, y + 1)], '#ffb070')
    return p.done(seed=27)


def radahn_leg(omen=False):
    p = Pen(70, 150)
    hip = (34, 10); foot = (36, 134)
    knee, ft = ik2(hip, foot, 62, 62, 1)
    p.cap(hip, knee, 17, 13, '#5b2328', band=3)
    p.cap(knee, (ft[0], ft[1] - 8), 13, 10, '#b77c42', band=2)
    p.ell(knee, 13, 12, '#e0b25a', band=2)
    p.poly([(knee[0] - 10, knee[1] + 8), (knee[0] + 12, knee[1] + 8), (ft[0] + 11, ft[1] - 10), (ft[0] - 11, ft[1] - 10)], '#d6a85a', band=2)
    p.poly([(ft[0] - 12, ft[1] - 8), (ft[0] + 13, ft[1] - 8), (ft[0] + 26, ft[1] + 6), (ft[0] - 12, ft[1] + 6)], '#7a4a26', band=1)
    if omen:
        p.poly([(knee[0] + 6, knee[1] - 4), (knee[0] + 28, knee[1] - 16), (knee[0] + 14, knee[1] + 8)], '#d9ccb0', band=1)
    return p.done(seed=29)


# ------------------------------------------------------------------ TREE SENTINEL
TH_W, TH_H = 420, 270
TS_SADDLE = (190, 96)
TH_LEG, TH_LEG_ANCHOR, TH_LEG_PIVOT_F, TH_LEG_PIVOT_B = (64, 150), (32, 12), (290, 176), (112, 176)
TK_W, TK_H, TK_PIVOT, TK_SH_F = 150, 220, (76, 212), (104, 62)
TA_W, TA_H, TA_PIVOT, TA_HAND = 120, 100, (14, 18), (98, 54)
THB_W, THB_H, THB_PIVOT = 70, 430, (35, 330)
TSH_W, TSH_H, TSH_PIVOT = 120, 150, (60, 75)


def sentinel_horse():
    p = Pen(TH_W, TH_H)
    WH, GD, DG = '#e6e0cf', '#d9a840', '#8a6a2a'
    p.strand([(80, 128), (44, 136), (22, 174), (20, 228)], 10, 2.5, '#d8d0b8', n=26, band=2)
    p.ell((180, 142), 112, 48, WH, -0.04, band=3)
    p.ell((266, 132), 46, 44, WH, 0.1, band=3)
    p.chain([(286, 118), (318, 86), (340, 60)], 32, 20, WH, band=3)
    p.poly([(326, 50), (376, 54), (404, 96), (394, 112), (366, 106), (332, 80)], WH, band=3)
    p.ell((356, 60), 5, 4, '#2a2a2a', band=1, outline=False)
    for k in range(6):
        p.poly([(300 + k * 5, 70 - k * 3), (288 + k * 5, 44 - k * 4), (316 + k * 5, 64 - k * 3)], '#c8bfa4', band=1, outline=False)
    p.poly([(120, 100), (250, 96), (276, 150), (240, 184), (130, 182), (92, 150)], '#cdb066', band=3)
    for k in range(5):
        x = 112 + k * 30
        p.poly([(x, 104), (x + 28, 102), (x + 28, 178), (x + 4, 180)], GD if k % 2 == 0 else '#c49a3a', band=1)
    p.line((104, 108), (258, 104), 3.4, DG)
    p.line((100, 176), (262, 176), 3.0, DG)
    p.poly([(332, 48), (376, 54), (400, 90), (372, 92), (344, 76)], GD, band=2)
    p.ell((362, 64), 8, 8, '#f3d78f', band=1, outline=False)
    p.poly([(292, 100), (338, 82), (350, 112), (306, 128)], '#cdb066', band=2)
    p.poly([(140, 94), (238, 90), (252, 128), (150, 132)], '#6b2f2a', band=2)
    p.line((142, 96), (246, 92), 2.2, DG)
    p.ell((270, 150), 10, 10, DG, band=1); p.ell((270, 150), 5.5, 5.5, '#f3d78f', band=1)
    return p.done(seed=31)


def sentinel_leg(front):
    p = Pen(*TH_LEG)
    hip = TH_LEG_ANCHOR; foot = (34, 136)
    knee, ft = ik2(hip, foot, 60, 62, 1 if front else -1)
    p.cap(hip, knee, 17, 11, '#e6e0cf', band=3)
    p.cap(knee, (ft[0], ft[1] - 8), 10, 7, '#e6e0cf', band=2)
    p.poly([(knee[0] - 11, knee[1] - 4), (knee[0] + 11, knee[1] - 4), (knee[0] + 9, knee[1] + 14), (knee[0] - 9, knee[1] + 14)], '#d9a840', band=1)
    p.poly([(ft[0] - 10, ft[1] - 10), (ft[0] + 10, ft[1] - 10), (ft[0] + 13, ft[1] + 6), (ft[0] - 13, ft[1] + 6)], '#8a6a2a', band=1)
    return p.done(seed=33)


def sentinel_knight():
    p = Pen(TK_W, TK_H)
    GD, DG, LG = '#d9a840', '#8a6a2a', '#f3d78f'
    p.poly([(56, 56), (22, 100), (14, 190), (50, 204), (70, 100)], '#6b2f2a', band=2)
    p.poly([(46, 150), (106, 150), (120, 206), (76, 214), (34, 206)], '#b88a30', band=2)
    for k in range(4):
        x = 38 + k * 21
        p.poly([(x, 156), (x + 20, 156), (x + 16, 204), (x + 2, 204)], GD if k % 2 == 0 else '#c49a3a', band=1)
    p.line((40, 152), (112, 152), 4, DG)
    p.poly([(36, 64), (112, 60), (122, 152), (76, 160), (32, 150)], GD, band=3)
    p.poly([(50, 74), (100, 72), (106, 140), (76, 148), (48, 138)], '#c49a3a', band=2, hi=False)
    p.line((75, 142), (75, 90), 2.4, LG)
    p.poly([(75, 88), (52, 96), (60, 108), (75, 104), (90, 108), (98, 96)], LG, band=1, outline=False)
    for k in range(4):
        p.line((75, 120 - k * 8), (62 + k * 2, 112 - k * 9), 1.1, LG)
        p.line((75, 120 - k * 8), (88 - k * 2, 112 - k * 9), 1.1, LG)
    for cx, cy, sg in ((44, 60, -1), (108, 60, 1)):
        p.ell((cx, cy), 24, 17, '#e0b44a', 0.12 * sg, band=3)
        p.ell((cx, cy - 3), 16, 8, LG, 0.12 * sg, band=1, outline=False)
        p.poly([(cx - 6, cy - 14), (cx, cy - 28), (cx + 6, cy - 14)], '#c49a3a', band=1)
    p.poly([(58, 52), (94, 52), (96, 62), (56, 62)], DG, band=1)
    p.ell((76, 30), 25, 28, '#e0b44a', band=3)
    p.poly([(52, 30), (100, 30), (96, 52), (56, 52)], '#c49a3a', band=2)
    p.line((56, 36), (98, 36), 3.6, '#1a1208')
    p.px([(78, 35), (79, 35), (86, 35), (87, 35)], '#ffe9a0')
    for k, (dx, a) in enumerate(((-16, -115), (-8, -100), (2, -88), (12, -76), (20, -64))):
        base = (76 + dx * 0.3, 8)
        tip = V(base, a, 22 + (k % 2) * 6)
        p.poly([(base[0] - 4, base[1] + 4), tip, (base[0] + 4, base[1] + 4)], '#f3d78f' if k % 2 == 0 else '#e0b44a', band=1)
    return p.done(seed=35)


def sentinel_arm():
    p = Pen(TA_W, TA_H)
    sh = TA_PIVOT; el = (54, 46); hand = TA_HAND
    p.cap(sh, el, 14, 11, '#c49a3a', band=2)
    p.cap(el, hand, 11, 9, '#d9a840', band=2)
    p.ell(el, 12, 12, '#e0b44a', band=2)
    p.poly([(el[0] + 10, el[1] - 14), (hand[0] - 6, hand[1] - 15), (hand[0] - 4, hand[1] + 14), (el[0] + 8, el[1] + 12)], '#e0b44a', band=2)
    p.ell(hand, 11, 10, '#8a6a2a', band=2)
    return p.done(seed=37)


def sentinel_halberd():
    p = Pen(THB_W, THB_H)
    cx = 35
    p.line((cx, 90), (cx, 424), 5.6, '#7a4a26', flat=False, outline=True)
    for k in range(5):
        p.line((cx - 5, 150 + k * 40), (cx + 5, 150 + k * 40), 2.0, '#d9a840')
    p.ell((cx, 428), 5, 5, '#d9a840', band=1)
    p.poly([(cx - 6, 92), (cx, 22), (cx + 6, 92)], '#f3d78f', band=2)
    p.poly([(cx + 4, 98), (cx + 34, 84), (cx + 36, 42), (cx + 22, 58), (cx + 4, 64)], '#e0b44a', band=2)
    p.poly([(cx - 4, 104), (cx - 26, 118), (cx - 8, 124)], '#c49a3a', band=1)
    p.ell((cx, 104), 7, 5, '#d9a840', band=1)
    p.glow((cx + 10, 70), 22, '#ffe08a', 0.35)
    return p.done(seed=39)


def sentinel_shield():
    p = Pen(TSH_W, TSH_H)
    p.poly([(60, 6), (112, 22), (116, 80), (88, 128), (60, 146), (32, 128), (4, 80), (8, 22)], '#d9a840', band=3)
    p.poly([(60, 18), (100, 30), (104, 78), (82, 116), (60, 132), (38, 116), (16, 78), (20, 30)], '#c49a3a', band=2, hi=False)
    p.line((60, 112), (60, 52), 3.0, '#f3d78f')
    p.poly([(60, 46), (36, 56), (44, 70), (60, 64), (76, 70), (84, 56)], '#f3d78f', band=1, outline=False)
    for k in range(4):
        p.line((60, 100 - k * 10), (46 + k * 2, 92 - k * 11), 1.5, '#f3d78f')
        p.line((60, 100 - k * 10), (74 - k * 2, 92 - k * 11), 1.5, '#f3d78f')
    for pt in ((60, 12), (108, 28), (12, 28), (112, 76), (8, 76), (60, 140)):
        p.ell(pt, 3, 3, '#fff0b8', band=1, outline=False)
    p.glow((60, 70), 40, '#ffe08a', 0.22)
    return p.done(seed=41)


def build():
    I = {
        'mal_body': maliketh_body(), 'mal_leg_f': maliketh_leg(True), 'mal_leg_b': maliketh_leg(False), 'mal_mane': maliketh_mane(),
        'rad_torso': radahn_torso(False), 'rad_torso_omen': radahn_torso(True),
        'rad_head': radahn_head(False), 'rad_head_omen': radahn_head(True),
        'rad_arm': radahn_arm(False), 'rad_arm_omen': radahn_arm(True),
        'rad_sword': radahn_sword(), 'rad_leg': radahn_leg(False), 'rad_leg_omen': radahn_leg(True),
        'ts_horse': sentinel_horse(), 'ts_leg_f': sentinel_leg(True), 'ts_leg_b': sentinel_leg(False),
        'ts_knight': sentinel_knight(), 'ts_arm': sentinel_arm(), 'ts_halberd': sentinel_halberd(), 'ts_shield': sentinel_shield(),
    }
    L = list
    meta = dict(
        mal=dict(body=[MB_W, MB_H], saddle=L(SADDLE), leg_f=L(MB_LEG_PIVOT_F), leg_b=L(MB_LEG_PIVOT_B), leg_size=L(MB_LEG), leg_anchor=L(MB_LEG_ANCHOR), mane_size=L(MB_MANE), mane_anchor=L(MB_MANE_ANCHOR), mane_pos=L(MB_MANE_POS)),
        rad=dict(torso=[RT_W, RT_H], torso_pivot=L(RT_PIVOT), neck=L(RT_NECK), sh_f=L(RT_SH_F), sh_b=L(RT_SH_B), head=[RH_W, RH_H], head_pivot=L(RH_PIVOT),
                 arm=[RA_W, RA_H], arm_pivot=L(RA_PIVOT), hand=L(RA_HAND), sword=[RS_W, RS_H], sword_pivot=L(RS_PIVOT), leg=[70, 150], leg_anchor=[34, 10]),
        ts=dict(horse=[TH_W, TH_H], saddle=L(TS_SADDLE), leg_f=L(TH_LEG_PIVOT_F), leg_b=L(TH_LEG_PIVOT_B), leg_size=L(TH_LEG), leg_anchor=L(TH_LEG_ANCHOR),
                knight=[TK_W, TK_H], knight_pivot=L(TK_PIVOT), sh_f=L(TK_SH_F), arm=[TA_W, TA_H], arm_pivot=L(TA_PIVOT), hand=L(TA_HAND),
                halberd=[THB_W, THB_H], halberd_pivot=L(THB_PIVOT), shield=[TSH_W, TSH_H], shield_pivot=L(TSH_PIVOT)),
    )
    return I, meta


if __name__ == '__main__':
    I, meta = build()
    def sheet(names, path, scale):
        W = sum(I[n].width for n in names) + 10 * len(names); H = max(I[n].height for n in names)
        sh = Image.new('RGBA', (W, H), (46, 52, 66, 255)); x = 0
        for n in names:
            sh.alpha_composite(I[n], (x, 0)); x += I[n].width + 10
        sh.resize((int(W * scale), int(H * scale)), Image.LANCZOS).save(path)
    sheet(['mal_body', 'mal_leg_f', 'mal_mane'], '/home/claude/prev_mal.png', 0.9)
    sheet(['rad_torso_omen', 'rad_head', 'rad_arm', 'rad_sword', 'rad_leg'], '/home/claude/prev_rad.png', 1.0)
    sheet(['ts_horse', 'ts_leg_f', 'ts_knight', 'ts_arm', 'ts_halberd', 'ts_shield'], '/home/claude/prev_ts.png', 0.9)
    print('ok')
