import math, numpy as np
from PIL import Image
from artlib import *

def V(a, deg, r):
    t = math.radians(deg)
    return np.array([a[0] + math.cos(t) * r, a[1] + math.sin(t) * r])

def M(w, h): return Mask(w, h)

# ============================================================ SLIME
SW, SH = 64, 56
def slime(anim, i, n):
    s = Sprite(SW, SH)
    t = i / n * math.tau
    w, h, oy, lean = 38, 26, 0, 0
    eyew = 0
    if anim == 'idle':
        h += math.sin(t) * 1.6; w -= math.sin(t) * 1.4
    elif anim == 'move':
        k = i / n
        if k < 0.25: h, w, oy = 18, 46, 0
        elif k < 0.55: h, w, oy = 36, 32, 8 + 6 * math.sin((k - 0.25) / 0.3 * math.pi)
        elif k < 0.8: h, w, oy = 30, 36, 3
        else: h, w, oy = 20, 44, 0
        lean = 2
    elif anim == 'windup':
        h, w = 15 + i * 1, 48; eyew = 1
    elif anim == 'attack':
        h, w, oy, lean = [(40, 28, 10, 5), (34, 34, 14, 7), (22, 44, 2, 4)][i % 3]; eyew = 1
    elif anim == 'hurt':
        h, w = 20, 44; eyew = 2
    cx, base = SW / 2 + lean, SH - 5 - oy
    cy = base - h / 2
    body = M(SW, SH).ell((cx, cy), w / 2, h / 2).erase_poly([(0, base + 0.5), (SW, base + 0.5), (SW, SH), (0, SH)])
    s.add(body, '#43c98a', band=3)
    # kilau & gelembung dalam
    s.add(M(SW, SH).ell((cx - w * 0.2, cy - h * 0.18), w * 0.18, h * 0.14, -0.4), '#9bf0c0', flat=True, outline=False)
    s.px([(cx + w * 0.22, cy - h * 0.05), (cx + w * 0.26, cy + h * 0.08), (cx - w * 0.08, cy + h * 0.2)], '#8fe8b6')
    # inti bercahaya
    s.add(M(SW, SH).ell((cx + 1, cy + h * 0.15), 3.6, 3.2), '#e6ff7a', band=1, hi=False)
    s.px([(cx, cy + h * 0.1)], '#ffffff')
    # mata
    ey = cy - h * 0.12
    for dx in (-w * 0.18, w * 0.18):
        s.add(M(SW, SH).ell((cx + dx + 2, ey), 3.2, 4.0 - eyew * 0.5), '#10221c', band=1, outline=False, flat=True)
        s.px([(cx + dx + 3, ey - 1.5)], '#ffffff')
    if anim in ('attack', 'windup'):
        s.px([(cx + k, ey + h * 0.28) for k in (-3, -2, -1, 0, 1, 2, 3)], '#10221c')
        s.px([(cx - 2, ey + h * 0.28 + 1), (cx + 2, ey + h * 0.28 + 1)], '#ffffff')
    # daun di atas kepala
    top = (cx - 2, cy - h / 2 + 1)
    s.add(M(SW, SH).cap(top, (top[0] + 1, top[1] - 5), 0.8, 0.8), '#2c7a3f', band=1, outline=False)
    s.add(M(SW, SH).ell((top[0] + 4, top[1] - 6), 4, 2.2, -0.5), '#58c25b')
    s.add(M(SW, SH).ell((top[0] - 3, top[1] - 5), 3.4, 2.0, 0.5), '#3fa44d')
    s.outline('#0b1f1a', 1)
    return s.image()

# ============================================================ BIPED helper (imp, goblin, golem)
def biped(CW, CH, FX, FY, st, pose, weapon=None, backdeco=None, frontdeco=None):
    s = Sprite(CW, CH)
    P = lambda p: (FX + p[0], FY + p[1])
    dy = pose.get('dy', 0); lean = pose.get('lean', 0); crouch = pose.get('crouch', 0)
    hip = np.array([0, -st['leg'] * 2 + dy + crouch], float)
    neck = hip + np.array([lean, -st['torso']])
    head = neck + np.array([st.get('headx', 1.5) + lean * 0.2, -st['head'] * 0.8 + pose.get('headdy', 0)])
    sh = neck + np.array([0, 2.0])
    if backdeco: backdeco(s, P, hip, neck, head, pose)
    # lengan belakang
    ab = V(sh, pose.get('arm_b', 100), st['arm'])
    hb = V(ab, pose.get('arm_b', 100) + 20, st['arm'] * 0.95)
    s.add(M(CW, CH).cap(P(sh), P(ab), st['ar'], st['ar'] * 0.9).cap(P(ab), P(hb), st['ar'] * 0.9, st['ar'] * 0.85), st['skin_d'])
    s.add(M(CW, CH).ell(P(hb), st['ar'] * 1.05), st['skin_d'], band=1)
    def leg(foot, back):
        hp = hip + np.array([-st['hipw'] if back else st['hipw'], 1])
        ft = np.array(foot, float)
        knee, ft2 = ik2(hp, ft + np.array([0, -st['boot']]), st['leg'], st['leg'], 1)
        col = st['pant']
        s.add(M(CW, CH).cap(P(hp), P(knee), st['lr'] * 1.1, st['lr']).cap(P(knee), P(ft2), st['lr'], st['lr'] * 0.85), col)
        toe = ft + np.array([st['foot'], 0])
        s.add(M(CW, CH).poly([P(ft2 + (-st['lr'], -1)), P(ft2 + (st['lr'], -1)), P(toe + (1, -1.5)), P(toe + (1, 1)), P(ft + (-st['lr'] - 1, 1))]), st['boot_c'])
    leg(pose['fb'], True)
    # badan
    tw = st['tw']
    s.add(M(CW, CH).poly([P(sh + (-tw, 0)), P(sh + (tw, 0.5)), P(hip + (tw * 0.9 + lean * 0.1, 0)), P(hip + (-tw * 0.9, 0))]), st['body'], band=2)
    if st.get('belly'):
        s.add(M(CW, CH).ell(P((hip + sh) / 2 + (tw * 0.4, 0)), tw * 0.8, st['torso'] * 0.4), st['belly'], band=1, hi=False)
    s.add(M(CW, CH).poly([P(hip + (-tw * 1.0, -1)), P(hip + (tw * 1.0, -1)), P(hip + (tw * 1.2, st['skirt'] + math.sin(pose.get('sw', 0)))), P(hip + (0, st['skirt'] + 2)), P(hip + (-tw * 1.2, st['skirt']))]), st['cloth'], band=1)
    leg(pose['ff'], False)
    if frontdeco: frontdeco(s, P, hip, neck, head, pose)
    # kepala
    hc = P(head)
    s.add(M(CW, CH).ell(hc, st['head'], st['head'] * st.get('headh', 1.0)), st['skin'])
    st['headfn'](s, P, head, pose)
    # lengan depan
    af = V(sh, pose.get('arm_f', 60), st['arm'])
    hf = V(af, pose.get('arm_f', 60) + pose.get('bend', 25), st['arm'] * 0.95)
    s.add(M(CW, CH).cap(P(sh), P(af), st['ar'] * 1.1, st['ar']).cap(P(af), P(hf), st['ar'], st['ar'] * 0.9), st['skin'])
    s.add(M(CW, CH).ell(P(hf), st['ar'] * 1.1), st['skin'], band=1)
    if weapon: weapon(s, P, hf, pose)
    s.outline('#0b0d18', 1)
    return s.image()

def walk_pose(ph, S, L, bob):
    f = lambda p: (-S * math.cos(p), -L * max(0, math.sin(p)))
    return dict(ff=f(ph), fb=f(ph + math.pi), dy=-abs(math.sin(ph)) * bob, arm_f=75 + 25 * math.sin(ph + math.pi), arm_b=105 + 20 * math.sin(ph), sw=ph, lean=1.5)

# ============================================================ MASK IMP
IW, IH = 88, 80
IMP = dict(leg=8.5, torso=12, head=7.5, arm=8, ar=2.1, lr=2.4, hipw=2, boot=2, foot=4, tw=4.8, skirt=7,
           skin='#d1623f', skin_d='#a5452f', pant='#8a3a2b', boot_c='#4b2f22', body='#c75a3a', cloth='#2f8f6e', belly='#e89a6b', headx=1)
def imp_head(s, P, head, pose):
    hc = P(head)
    # topeng kayu
    s.add(M(IW, IH).poly([(hc[0] - 7, hc[1] - 6), (hc[0] + 7.5, hc[1] - 6.5), (hc[0] + 8, hc[1] + 3), (hc[0] + 2, hc[1] + 9), (hc[0] - 6, hc[1] + 5)]), '#c49a5d')
    s.add(M(IW, IH).poly([(hc[0] - 2, hc[1] - 6), (hc[0] + 2, hc[1] + 6), (hc[0] + 3, hc[1] - 6)]), '#8a6238', band=1, outline=False)
    # mata menyala
    s.px([(hc[0] + 1, hc[1] - 1), (hc[0] + 2, hc[1] - 1), (hc[0] + 4, hc[1] - 1), (hc[0] + 5, hc[1] - 1), (hc[0] + 1, hc[1]), (hc[0] + 2, hc[1]), (hc[0] + 4, hc[1]), (hc[0] + 5, hc[1])], '#ffd24a')
    s.px([(hc[0] + 2, hc[1] + 4), (hc[0] + 3, hc[1] + 4), (hc[0] + 4, hc[1] + 4), (hc[0] + 5, hc[1] + 4)], '#3b2416')
    # jambul bulu
    sw = pose.get('sw', 0)
    for k, col in enumerate(['#e0463c', '#28b59a', '#e0463c', '#f2b13c']):
        a = -120 + k * 25 + math.sin(sw + k) * 5
        s.add(M(IW, IH).cap((hc[0] - 1 + k * 1.5, hc[1] - 6), tuple(V((hc[0] - 1 + k * 1.5, hc[1] - 6), a, 10 - k)), 1.6, 0.6), col, band=1, outline=False)
    # tanduk kecil
    s.add(M(IW, IH).poly([(hc[0] - 7, hc[1] - 3), (hc[0] - 11, hc[1] - 10), (hc[0] - 5, hc[1] - 7)]), '#e8d9b0', band=1)
def imp_weapon(s, P, hand, pose):
    a = pose.get('axe', -40)
    h = np.array(hand)
    tip = V(h, a, 20)
    s.add(M(IW, IH).cap(P(V(h, a + 180, 4)), P(tip), 1.4, 1.4), '#6a4528', band=1)
    head = V(h, a, 18)
    nrm = V((0, 0), a + 90, 1)
    s.add(M(IW, IH).poly([P(head + nrm * 7), P(head + V((0, 0), a, 7) + nrm * 2), P(head + V((0, 0), a, 8) - nrm * 3), P(head - nrm * 5), P(head - V((0, 0), a, 2))]), '#8d93a1')
    s.px([P(head + nrm * 6 + V((0, 0), a, 2))], '#e7edf5')
    s.add(M(IW, IH).ell(P(h), 2.3), '#d1623f', band=1)
def imp_back(s, P, hip, neck, head, pose):
    sw = pose.get('sw', 0)
    s.add(M(IW, IH).chain([P(hip + (-3, -2)), P(hip + (-9, 1 + math.sin(sw) * 2)), P(hip + (-14, -3 + math.sin(sw + 1) * 3)), P(hip + (-18, -9 + math.sin(sw + 2) * 3))], 1.8, 0.7), '#a5452f', band=1)
def imp(anim, i, n):
    t = i / n * math.tau
    if anim == 'idle':
        p = dict(ff=(5, 0), fb=(-5, 0), dy=math.sin(t) * 0.8, arm_f=70, arm_b=105, sw=t, axe=-50 + math.sin(t) * 4, lean=0.5)
    elif anim == 'move':
        p = walk_pose(t, 8, 6, 2); p['axe'] = -35 + math.sin(t) * 6; p['lean'] = 2.5
    elif anim == 'windup':
        p = dict(ff=(7, 0), fb=(-8, 0), crouch=2, lean=-2, arm_f=-130, bend=40, arm_b=120, axe=-155, sw=0.3)
    elif anim == 'attack':
        p = [dict(ff=(10, 0), fb=(-8, -3), crouch=1, lean=4, arm_f=-40, bend=20, axe=-70, dy=-4, sw=0.8),
             dict(ff=(12, -2), fb=(-8, -4), crouch=2, lean=6, arm_f=10, bend=10, axe=10, dy=-3, sw=1.2),
             dict(ff=(12, 0), fb=(-8, 0), crouch=3, lean=5, arm_f=50, bend=10, axe=60, sw=1.6)][i % 3]
    else:
        p = dict(ff=(2, 0), fb=(-8, 0), lean=-4, arm_f=-110, arm_b=150, axe=-120, sw=0.5, crouch=1)
    return biped(IW, IH, 44, 74, IMP, p, imp_weapon, imp_back)

IMP['headfn'] = imp_head

# ============================================================ GOBLIN BRUTE (dengan perisai + golok)
GW, GH = 104, 96
GOB = dict(leg=10, torso=14, head=8.5, arm=9.5, ar=3.0, lr=3.3, hipw=3, boot=2.5, foot=5, tw=7, skirt=8,
           skin='#7db04f', skin_d='#5a8a3a', pant='#5e4a35', boot_c='#3b2a1d', body='#6c9d44', cloth='#a5532c', belly='#8fc063', headx=1.5, belly_=1)
def gob_head(s, P, head, pose):
    hc = P(head)
    # telinga runcing
    s.add(M(GW, GH).poly([(hc[0] - 6, hc[1] - 3), (hc[0] - 18, hc[1] - 8 + math.sin(pose.get('sw', 0)) * 1.5), (hc[0] - 7, hc[1] + 2)]), '#7db04f', band=1)
    # helm kulit & alis
    s.add(M(GW, GH).poly([(hc[0] - 9, hc[1] - 1), (hc[0] - 7, hc[1] - 9), (hc[0] + 3, hc[1] - 11), (hc[0] + 9, hc[1] - 4), (hc[0] + 9, hc[1] - 2), (hc[0] - 1, hc[1] - 3)]), '#6d4a2b', band=1)
    s.px([(hc[0] + 3, hc[1] + 0), (hc[0] + 4, hc[1] + 0), (hc[0] + 5, hc[1] + 0), (hc[0] + 3, hc[1] + 1), (hc[0] + 4, hc[1] + 1)], '#ffe36a')
    s.px([(hc[0] + 4, hc[1] + 0)], '#7a1d0b')
    # taring
    s.add(M(GW, GH).poly([(hc[0] + 3, hc[1] + 5), (hc[0] + 8, hc[1] + 5), (hc[0] + 7, hc[1] + 8), (hc[0] + 4, hc[1] + 8)]), '#f0ead6', band=1, outline=False)
def gob_deco(s, P, hip, neck, head, pose):
    sh = neck + np.array([2, 3])
    s.add(M(GW, GH).ell(P(sh + (-2, 0)), 6.5, 4.6, -0.2), '#8a5a33', band=2)
    s.px([P(sh + (-5, -1)), P(sh + (-2, -2)), P(sh + (1, -1))], '#d9dde3')
    s.add(M(GW, GH).line(P(neck + (-5, 2)), P(hip + (7, -1)), 1.5), '#4b3220', flat=True, outline=False)
    s.add(M(GW, GH).line(P(hip + (-8, -2)), P(hip + (9, -2)), 2.0), '#3d2a1b', flat=True, outline=False)
    s.add(M(GW, GH).ell(P(hip + (1, -2)), 2.8, 2.4), '#ece5d0', band=1)
def gob_weapon(s, P, hand, pose):
    a = pose.get('axe', -40); h = np.array(hand)
    nrm = V((0, 0), a + 90, 1)
    tip = V(h, a, 14)
    s.add(M(GW, GH).cap(P(V(h, a + 180, 3)), P(tip), 1.6, 1.6), '#5b3a22', band=1)
    s.add(M(GW, GH).poly([P(h + V((0, 0), a, 10) + nrm * 1), P(h + V((0, 0), a, 26) + nrm * 1), P(h + V((0, 0), a, 28) - nrm * 7), P(h + V((0, 0), a, 12) - nrm * 7)]), '#aeb5bf')
    s.add(M(GW, GH).line(P(h + V((0, 0), a, 12) - nrm * 6.5), P(h + V((0, 0), a, 27) - nrm * 6.5), 0.8), '#f1f5fa', flat=True, outline=False)
def gob_front(s, P, hip, neck, head, pose):
    g = pose.get('guard', 0)
    c = np.array([hip[0] + 8 + g * 5, hip[1] - 12 + g * 1])
    r = 11 + g * 2
    s.add(M(GW, GH).ell(P(c), r * 0.62, r), '#7a5230')
    s.add(M(GW, GH).ell(P(c + (1, 0)), r * 0.4, r * 0.72), '#9a6c40', band=1)
    s.add(M(GW, GH).ell(P(c + (1, 0)), 2.4), '#c9ccd2', band=1)
    s.px([P(c + (1, -r * 0.6)), P(c + (1, r * 0.6))], '#d9dde3')
def gob(anim, i, n):
    t = i / n * math.tau
    if anim == 'idle':
        p = dict(ff=(6, 0), fb=(-6, 0), dy=math.sin(t) * 0.9, arm_f=55, arm_b=110, axe=-70, sw=t, lean=0.5)
    elif anim == 'move':
        p = walk_pose(t, 7, 5, 1.8); p['axe'] = -60 + math.sin(t) * 5
    elif anim == 'windup':
        p = dict(ff=(8, 0), fb=(-9, 0), crouch=2, lean=-3, arm_f=-125, bend=35, axe=-160, sw=0.2)
    elif anim == 'attack':
        p = [dict(ff=(11, 0), fb=(-9, 0), crouch=2, lean=3, arm_f=-60, bend=20, axe=-90, sw=0.7),
             dict(ff=(13, 0), fb=(-9, 0), crouch=3, lean=6, arm_f=15, bend=10, axe=15, sw=1.2),
             dict(ff=(13, 0), fb=(-9, 0), crouch=3, lean=6, arm_f=45, bend=10, axe=50, sw=1.6)][i % 3]
    elif anim == 'guard':
        p = dict(ff=(8, 0), fb=(-7, 0), crouch=2, lean=2, arm_f=40, axe=-30, sw=0.3, guard=1)
    else:
        p = dict(ff=(2, 0), fb=(-9, 0), lean=-5, arm_f=-100, arm_b=150, axe=-130, sw=0.4)
    if anim == 'guard': pass
    return biped(GW, GH, 52, 90, GOB, p, gob_weapon, None, gob_front if anim == 'guard' else gob_deco)

GOB['headfn'] = gob_head

# ============================================================ ROOT GOLEM
RW, RH = 148, 132
GOL = dict(leg=13, torso=22, head=9, arm=15, ar=5.2, lr=5.6, hipw=6, boot=3, foot=8, tw=13, skirt=6,
           skin='#d8d1bd', skin_d='#a8a08a', pant='#bfb8a2', boot_c='#8f8872', body='#cdc5ae', cloth='#4f7a45', headx=3, headh=0.9)
def gol_head(s, P, head, pose):
    hc = P(head)
    s.add(M(RW, RH).ell(hc, 9, 8), '#e0d9c5')
    s.add(M(RW, RH).poly([(hc[0] - 9, hc[1] - 2), (hc[0] - 4, hc[1] - 12), (hc[0] + 3, hc[1] - 15), (hc[0] + 9, hc[1] - 9), (hc[0] + 4, hc[1] - 3)]), '#a8a08a', band=1)
    s.px([(hc[0] - 6, hc[1] - 6), (hc[0] - 5, hc[1] - 5), (hc[0] - 5, hc[1] - 4), (hc[0] + 6, hc[1] - 7), (hc[0] + 7, hc[1] - 6)], '#6b6450')
    s.px([(hc[0] + 2, hc[1]), (hc[0] + 3, hc[1]), (hc[0] + 4, hc[1]), (hc[0] + 2, hc[1] + 1), (hc[0] + 3, hc[1] + 1)], '#ffe033')
    s.px([(hc[0] - 3, hc[1]), (hc[0] - 4, hc[1]), (hc[0] - 3, hc[1] + 1)], '#ffe033')
    s.px([(hc[0] + 1 + k, hc[1] + 5) for k in range(5)], '#3a2f20')
    s.px([(hc[0] + 2, hc[1] + 6), (hc[0] + 4, hc[1] + 6)], '#d8d1bd')
    for sgn, ox in ((1, 5), (-1, -6)):
        b0 = (hc[0] + ox, hc[1] - 9)
        t1 = tuple(V(b0, -90 - sgn * 28, 12)); t2 = tuple(V(t1, -90 - sgn * 8, 8))
        s.add(M(RW, RH).chain([b0, t1, t2], 1.9, 0.7), '#7a6b4d', band=1)
        s.add(M(RW, RH).cap(t1, tuple(V(t1, -90 - sgn * 62, 7)), 1.2, 0.5), '#7a6b4d', band=1, outline=False)
        s.add(M(RW, RH).ell(t2, 2.3, 1.5, 0.6), '#5fa04e', band=1, outline=False)
    for k, a in enumerate([-100, -75, -125]):
        base = (hc[0] - 1 + k * 2 - 2, hc[1] - 10)
        tip = V(base, a, 9 + k * 2)
        s.add(M(RW, RH).poly([(base[0] - 2, base[1]), tuple(tip), (base[0] + 2.5, base[1])]), '#ffe033', band=1)
def gol_back(s, P, hip, neck, head, pose):
    for k in range(4):
        o = np.array([-12 - k * 2.5, -6 + k * 5])
        s.add(M(RW, RH).chain([P(neck + o), P(neck + o + (-4 - k, 7)), P(neck + o + (-2, 15 + k * 2))], 2.0, 0.6), '#6f6247', band=1)
    s.add(M(RW, RH).ell(P(neck + (-8, 4)), 8, 6, 0.3), '#8f8872', band=1)
    s.add(M(RW, RH).ell(P(neck + (-9, 1)), 6, 2.6, 0.2), '#4f7a45', band=1, outline=False)
def gol_front(s, P, hip, neck, head, pose):
    cx = (hip + neck) / 2 + np.array([2, 0])
    s.add(M(RW, RH).poly([P(cx + (-11, -11)), P(cx + (11, -12)), P(cx + (10, 8)), P(cx + (0, 13)), P(cx + (-10, 8))]), '#9c9378', band=2)
    for k in range(4):
        y0 = -8 + k * 5
        s.add(M(RW, RH).line(P(cx + (-10, y0)), P(cx + (10, y0 + 1.5)), 0.55), '#6b6450', flat=True, outline=False)
    s.add(M(RW, RH).poly([P(cx + (-9, -4)), P(cx + (-2, -12)), P(cx + (7, -7)), P(cx + (5, 4)), P(cx + (-6, 8))]), '#ffcf1f', band=1)
    s.px([P(cx + (-2, -6)), P(cx + (-1, -5)), P(cx + (-1, -3))], '#fff6a8')
    for k in range(6):
        a = k / 6 * math.tau
        s.px([P(cx + (-1 + math.cos(a) * 9.5, -2 + math.sin(a) * 9.5))], '#ffe86a')
    s.add(M(RW, RH).chain([P(hip + (-12, 4)), P(hip + (-4, -8)), P(cx + (-8, -8)), P(neck + (-10, 3))], 1.6, 1.0), '#7a6b4d', band=1)
    s.add(M(RW, RH).chain([P(hip + (9, 5)), P(hip + (5, -5)), P(cx + (7, 2)), P(neck + (10, 4))], 1.3, 0.8), '#6f6247', band=1)
    s.add(M(RW, RH).ell(P(hip + (6, 3)), 7, 3), '#4f7a45', band=1)
    for sg in (-1, 1):
        sh = neck + np.array([sg * 12, 3])
        s.add(M(RW, RH).ell(P(sh), 7.5, 5.6, 0.3 * sg), '#b9b196', band=2)
        s.add(M(RW, RH).ell(P(sh + (0, -3)), 5.2, 2.2, 0.3 * sg), '#5f9a4b', band=1, outline=False)
        s.add(M(RW, RH).poly([P(sh + (sg * 1, -4)), P(sh + (sg * 4, -13)), P(sh + (sg * 6, -4))]), '#ffe033', band=1)
    s.add(M(RW, RH).line(P(hip + (-10, -2)), P(hip + (11, -2)), 1.6), '#5a4b32', flat=True, outline=False)
    s.px([P(hip + (k * 3 - 6, -2)) for k in range(5)], '#ffe033')
def gol_weapon(s, P, hand, pose):
    pass
def golem(anim, i, n):
    t = i / n * math.tau
    if anim == 'idle':
        p = dict(ff=(8, 0), fb=(-8, 0), dy=math.sin(t) * 0.9, arm_f=75, arm_b=100, bend=15, sw=t, lean=1)
    elif anim == 'move':
        p = walk_pose(t, 7, 4, 2.4); p['bend'] = 10
    elif anim == 'windup':
        p = dict(ff=(9, 0), fb=(-10, 0), crouch=3, lean=-3, arm_f=-120, bend=25, arm_b=-100, sw=0.2)
    elif anim == 'attack':
        p = [dict(ff=(11, 0), fb=(-10, 0), crouch=3, lean=2, arm_f=-40, bend=15, arm_b=-30, sw=0.6),
             dict(ff=(13, 0), fb=(-10, 0), crouch=5, lean=6, arm_f=55, bend=5, arm_b=60, sw=1.0),
             dict(ff=(13, 0), fb=(-10, 0), crouch=5, lean=6, arm_f=70, bend=5, arm_b=75, sw=1.2)][i % 3]
    elif anim == 'guard':
        p = dict(ff=(9, 0), fb=(-8, 0), crouch=2, lean=3, arm_f=-10, bend=-60, arm_b=-5, sw=0.4)
    else:
        p = dict(ff=(3, 0), fb=(-10, 0), lean=-5, arm_f=-90, arm_b=-70, sw=0.5)
    return biped(RW, RH, 74, 126, GOL, p, gol_weapon, gol_back, gol_front)

GOL['headfn'] = gol_head

# ============================================================ SERIGALA
WW, WH = 128, 80
def wolf(anim, i, n):
    s = Sprite(WW, WH)
    t = i / n * math.tau
    FXc, FYc = 64, 74
    body_y, stretch, crouch, jaw, tilt = -26, 0, 0, 0, 0
    f = lambda p, S, L: (-S * math.cos(p), -L * max(0, math.sin(p)))
    if anim == 'idle':
        body_y += math.sin(t) * 0.8; legs = [(-17, 0), (-10, 0), (14, 0), (20, 0)]; head_dy = math.sin(t + 1) * 0.8
        tail = math.sin(t) * 6
    elif anim == 'move':
        ph = t
        legs = [(-14 + f(ph, 11, 8)[0], f(ph, 11, 8)[1]), (-8 + f(ph + 0.6, 11, 8)[0], f(ph + 0.6, 11, 8)[1]),
                (17 + f(ph + math.pi, 12, 8)[0], f(ph + math.pi, 12, 8)[1]), (22 + f(ph + math.pi + 0.6, 12, 8)[0], f(ph + math.pi + 0.6, 12, 8)[1])]
        body_y += -abs(math.sin(ph)) * 3 - 1; head_dy = 0; tail = math.sin(t * 1) * 10 + 8; tilt = -2
    elif anim == 'windup':
        legs = [(-22, 0), (-14, 0), (10, 0), (18, 0)]; body_y += 5 + i; head_dy = 3; tail = 10; crouch = 1; jaw = 0
    elif anim == 'attack':
        legs = [[(-24, -6), (-16, -4), (18, -10), (26, -12)], [(-26, -10), (-18, -8), (20, -12), (28, -14)], [(-22, -4), (-14, -3), (22, -6), (28, -4)]][i % 3]
        body_y += [-9, -12, -4][i % 3]; head_dy = -1; tail = 14; jaw = 1; tilt = [-8, -2, 5][i % 3]
    else:
        legs = [(-18, 0), (-10, 0), (12, 0), (18, 0)]; body_y += 1; head_dy = 4; tail = -6; tilt = 6
    FUR, FUR_D, BELLY = '#3b4766', '#27304a', '#7186ad'
    hipx, shx = -17, 17
    hip = np.array([hipx, body_y + (tilt * 0.3)]); sh = np.array([shx, body_y - (tilt * 0.3)])
    P = lambda p: (FXc + p[0], FYc + p[1])
    # ekor
    tailp = [hip + (-6, -3), hip + (-16, -6 - tail * 0.3), hip + (-26, -3 - tail * 0.8), hip + (-34, 2 - tail)]
    s.add(M(WW, WH).chain([P(q) for q in tailp], 4.5, 1.2), FUR_D, band=2)
    def leg(top, foot, col, front):
        ft = np.array(foot, float)
        knee, ft2 = ik2(top, ft + (0, -2), 9, 10, -1 if front else 1)
        s.add(M(WW, WH).cap(P(top), P(knee), 4.4, 3.0).cap(P(knee), P(ft2), 2.8, 2.0), col, band=1)
        s.add(M(WW, WH).ell(P(ft2 + (2, 0.5)), 4, 2.4), col, band=1)
    leg(hip + (-2, 2), legs[0], FUR_D, False)
    leg(sh + (-2, 2), legs[2], FUR_D, True)
    # badan
    s.add(M(WW, WH).poly([P(hip + (-8, -9)), P(sh + (2, -11)), P(sh + (8, -4)), P(sh + (6, 6)), P(hip + (2, 8)), P(hip + (-9, 4))]), FUR, band=3)
    s.add(M(WW, WH).ell(P((hip + sh) / 2 + (2, 6)), 15, 4.5), BELLY, band=1, hi=False)
    # surai (duri) di punggung
    for k in range(7):
        bx = hip[0] - 4 + k * 5.5
        by = body_y - 10 + (k - 3) ** 2 * 0.12 - (tilt * 0.05) * k
        s.add(M(WW, WH).poly([P((bx, by)), P((bx + 6, by - 9 - 2 * math.sin(t + k) - (3 if anim == 'move' else 0))), P((bx + 7, by + 1))]), '#8da2cc', band=1)
    leg(hip + (4, 2), legs[1], FUR, False)
    leg(sh + (4, 2), legs[3], FUR, True)
    # kepala
    hd = sh + np.array([12, -7 + head_dy])
    nk = [P(sh + (4, -9)), P(sh + (12, -8 + head_dy)), P(hd + (3, 6)), P(sh + (6, 5))]
    s.add(M(WW, WH).poly(nk), FUR, band=2)
    s.add(M(WW, WH).ell(P(hd), 8, 6.6, 0.1), FUR, band=2)
    s.add(M(WW, WH).poly([P(hd + (5, -3)), P(hd + (17, 0 + jaw * -1)), P(hd + (16, 3)), P(hd + (5, 4))]), FUR, band=1)
    jawo = jaw * 5
    s.add(M(WW, WH).poly([P(hd + (4, 3)), P(hd + (15, 3 + jawo)), P(hd + (12, 6 + jawo)), P(hd + (2, 6))]), FUR_D, band=1)
    if jaw:
        s.add(M(WW, WH).poly([P(hd + (6, 3.5)), P(hd + (15, 3.5)), P(hd + (14, 3 + jawo)), P(hd + (6, 4 + jawo * 0.5))]), '#7a1f2b', flat=True, outline=False)
        s.px([P(hd + (14, 3.5)), P(hd + (11, 3.5)), P(hd + (8, 4))], '#ffffff')
    s.px([P(hd + (17, -0.5)), P(hd + (16, -0.5))], '#0b0d18')
    # telinga
    s.add(M(WW, WH).poly([P(hd + (-2, -5)), P(hd + (-4, -13)), P(hd + (3, -6))]), FUR_D, band=1)
    s.add(M(WW, WH).poly([P(hd + (1, -5)), P(hd + (1, -13)), P(hd + (6, -4))]), FUR, band=1)
    # mata menyala
    s.px([P(hd + (6, -2)), P(hd + (7, -2)), P(hd + (8, -2)), P(hd + (6, -1)), P(hd + (7, -1))], '#7dfff0')
    s.px([P(hd + (7, -2))], '#ffffff')
    for k in range(5):
        base = sh + np.array([3 + k * 1.6, 2 + k * 1.8])
        s.add(M(WW, WH).poly([P(base), P(base + (7 + k, 3 + k * 0.5)), P(base + (1, 6))]), '#4a5880', band=1, outline=False)
    for k in range(4):
        base = sh + np.array([-1 - k * 2.2, -9 + k * 0.4])
        s.add(M(WW, WH).poly([P(base), P(base + (-5, -4 - k * 0.5)), P(base + (-1, 2))]), '#27304a', band=1, outline=False)
    s.add(M(WW, WH).poly([P(hd + (6, -4)), P(hd + (16, -1.5)), P(hd + (14, 0.5)), P(hd + (6, 0))]), '#e9e3d0', band=1)
    s.px([P(hd + (9, -2.5)), P(hd + (12, -1.5))], '#8a8266')
    # bekas luka / rune di bahu
    s.px([P(sh + (-3, -4)), P(sh + (-2, -5)), P(sh + (-1, -6)), P(sh + (-3, -3))], '#7dfff0', 0.8)
    s.outline('#0b0d18', 1)
    return s.image()

# ============================================================ ARCHER (pemanah berkerudung)
AW, AH = 96, 84
ARC = dict(leg=9, torso=12.5, head=7.2, arm=8.5, ar=2.1, lr=2.3, hipw=2, boot=2, foot=4, tw=4.8, skirt=8,
           skin='#e2b68c', skin_d='#b98a64', pant='#5a4632', boot_c='#2f2318', body='#4e8c4a', cloth='#2f6a3a', headx=1)
def arc_head(s, P, head, pose):
    hc = P(head)
    s.add(M(AW, AH).poly([(hc[0] - 8, hc[1] + 4), (hc[0] - 9, hc[1] - 6), (hc[0] - 3, hc[1] - 12), (hc[0] + 3, hc[1] - 10), (hc[0] + 8, hc[1] - 4), (hc[0] + 6, hc[1] - 2), (hc[0], hc[1] - 3), (hc[0] - 3, hc[1] + 5)]), '#2a5a35', band=1)
    s.add(M(AW, AH).poly([(hc[0] - 8, hc[1] - 3), (hc[0] - 17, hc[1] + 2 + math.sin(pose.get('sw', 0)) * 1.5), (hc[0] - 8, hc[1] + 5)]), '#2a5a35', band=1)
    s.px([(hc[0] + 2, hc[1]), (hc[0] + 3, hc[1]), (hc[0] + 5, hc[1]), (hc[0] + 6, hc[1])], '#12201a')
    s.px([(hc[0] + 3, hc[1] - 1), (hc[0] + 6, hc[1] - 1)], '#ffe36a')
    s.px([(hc[0] + 2, hc[1] + 4), (hc[0] + 3, hc[1] + 4), (hc[0] + 4, hc[1] + 4)], '#6b3a2a')
def arc_weapon(s, P, hand, pose):
    h = np.array(hand); d = pose.get('draw', 0)
    top = h + np.array([3, -17]); bot = h + np.array([3, 17])
    s.add(M(AW, AH).chain([P(top), P(h + (7, -9)), P(h + (8, 0)), P(h + (7, 9)), P(bot)], 1.6, 1.6), '#8a5a2b', band=1)
    pull = h + np.array([-2 - d * 9, 0])
    s.add(M(AW, AH).line(P(top), P(pull), 0.7), '#efe9d2', flat=True, outline=False)
    s.add(M(AW, AH).line(P(pull), P(bot), 0.7), '#efe9d2', flat=True, outline=False)
    if pose.get('arrow', 0):
        s.add(M(AW, AH).line(P(pull), P(h + (15, 0)), 0.9), '#c9a36a', flat=True, outline=False)
        s.add(M(AW, AH).poly([P(h + (14, -2)), P(h + (20, 0)), P(h + (14, 2))]), '#d9dde3')
        s.px([P(pull + (1, -1)), P(pull + (1, 1))], '#e0463c')
    s.add(M(AW, AH).ell(P(h), 2.2), '#e2b68c', band=1)
def arc_back(s, P, hip, neck, head, pose):
    q = neck + np.array([-5, 4])
    s.add(M(AW, AH).poly([P(q + (-3, -2)), P(q + (2, -2)), P(q + (-3, 16)), P(q + (-8, 14))]), '#6b4a2d', band=1)
    for k in range(3):
        s.px([P(q + (-4 + k * 2.2, -3 - k % 2))], '#e0463c')
    s.add(M(AW, AH).poly([P(neck + (-3, 2)), P(neck + (-12, 12 + math.sin(pose.get('sw', 0)) * 1.5)), P(hip + (-6, 6)), P(hip + (1, 0))]), '#2a5a35', band=1)
def archer(anim, i, n):
    t = i / n * math.tau
    if anim == 'idle':
        p = dict(ff=(5, 0), fb=(-5, 0), dy=math.sin(t) * 0.8, arm_f=45, bend=20, arm_b=105, sw=t, lean=0.5)
    elif anim == 'move':
        p = walk_pose(t, 8, 6, 2); p['arm_f'] = 50; p['bend'] = 20
    elif anim == 'windup':
        p = dict(ff=(7, 0), fb=(-8, 0), crouch=1, lean=-1, arm_f=-2, bend=0, arm_b=100, sw=0.3, draw=1, arrow=1)
    elif anim == 'attack':
        p = [dict(ff=(7, 0), fb=(-8, 0), crouch=1, lean=-1, arm_f=-2, bend=0, sw=0.5, draw=1, arrow=1),
             dict(ff=(8, 0), fb=(-8, 0), crouch=1, lean=1.5, arm_f=-3, bend=0, sw=0.9, draw=0),
             dict(ff=(8, 0), fb=(-8, 0), lean=1, arm_f=25, bend=15, sw=1.3, draw=0)][i % 3]
    else:
        p = dict(ff=(2, 0), fb=(-8, 0), lean=-4, arm_f=-80, bend=20, arm_b=150, sw=0.5, crouch=1)
    return biped(AW, AH, 48, 78, ARC, p, arc_weapon, arc_back)
ARC['headfn'] = arc_head

# ============================================================ MAGE (penyihir berjubah, tongkat berorb)
MW, MH = 96, 96
MAG = dict(leg=8, torso=13, head=7.4, arm=8, ar=2.1, lr=2.3, hipw=2, boot=2, foot=4, tw=5.2, skirt=15,
           skin='#e6c2a0', skin_d='#bb9672', pant='#2e2350', boot_c='#1f1736', body='#7a46c8', cloth='#5530a0', headx=1)
def mag_head(s, P, head, pose):
    hc = P(head); sw = pose.get('sw', 0)
    s.add(M(MW, MH).poly([(hc[0] + 1, hc[1] + 4), (hc[0] + 7, hc[1] + 3), (hc[0] + 5, hc[1] + 12), (hc[0] + 2, hc[1] + 9)]), '#e8e4f0', band=1)
    s.px([(hc[0] + 2, hc[1]), (hc[0] + 3, hc[1]), (hc[0] + 5, hc[1]), (hc[0] + 6, hc[1])], '#7dfff0')
    s.add(M(MW, MH).poly([(hc[0] - 6, hc[1] - 7), (hc[0] + 6, hc[1] - 7), (hc[0] + 3, hc[1] - 16), (hc[0] - 4 - math.sin(sw) * 1.5, hc[1] - 25)]), '#5530a0', band=2)
    s.add(M(MW, MH).ell((hc[0] + 0.5, hc[1] - 7), 11, 2.6), '#4a2a8a', band=1)
    s.add(M(MW, MH).poly([(hc[0] - 6, hc[1] - 8), (hc[0] + 6, hc[1] - 8), (hc[0] + 6, hc[1] - 10), (hc[0] - 6, hc[1] - 10)]), '#f2c14e', flat=True, outline=False)
    s.px([(hc[0] + 1, hc[1] - 15)], '#fff3a0')
def mag_weapon(s, P, hand, pose):
    h = np.array(hand); a = pose.get('staff', -82)
    base = V(h, a + 180, 14); top = V(h, a, 20)
    s.add(M(MW, MH).cap(P(base), P(top), 1.4, 1.4), '#6a4528', band=1)
    orb = V(h, a, 25); r = 4.0 + pose.get('orb', 0)
    s.glow(P(orb), r * 2.6, '#8fe9ff', 0.6 + pose.get('orb', 0) * 0.1)
    for sd in (-1, 1):
        s.add(M(MW, MH).chain([P(top), P(top + V((0, 0), a + sd * 70, 4)), P(V(orb, a + sd * 90, r * 0.95))], 0.9, 0.6), '#8a5a2b', band=1, outline=False)
    s.add(M(MW, MH).ell(P(orb), r), '#8fe9ff', band=1)
    s.add(M(MW, MH).ell(P(orb + (-1, -1)), r * 0.45), '#e8ffff', flat=True, outline=False)
    s.add(M(MW, MH).ell(P(h), 2.3), '#e6c2a0', band=1)
def mage(anim, i, n):
    t = i / n * math.tau
    if anim == 'idle':
        p = dict(ff=(5, 0), fb=(-5, 0), dy=math.sin(t) * 0.8, arm_f=55, bend=10, arm_b=108, sw=t, staff=-84, orb=0.6 * math.sin(t), lean=0.3)
    elif anim == 'move':
        p = walk_pose(t, 7, 5, 1.8); p['arm_f'] = 55; p['bend'] = 10; p['staff'] = -80 + math.sin(t) * 4
    elif anim == 'windup':
        p = dict(ff=(6, 0), fb=(-7, 0), crouch=1, lean=-2, arm_f=-100, bend=15, arm_b=125, sw=0.3, staff=-160, orb=2.5)
    elif anim == 'attack':
        p = [dict(ff=(8, 0), fb=(-8, 0), crouch=1, lean=2, arm_f=-50, bend=15, sw=0.7, staff=-95, orb=3.0),
             dict(ff=(9, 0), fb=(-8, 0), crouch=2, lean=5, arm_f=-8, bend=5, sw=1.1, staff=-15, orb=3.6),
             dict(ff=(9, 0), fb=(-8, 0), crouch=2, lean=4, arm_f=5, bend=5, sw=1.5, staff=0, orb=1.5)][i % 3]
    else:
        p = dict(ff=(2, 0), fb=(-8, 0), lean=-5, arm_f=-95, bend=20, arm_b=150, sw=0.4, staff=-130, orb=0, crouch=1)
    return biped(MW, MH, 48, 88, MAG, p, mag_weapon, None)
MAG['headfn'] = mag_head

# ============================================================ BUILD
SPEC = {
    'slime':      dict(fn=slime,  cell=(SW, SH), foot=(SW // 2, SH - 5), anims=dict(idle=4, move=6, windup=2, attack=3, hurt=1)),
    'mask_imp':   dict(fn=imp,    cell=(IW, IH), foot=(44, 74), anims=dict(idle=4, move=6, windup=1, attack=3, hurt=1)),
    'goblin':     dict(fn=gob,    cell=(GW, GH), foot=(52, 90), anims=dict(idle=4, move=6, windup=1, attack=3, guard=1, hurt=1)),
    'root_golem': dict(fn=golem,  cell=(RW, RH), foot=(74, 126), anims=dict(idle=4, move=6, windup=1, attack=3, guard=1, hurt=1)),
    'wolf':       dict(fn=wolf,   cell=(WW, WH), foot=(64, 74), anims=dict(idle=4, move=6, windup=2, attack=3, hurt=1)),
    'archer':     dict(fn=archer, cell=(AW, AH), foot=(48, 78), anims=dict(idle=4, move=6, windup=1, attack=3, hurt=1)),
    'mage':       dict(fn=mage,   cell=(MW, MH), foot=(48, 88), anims=dict(idle=4, move=6, windup=1, attack=3, hurt=1)),
}
# gaya per tema: (hue, sat, val)
VARIANTS = {'forest': None, 'crystal': {'slime': (60, 1.0, 1.0), 'mask_imp': (200, 0.9, 0.95), 'goblin': (115, 0.8, 1.0), 'root_golem': (170, 0.8, 1.0), 'wolf': (40, 0.9, 1.05), 'archer': (100, 0.8, 1.0), 'mage': (320, 0.7, 1.0)},
            'corrupt': {'slime': (150, 1.0, 0.85), 'mask_imp': (290, 0.9, 0.85), 'goblin': (235, 0.55, 0.85), 'root_golem': (255, 0.6, 0.8), 'wolf': (270, 1.0, 0.9), 'archer': (170, 0.7, 0.85), 'mage': (20, 0.9, 0.8)}}

def build_all():
    res = {}
    for k, sp in SPEC.items():
        res[k] = {a: [sp['fn'](a, i, n) for i in range(n)] for a, n in sp['anims'].items()}
    return res

if __name__ == '__main__':
    r = build_all()
    rows = []
    for k, anims in r.items():
        row = strip([f for a in anims.values() for f in a])
        rows.append(row)
    W = max(x.width for x in rows); H = sum(x.height for x in rows)
    sh = Image.new('RGBA', (W, H), (46, 62, 78, 255)); y = 0
    for x in rows:
        sh.alpha_composite(x, (0, y)); y += x.height
    sh = sh.resize((int(W * 1.5), int(H * 1.5)), Image.NEAREST); sh.save('/tmp/enemy_preview.png'); print(sh.size)
