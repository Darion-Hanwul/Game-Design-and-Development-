import math, random, numpy as np
from PIL import Image
from artlib import *

def V(a, deg, r):
    t = math.radians(deg)
    return np.array([a[0] + math.cos(t) * r, a[1] + math.sin(t) * r])

def bez(p0, p1, p2, p3, n=14):
    out = []
    for i in range(n + 1):
        t = i / n; u = 1 - t
        out.append((u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                    u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]))
    return out

# ================================================================ PALE WARDEN (gambar 2) — menghadap KIRI
W1, H1 = 520, 400
FOOT1 = (300, 380)  # titik pijakan di kanvas
SK = '#4a3f5e'   # kulit ungu-abu
def warden_parts():
    parts = {}
    rnd = random.Random(7)
    # ---------- badan: punggung melengkung, tulang rusuk, kepala bertanduk, kaki belakang
    s = Sprite(W1, H1)
    # kaki belakang (digitigrade) kanan
    hip = (345, 215)
    knee = (296, 292); heel = (376, 338); toe = (330, 376)
    s.add(Mask(W1, H1).chain([hip, (330, 255), knee], 22, 13), '#352d46', band=4)
    s.add(Mask(W1, H1).chain([knee, (336, 316), heel], 15, 9), '#352d46', band=3)
    s.add(Mask(W1, H1).chain([heel, (356, 362), toe], 10, 7), '#352d46', band=2)
    # cakar kaki
    for k in range(3):
        a = 200 + k * 14
        s.add(Mask(W1, H1).poly([tuple(V(toe, 180 + k * 10 - 10, 2)), tuple(V(toe, a, 22)), tuple(V(toe, a + 40, 8))]), '#d8d2e6', band=1)
    # taji tumit
    s.add(Mask(W1, H1).poly([(372, 336), (404, 352), (374, 352)]), '#cfd6e8', band=1)
    # tubuh utama
    spine = bez((190, 168), (240, 130), (320, 128), (385, 190), 18)
    belly = bez((215, 215), (260, 262), (330, 262), (368, 238), 18)
    body = [tuple(p) for p in spine] + [tuple(p) for p in reversed(belly)]
    s.add(Mask(W1, H1).poly(body), SK, band=6)
    # pinggul
    s.add(Mask(W1, H1).ell((350, 205), 42, 40), SK, band=5)
    s.add(Mask(W1, H1).ell((230, 190), 52, 44, -0.3), SK, band=5)
    # tulang rusuk menonjol
    for k in range(7):
        x0 = 232 + k * 17
        y0 = 168 + abs(k - 3) * -1.5
        s.add(Mask(W1, H1).chain(bez((x0, y0), (x0 - 12, y0 + 22), (x0 - 9, y0 + 44), (x0 + 8, y0 + 56), 8), 3.4, 1.4), '#8b7da3', band=1, hi=True)
    # tulang belakang
    for k in range(5):
        p = spine[3 + k * 3 if 3 + k * 3 < len(spine) else -1]
        s.add(Mask(W1, H1).poly([(p[0] - 6, p[1] + 4), (p[0] + 3, p[1] - 24 - (k % 2) * 6), (p[0] + 12, p[1] + 5)]), '#cfc6dd', band=1)
    # ekor tipis
    s.add(Mask(W1, H1).chain(bez((392, 200), (440, 220), (470, 290), (452, 345), 12), 7, 1.4), '#352d46', band=2)
    # leher & kepala (menunduk ke kiri-bawah)
    neck = bez((205, 160), (170, 175), (150, 205), (128, 232), 12)
    s.add(Mask(W1, H1).chain(neck, 30, 17), SK, band=5)
    hd = (112, 246)
    # rahang atas / moncong
    s.add(Mask(W1, H1).poly([(hd[0] + 26, hd[1] - 22), (hd[0] - 26, hd[1] - 20), (hd[0] - 64, hd[1] + 22), (hd[0] - 48, hd[1] + 28), (hd[0] - 8, hd[1] + 22), (hd[0] + 30, hd[1] + 12)]), '#5a4e70', band=4)
    # rahang bawah terbuka
    s.add(Mask(W1, H1).poly([(hd[0] - 44, hd[1] + 28), (hd[0] - 30, hd[1] + 50), (hd[0] + 2, hd[1] + 44), (hd[0] + 22, hd[1] + 24)]), '#352d46', band=3)
    # gigi
    for k in range(6):
        gx = hd[0] - 44 + k * 11
        s.add(Mask(W1, H1).poly([(gx, hd[1] + 24), (gx + 4, hd[1] + 38), (gx + 8, hd[1] + 25)]), '#f0ecf6', band=1)
    # mulut gelap
    s.add(Mask(W1, H1).poly([(hd[0] - 42, hd[1] + 27), (hd[0] - 8, hd[1] + 24), (hd[0] + 2, hd[1] + 38), (hd[0] - 28, hd[1] + 44)]), '#1a0f22', flat=True, outline=False)
    # tanduk melengkung ke belakang
    s.add(Mask(W1, H1).chain(bez((hd[0] + 8, hd[1] - 20), (hd[0] + 12, hd[1] - 58), (hd[0] + 44, hd[1] - 84), (hd[0] + 78, hd[1] - 80), 12), 9, 2), '#c9c1d6', band=2)
    s.add(Mask(W1, H1).chain(bez((hd[0] - 12, hd[1] - 20), (hd[0] - 22, hd[1] - 48), (hd[0] - 12, hd[1] - 72), (hd[0] + 10, hd[1] - 88), 10), 7, 1.5), '#b2aac4', band=2)
    # mata menyala + luka
    s.add(Mask(W1, H1).ell((hd[0] - 22, hd[1] - 4), 9, 5, 0.5), '#1a0f22', flat=True, outline=False)
    s.glow((hd[0] - 22, hd[1] - 4), 22, '#ff3b4f', 0.55)
    s.px([(hd[0] - 25 + i, hd[1] - 6 + j) for i in range(5) for j in range(3)], '#ffe9ee')
    s.px([(hd[0] - 23 + i, hd[1] - 5) for i in range(2)], '#ff2a44')
    # lubang hidung & garis wajah
    s.px([(hd[0] - 58, hd[1] + 14), (hd[0] - 57, hd[1] + 14)], '#1a0f22')
    s.add(Mask(W1, H1).line((hd[0] - 6, hd[1] - 14), (hd[0] - 44, hd[1] + 14), 2), '#2a2038', flat=True, outline=False)
    # kerangka bahu menonjol
    s.add(Mask(W1, H1).ell((200, 172), 30, 24, -0.4), '#5a4e70', band=4)
    s.outline('#0a0712', 2)
    parts['body'] = s.image()

    # ---------- surai putih panjang (bagian terpisah, berayun)
    m = Sprite(W1, H1)
    org = (165, 150)
    strands = []
    for k in range(46):
        a = rnd.uniform(-170, -20)
        L = rnd.uniform(150, 300)
        p0 = (org[0] + rnd.uniform(-34, 36), org[1] + rnd.uniform(-6, 24))
        ang = a
        c1 = V(p0, -150 + rnd.uniform(-30, 30), L * 0.35)
        c2 = V(p0, -110 + rnd.uniform(-40, 30), L * 0.7)
        end = V(p0, -45 + rnd.uniform(-25, 38), L * 0.95)
        end = (end[0] + 40, end[1] + rnd.uniform(-10, 60))
        strands.append((p0, c1, c2, end, rnd.uniform(9, 17)))
    # urutkan agar yang belakang lebih gelap
    cols = ['#8a90a3', '#aab1c4', '#c9cfdd', '#e7eaf3']
    for idx, (p0, c1, c2, end, w) in enumerate(strands):
        col = cols[idx % 4]
        pts = bez(p0, c1, c2, end, 14)
        m.add(Mask(W1, H1).chain(pts, w, 1.6), col, band=3, outline=False, hi=(idx % 3 == 0))
    m.outline('#1b1d2b', 1)
    parts['mane'] = m.image()

    # ---------- lengan depan (2): panjang, kurus, cakar menyentuh tanah. Pivot = bahu.
    for name, shoulder, elbow, hand in (('arm_a', (60, 40), (28, 120), (70, 235)), ('arm_b', (60, 40), (4, 110), (24, 225))):
        a = Sprite(120, 260)
        col = '#3f3552' if name == 'arm_a' else '#2e2640'
        a.add(Mask(120, 260).chain([shoulder, ((shoulder[0] + elbow[0]) / 2 - 8, 75), elbow], 17, 8), col, band=3)
        a.add(Mask(120, 260).chain([elbow, ((elbow[0] + hand[0]) / 2 + 14, 175), (hand[0], hand[1] - 22)], 8, 5), col, band=3)
        # sendi siku bertulang
        a.add(Mask(120, 260).poly([(elbow[0] - 6, elbow[1] - 4), (elbow[0] - 24, elbow[1] + 12), (elbow[0] - 3, elbow[1] + 16)]), '#cfc6dd', band=1)
        # tangan + jari panjang + cakar
        a.add(Mask(120, 260).ell((hand[0], hand[1] - 16), 9, 12), col, band=2)
        for f in range(4):
            fa = 95 + f * 15 - 20
            base = (hand[0] - 8 + f * 5, hand[1] - 12)
            tip = (hand[0] - 14 + f * 7, hand[1] + 2 + (f % 2) * 3)
            a.add(Mask(120, 260).chain([base, ((base[0] + tip[0]) / 2 - 2, (base[1] + tip[1]) / 2), tip], 3.2, 1.6), col, band=1)
            a.add(Mask(120, 260).poly([(tip[0] - 2, tip[1] - 2), (tip[0] - 1 + (f - 2) * 2, tip[1] + 14), (tip[0] + 3, tip[1] - 2)]), '#e6e1f0', band=1)
        a.outline('#0a0712', 2)
        parts[name] = a.image()
    return parts

# anchor info Warden (koordinat kanvas body): kaki di (FOOT1). Bahu di body canvas ≈ (200,175).
WARDEN_ARM_PIVOT = (60, 40)     # pivot di dalam gambar lengan
WARDEN_SHOULDER = (200, 172)    # posisi bahu pada kanvas body

# ================================================================ VOID COLOSSUS (gambar 3) — menghadap KIRI
W2, H2 = 640, 520
FOOT2 = (350, 505)
def colossus_parts():
    parts = {}
    rnd = random.Random(11)
    VI, VD = '#352a63', '#1d1640'
    s = Sprite(W2, H2)
    # kaki belakang melengkung seperti tiang tentakel
    s.add(Mask(W2, H2).chain(bez((420, 250), (500, 300), (540, 420), (470, 500), 16), 40, 12), '#2b2150', band=5)
    s.add(Mask(W2, H2).chain(bez((380, 260), (440, 360), (400, 440), (380, 505), 16), 34, 10), VI, band=5)
    # tubuh miring besar (tulang rusuk karapas)
    spine = bez((190, 170), (260, 70), (400, 80), (480, 200), 20)
    under = bez((210, 270), (270, 340), (380, 330), (440, 260), 20)
    s.add(Mask(W2, H2).poly([tuple(p) for p in spine] + [tuple(p) for p in reversed(under)]), VI, band=8)
    s.add(Mask(W2, H2).ell((330, 205), 130, 92, -0.1), VI, band=8)
    # karapas berusuk
    for k in range(8):
        x0 = 230 + k * 24
        s.add(Mask(W2, H2).chain(bez((x0, 130 + abs(k - 4) * 3), (x0 + 14, 170), (x0 + 6, 220), (x0 - 18, 262), 10), 7, 2.2), '#6a58b0', band=1, hi=True)
    for k in range(9):
        p = spine[2 + k * 2 if 2 + k * 2 < len(spine) else -1]
        s.add(Mask(W2, H2).poly([(p[0] - 6, p[1] + 4), (p[0] + 3, p[1] - 26 - (k % 2) * 8), (p[0] + 12, p[1] + 5)]), '#8a78cf', band=1)
    # perut gelap berongga
    s.add(Mask(W2, H2).ell((350, 250), 60, 34), '#120d2b', flat=True, outline=False)
    # leher panjang menunduk ke kiri
    neck = bez((215, 180), (160, 210), (130, 270), (110, 330), 12)
    s.add(Mask(W2, H2).chain(neck, 40, 24), VI, band=5)
    hd = (96, 350)
    s.add(Mask(W2, H2).ell(hd, 40, 34, 0.2), '#3d3070', band=4)
    s.add(Mask(W2, H2).poly([(hd[0] - 22, hd[1] + 18), (hd[0] - 52, hd[1] + 46), (hd[0] - 10, hd[1] + 52), (hd[0] + 20, hd[1] + 30)]), VD, band=2)
    # gigi taring
    for k in range(5):
        gx = hd[0] - 44 + k * 11
        s.add(Mask(W2, H2).poly([(gx, hd[1] + 40), (gx + 3, hd[1] + 54), (gx + 7, hd[1] + 40)]), '#e8e2f6', band=1)
    s.add(Mask(W2, H2).poly([(hd[0] - 30, hd[1] - 22), (hd[0] - 46, hd[1] - 66), (hd[0] - 18, hd[1] - 30)]), '#a89ae0', band=1)
    s.add(Mask(W2, H2).poly([(hd[0] + 6, hd[1] - 30), (hd[0] + 10, hd[1] - 80), (hd[0] + 26, hd[1] - 28)]), '#a89ae0', band=1)
    # mata merah
    s.glow((hd[0] - 18, hd[1] - 2), 26, '#ff2a3c', 0.6)
    s.px([(hd[0] - 22 + i, hd[1] - 4 + j) for i in range(7) for j in range(3)], '#ff3b4a')
    s.px([(hd[0] - 20 + i, hd[1] - 3) for i in range(3)], '#ffffff')
    s.px([(hd[0] + 8 + i, hd[1] - 6 + j) for i in range(5) for j in range(2)], '#ff3b4a')
    # rambut/tentakel menjuntai dari kepala
    for k in range(26):
        p0 = (hd[0] + rnd.uniform(-8, 40), hd[1] - rnd.uniform(20, 36))
        L = rnd.uniform(90, 200)
        pts = bez(p0, (p0[0] + 40, p0[1] - 30), (p0[0] + 80 + rnd.uniform(0, 50), p0[1] + 40), (p0[0] + 60 + rnd.uniform(-20, 70), p0[1] + L), 14)
        s.add(Mask(W2, H2).chain(pts, rnd.uniform(6, 10), 1.2), '#241b4d' if k % 2 else '#3a2d78', band=1, outline=False)
    s.outline('#06040f', 2)
    parts['body'] = s.image()
    # lengan raksasa (pivot di bahu); menjulur ke bawah-kiri, ujung jari bercakar
    for name, col in (('arm_a', '#3a2e72'), ('arm_b', '#251c52')):
        a = Sprite(200, 360)
        sh = (110, 40); el = (50, 170); hd2 = (90, 330)
        a.add(Mask(200, 360).chain(bez(sh, (70, 90), (30, 130), el, 12), 21, 10), col, band=4)
        a.add(Mask(200, 360).chain(bez(el, (40, 220), (80, 270), (hd2[0], hd2[1] - 30), 12), 10, 6), col, band=3)
        for f in range(5):
            base = (hd2[0] - 12 + f * 6, hd2[1] - 22)
            tip = (hd2[0] - 28 + f * 12, hd2[1] + 8 + (f % 2) * 6)
            a.add(Mask(200, 360).chain([base, ((base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2 - 4), tip], 4.5, 1.8), col, band=1)
            a.add(Mask(200, 360).poly([(tip[0] - 2.5, tip[1] - 3), (tip[0] + (f - 2) * 2, tip[1] + 18), (tip[0] + 4, tip[1] - 3)]), '#e6defb', band=1)
        a.add(Mask(200, 360).poly([(el[0] + 4, el[1] - 4), (el[0] - 30, el[1] + 16), (el[0] - 4, el[1] + 22)]), '#9d8cdf', band=1)
        a.outline('#06040f', 2)
        parts[name] = a.image()
    return parts
COLOSSUS_ARM_PIVOT = (110, 40)
COLOSSUS_SHOULDER = (230, 190)

# ================================================================ HOLLOW KING (hidden) — menghadap KIRI
W3, H3 = 300, 380
FOOT3 = (150, 360)
def king_parts():
    parts = {}
    s = Sprite(W3, H3)
    # jubah compang-camping melayang
    robe = [(110, 120), (190, 120), (222, 210), (240, 330), (214, 352), (196, 326), (176, 358), (156, 328), (138, 362), (118, 330), (98, 356), (84, 322), (60, 340), (74, 215)]
    s.add(Mask(W3, H3).poly(robe), '#2b2f4f', band=6)
    s.add(Mask(W3, H3).poly([(126, 130), (170, 130), (180, 260), (172, 340), (150, 322), (130, 346), (122, 260)]), '#3c4474', band=3)
    # jubah dalam bercahaya
    s.add(Mask(W3, H3).poly([(138, 150), (162, 150), (168, 300), (150, 316), (132, 300)]), '#0d0f1e', flat=True, outline=False)
    s.glow((150, 220), 70, '#58f0e0', 0.18)
    # tulang rusuk melayang di dalam
    for k in range(5):
        s.add(Mask(W3, H3).chain([(140, 160 + k * 16), (150, 165 + k * 16), (160, 160 + k * 16)], 2.0, 2.0), '#bff7f0', band=1, outline=False)
    # bahu & jubah atas berbulu
    s.add(Mask(W3, H3).ell((150, 128), 58, 26), '#3a3f6c', band=4)
    s.add(Mask(W3, H3).ell((150, 120), 48, 18), '#50579a', band=2)
    # kepala tengkorak bertudung
    s.add(Mask(W3, H3).poly([(112, 120), (120, 62), (150, 44), (182, 62), (190, 120), (168, 106), (132, 106)]), '#232744', band=4)
    s.add(Mask(W3, H3).ell((145, 88), 26, 28), '#e9efe9', band=3)
    s.add(Mask(W3, H3).poly([(126, 100), (144, 104), (140, 126), (124, 116)]), '#cfd7d2', band=1)
    s.add(Mask(W3, H3).ell((136, 86), 7, 9), '#080a14', flat=True, outline=False)
    s.add(Mask(W3, H3).ell((158, 88), 7, 9), '#080a14', flat=True, outline=False)
    s.glow((136, 86), 18, '#52fff0', 0.7); s.glow((158, 88), 18, '#52fff0', 0.7)
    s.px([(135 + i, 85 + j) for i in range(3) for j in range(3)], '#e8fffd')
    s.px([(157 + i, 87 + j) for i in range(3) for j in range(3)], '#e8fffd')
    for k in range(4):
        s.px([(130 + k * 5 + i, 106 + j) for i in range(3) for j in range(6)], '#10131f')
    # mahkota ranting tanduk
    for ang, L in ((-95, 70), (-125, 76), (-65, 74), (-150, 56), (-35, 54)):
        pts = [V((150, 60), ang, 0), V((150, 60), ang + 6, L * 0.55), V((150, 60), ang - 8, L)]
        s.add(Mask(W3, H3).chain([tuple(p) for p in pts], 5.5, 1.2), '#9fb6a0', band=1)
        br = V(pts[1], ang - 40, 24)
        s.add(Mask(W3, H3).chain([tuple(pts[1]), tuple(br)], 3.2, 0.8), '#9fb6a0', band=1)
    s.glow((150, 40), 34, '#52fff0', 0.25)
    # tangan kiri kerangka
    s.add(Mask(W3, H3).chain([(112, 150), (80, 200), (66, 240)], 7, 4), '#d9e3dd', band=1)
    for f in range(4):
        s.add(Mask(W3, H3).chain([(66, 240), (58 + f * 5, 252), (56 + f * 5, 262)], 2.2, 1.0), '#d9e3dd', band=1)
    s.outline('#05060d', 2)
    parts['body'] = s.image()
    # pedang raksasa (pivot di gagang) — menunjuk ke atas pada gambar; pivot di (50, 270)
    sw = Sprite(100, 360)
    sw.add(Mask(100, 360).poly([(40, 20), (60, 20), (68, 250), (50, 270), (32, 250)]), '#bfe9ee', band=4)
    sw.add(Mask(100, 360).poly([(48, 24), (53, 24), (54, 250), (50, 262), (46, 250)]), '#f4ffff', flat=True, outline=False)
    sw.add(Mask(100, 360).poly([(40, 20), (50, 0), (60, 20)]), '#e6fbff', band=1)
    sw.add(Mask(100, 360).cap((20, 272), (80, 272), 5, 5), '#7a6d3a', band=2)
    sw.add(Mask(100, 360).cap((50, 276), (50, 330), 5, 5), '#3a2a45', band=2)
    sw.add(Mask(100, 360).ell((50, 336), 9, 9), '#7a6d3a', band=2)
    sw.add(Mask(100, 360).ell((50, 272), 6, 6), '#52fff0', band=1)
    sw.add(Mask(100, 360).ell((50, 282), 8, 9), '#d9e3dd', band=1)
    sw.glow((50, 140), 90, '#52fff0', 0.22)
    sw.outline('#05060d', 2)
    parts['sword'] = sw.image()
    return parts
KING_SWORD_PIVOT = (50, 285)

if __name__ == '__main__':
    import os
    w = warden_parts(); c = colossus_parts(); k = king_parts()
    bg = (52, 68, 92, 255)
    def sheet(d, fn, scale=1):
        ims = list(d.values())
        W = sum(i.width for i in ims); H = max(i.height for i in ims)
        sh = Image.new('RGBA', (W, H), bg); x = 0
        for i in ims:
            sh.alpha_composite(i, (x, 0)); x += i.width
        if scale != 1: sh = sh.resize((int(W * scale), int(H * scale)), Image.NEAREST)
        sh.save(fn); print(fn, sh.size)
    sheet(w, '/tmp/warden.png'); sheet(c, '/tmp/colossus.png'); sheet(k, '/tmp/king.png')
    # preview combined warden
    comp = Image.new('RGBA', (900, 500), bg)
    comp.alpha_composite(w['mane'], (200, 20)); comp.alpha_composite(w['body'], (200, 20))
    ax = 200 + WARDEN_SHOULDER[0] - WARDEN_ARM_PIVOT[0]; ay = 20 + WARDEN_SHOULDER[1] - WARDEN_ARM_PIVOT[1]
    comp.alpha_composite(w['arm_b'], (ax - 20, ay)); comp.alpha_composite(w['arm_a'], (ax, ay))
    comp.save('/tmp/warden_comp.png')
    comp = Image.new('RGBA', (900, 600), bg)
    comp.alpha_composite(c['body'], (100, 20))
    ax = 100 + COLOSSUS_SHOULDER[0] - COLOSSUS_ARM_PIVOT[0]; ay = 20 + COLOSSUS_SHOULDER[1] - COLOSSUS_ARM_PIVOT[1]
    comp.alpha_composite(c['arm_b'], (ax - 20, ay)); comp.alpha_composite(c['arm_a'], (ax, ay))
    comp.save('/tmp/colossus_comp.png')
