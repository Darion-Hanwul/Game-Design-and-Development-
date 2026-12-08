"""Aset MENU UTAMA sinematik (gaya Ghost of Tsushima): katana tertancap di hamparan rumput saat senja.

Menghasilkan (assets/menu/): sky.png, mountains.png, hills.png, grass_far.png, grass_mid.png, grass_near.png,
sword.png, mound.png, plus scripts/menu_art_data.gd (koordinat jangkar untuk menu.gd).
Jalankan: python3 tools/art_menu.py
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = os.path.join(ROOT, 'assets', 'menu')
K = 2          # piksel tekstur per piksel logika
AA = 2         # supersample tambahan untuk gambar vektor


def hexc(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def fbm(w, h, seed, octaves=5, base=4, persist=0.5, sx=1.0, sy=1.0):
    rng = np.random.RandomState(seed)
    acc = np.zeros((h, w), np.float32)
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        gw = max(2, int(base * (2 ** o) * sx)); gh = max(2, int(base * (2 ** o) * sy))
        g = rng.rand(gh, gw).astype(np.float32)
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        acc += np.asarray(im, np.float32) / 255.0 * amp
        tot += amp
        amp *= persist
    return acc / tot


def gradient(stops, t):
    """stops: [(pos, '#hex'), ...]; t: array 0..1 -> array (...,3)"""
    out = np.zeros(t.shape + (3,), np.float32)
    ps = [p for p, _ in stops]
    cs = [hexc(c) for _, c in stops]
    for ch in range(3):
        out[..., ch] = np.interp(t, ps, [c[ch] for c in cs])
    return out


# ================================================================== LANGIT
def make_sky():
    W, H = 1700, 960
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
    x = np.linspace(0, 1, W, dtype=np.float32)[None, :] * np.ones((H, 1), np.float32)
    col = gradient([(0.0, '#1c2447'), (0.30, '#46416b'), (0.46, '#8a5f84'), (0.56, '#d98e7a'), (0.63, '#f6b46c'), (0.70, '#ffd9a0'), (1.0, '#f3c88e')], y)
    # cahaya matahari rendah di kanan
    sx, sy = 0.76, 0.60
    d = np.sqrt(((x - sx) * 1.35) ** 2 + ((y - sy) * 1.7) ** 2)
    glow = np.clip(1 - d / 0.55, 0, 1) ** 2
    col = col + (hexc('#ffcf8a') - col) * (glow[..., None] * 0.65)
    # awan memanjang, bagian bawah diterangi
    n = fbm(W, H, 11, octaves=6, base=3, persist=0.55, sx=1.0, sy=2.6)
    n2 = fbm(W, H, 12, octaves=6, base=3, persist=0.55, sx=1.0, sy=2.6)
    cover = smooth(0.50, 0.70, n) * smooth(0.06, 0.22, y) * (1 - smooth(0.52, 0.66, y))
    shifted = np.roll(n, -14, axis=0)
    lit = np.clip((n - shifted) * 7.0 + 0.45 + glow * 0.6, 0, 1)
    ccol = lerp(hexc('#53456f')[None, None, :], hexc('#ffc58c')[None, None, :], lit[..., None])
    col = lerp(col, ccol, (cover * 0.85)[..., None])
    # awan tipis tinggi
    cirr = smooth(0.55, 0.8, n2) * smooth(0.0, 0.1, y) * (1 - smooth(0.25, 0.45, y)) * 0.35
    col = lerp(col, hexc('#c9a3b8')[None, None, :], cirr[..., None])
    # kabut hangat di dekat cakrawala
    haze = np.exp(-((y - 0.64) / 0.07) ** 2) * 0.55
    col = lerp(col, hexc('#ffe2b0')[None, None, :], haze[..., None])
    img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), 'RGB')
    img.save(os.path.join(OUT, 'sky.png'))
    return (W, H)


# ================================================================== GUNUNG & BUKIT
def ridge(w, seed, base, amp, rough=1.0):
    rng = np.random.RandomState(seed)
    xs = np.arange(w, dtype=np.float32)
    y = np.zeros(w, np.float32)
    for o, (wl, a) in enumerate([(520, 1.0), (240, 0.55), (110, 0.28), (50, 0.12), (22, 0.05)]):
        n = int(w / wl) + 3
        pts = rng.rand(n).astype(np.float32)
        x0 = np.arange(n) * wl
        y += np.interp(xs, x0, pts) * a * rough
    y = y / y.max()
    return base - y * amp


def make_mountains():
    W, H = 1800, 360
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    layers = [(21, 250, 190, '#7d6a93', 0.0), (22, 290, 120, '#6a5f86', 0.0)]
    for seed, base, amp, c, _ in layers:
        r = ridge(W, seed, base, amp, 1.0)
        pts = [(0, H)] + [(x, float(r[x])) for x in range(W)] + [(W, H)]
        d.polygon(pts, fill=tuple(hexc(c).astype(int).tolist()) + (255,))
    a = np.array(img).astype(np.float32)
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    a[..., :3] = lerp(a[..., :3], hexc('#c493a6')[None, None, :], 0.30)
    haze = smooth(0.10, 1.0, yy) * 0.85
    a[..., :3] = lerp(a[..., :3], hexc('#f2b48f')[None, None, :], haze[..., None])
    # puncak kena cahaya
    Image.fromarray(a.astype(np.uint8), 'RGBA').filter(ImageFilter.GaussianBlur(0.8)).save(os.path.join(OUT, 'mountains.png'))


def make_hills():
    W, H = 1800, 300
    rng = random.Random(33)
    img = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # bukit tengah
    r = ridge(W, 41, 150, 70, 0.9)
    pts = [(0, H * 2)] + [(x * 2, float(r[x]) * 2) for x in range(W)] + [(W * 2, H * 2)]
    d.polygon(pts, fill=(88, 92, 86, 255))
    # barisan pohon di punggung bukit
    for x in range(0, W, 7):
        if rng.random() < 0.8:
            yy = float(r[x]) * 2
            h = rng.uniform(10, 26) * 2
            w = rng.uniform(7, 14) * 2
            col = (62 + rng.randint(-6, 6), 70 + rng.randint(-6, 6), 62 + rng.randint(-6, 6), 255)
            d.ellipse([x * 2 - w / 2, yy - h * 0.7, x * 2 + w / 2, yy + h * 0.5], fill=col)
    # pohon tunggal besar di kanan (siluet)
    tx, ty = 1380 * 2, float(r[1380]) * 2
    for i in range(14):
        ox = rng.uniform(-60, 60); oy = rng.uniform(-70, -10)
        rr = rng.uniform(26, 48)
        d.ellipse([tx + ox - rr, ty + oy * 2 - rr, tx + ox + rr, ty + oy * 2 + rr * 0.8], fill=(54, 60, 56, 255))
    d.rectangle([tx - 6, ty - 40, tx + 6, ty + 20], fill=(46, 44, 44, 255))
    img = img.resize((W, H), Image.LANCZOS)
    a = np.array(img).astype(np.float32)
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    haze = (1 - smooth(0.0, 1.0, yy)) * 0.0 + 0.55 - smooth(0.2, 1.0, yy) * 0.35
    a[..., :3] = lerp(a[..., :3], hexc('#eaa684')[None, None, :], haze[..., None])
    Image.fromarray(a.astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'hills.png'))


# ================================================================== RUMPUT
def draw_blades(W, H, n, hrange, wrange, palette, seed, lean=-0.22, lean_var=0.16, curve=0.30,
                ytop=0.0, ybot=None, plumes=0, flowers=0, tilt_jitter=0.2):
    """Kanvas logis WxH (piksel akhir = K*). Dasar bilah tersebar di y ∈ [ytop, ybot]; diurutkan belakang->depan."""
    ybot = H if ybot is None else ybot
    S = K * AA
    img = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    base_c, tip_c, hi_c = palette['base'], palette['tip'], palette['hi']
    blades = []
    for i in range(n):
        y0 = rng.uniform(ytop, ybot)
        blades.append((y0, rng.uniform(0, W)))
    blades.sort()
    for y0, x0 in blades:
        depth = (y0 - ytop) / max(1.0, (ybot - ytop))            # 0 = jauh, 1 = dekat
        h = rng.uniform(*hrange) * (0.65 + 0.55 * depth)
        w = rng.uniform(*wrange) * (0.7 + 0.5 * depth)
        ln = lean + rng.uniform(-lean_var, lean_var)
        cv = curve * rng.uniform(0.4, 1.3) * (1 if ln < 0 else 0.6)
        tone = rng.random()
        cb = lerp(hexc(base_c), hexc(palette.get('base2', base_c)), tone)
        ct = lerp(hexc(tip_c), hexc(palette.get('tip2', tip_c)), rng.random())
        nseg = 7
        prev = None
        for si in range(nseg):
            t0, t1 = si / nseg, (si + 1) / nseg
            def pt(t):
                px = x0 + (ln * h * t) + (cv * h * t * t * -1.0 * (1 if ln < 0 else -1))
                py = y0 - h * t * (1 - 0.10 * t)
                return px, py
            def wd(t):
                return w * (1 - t) ** 0.85 * 0.5 + 0.05
            (ax, ay), (bx, by) = pt(t0), pt(t1)
            wa, wb = wd(t0), wd(t1)
            col = lerp(cb, ct, ((t0 + t1) / 2) ** 0.9)
            col = col * (0.82 + 0.35 * depth * 0.5 + 0.0)
            c1 = tuple(int(v) for v in np.clip(col, 0, 255)) + (255,)
            quad = [((ax - wa) * S, ay * S), ((bx - wb) * S, by * S), ((bx + wb) * S, by * S), ((ax + wa) * S, ay * S)]
            d.polygon(quad, fill=c1)
            # sisi kanan terkena sinar matahari (rim light)
            hcol = lerp(col, hexc(hi_c), 0.55 + 0.3 * (t0))
            c2 = tuple(int(v) for v in np.clip(hcol, 0, 255)) + (255,)
            quad2 = [((ax + wa * 0.1) * S, ay * S), ((bx + wb * 0.1) * S, by * S), ((bx + wb) * S, by * S), ((ax + wa) * S, ay * S)]
            d.polygon(quad2, fill=c2)
    # bulu pampas (tangkai tinggi dengan malai)
    for i in range(plumes):
        x0 = rng.uniform(0, W); y0 = rng.uniform(ybot * 0.55, ybot)
        h = rng.uniform(*palette['plume_h'])
        ln = lean * 0.9 + rng.uniform(-0.1, 0.1)
        pts = []
        for k in range(9):
            t = k / 8
            pts.append(((x0 + ln * h * t + 0.22 * h * t * t) * S, (y0 - h * t) * S))
        d.line(pts, fill=(176, 150, 82, 255), width=max(1, int(1.6 * S)))
        tx, ty = pts[-1][0] / S, pts[-1][1] / S
        ang0 = math.atan2(pts[-1][1] - pts[-2][1], pts[-1][0] - pts[-2][0])
        for k in range(46):
            a = ang0 + rng.uniform(-0.55, 0.55)
            l = rng.uniform(14, 40)
            back = rng.uniform(0, 26)
            sx_, sy_ = tx - math.cos(ang0) * back, ty - math.sin(ang0) * back
            ex_, ey_ = sx_ + math.cos(a) * l * 0.7, sy_ + math.sin(a) * l
            cc = lerp(hexc('#e8d3a0'), hexc('#fff3d2'), rng.random())
            d.line([(sx_ * S, sy_ * S), (ex_ * S, ey_ * S)], fill=tuple(int(v) for v in cc) + (int(rng.uniform(150, 235)),), width=max(1, int(rng.uniform(0.8, 1.7) * S)))
    # bunga liar kecil
    for i in range(flowers):
        x0 = rng.uniform(0, W); y0 = rng.uniform(ybot * 0.35, ybot)
        h = rng.uniform(26, 60) * (0.5 + 0.7 * (y0 / ybot))
        ln = lean + rng.uniform(-0.08, 0.08)
        ex, ey = x0 + ln * h, y0 - h
        d.line([(x0 * S, y0 * S), (ex * S, ey * S)], fill=(92, 110, 52, 255), width=max(1, int(1.2 * S)))
        fc = rng.choice(['#fff0d0', '#ffe9a8', '#f4c8d8', '#ffffff'])
        r = rng.uniform(1.6, 3.0)
        cc = tuple(int(v) for v in hexc(fc)) + (255,)
        for q in range(5):
            a = q / 5 * math.tau
            d.ellipse([(ex + math.cos(a) * r - r * 0.7) * S, (ey + math.sin(a) * r - r * 0.7) * S, (ex + math.cos(a) * r + r * 0.7) * S, (ey + math.sin(a) * r + r * 0.7) * S], fill=cc)
        d.ellipse([(ex - r * 0.5) * S, (ey - r * 0.5) * S, (ex + r * 0.5) * S, (ey + r * 0.5) * S], fill=(230, 170, 60, 255))
    return img.resize((W * K, H * K), Image.LANCZOS)


def make_grass():
    pal_far = dict(base='#5d6a4d', base2='#76805a', tip='#d3b57c', tip2='#e8c98a', hi='#ffe1a6')
    pal_mid = dict(base='#33401f', base2='#4a5a26', tip='#c2a352', tip2='#a9b25a', hi='#ffd98a')
    pal_near = dict(base='#1d2812', base2='#2c3a17', tip='#c9a84a', tip2='#8fa343', hi='#ffe0a0', plume_h=(150, 270))
    draw_blades(1400, 130, 4200, (16, 36), (1.2, 2.0), pal_far, 5, ytop=40, ybot=130, lean=-0.18).save(os.path.join(OUT, 'grass_far.png'))
    draw_blades(1400, 190, 2600, (34, 74), (2.0, 3.2), pal_mid, 6, ytop=48, ybot=190, flowers=70, lean=-0.2).save(os.path.join(OUT, 'grass_mid.png'))
    draw_blades(1400, 330, 900, (90, 220), (3.6, 6.0), pal_near, 7, ytop=190, ybot=330, plumes=34, flowers=60, lean=-0.26, curve=0.34).save(os.path.join(OUT, 'grass_near.png'))


def make_ground():
    W, H = 1400, 330
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
    col = gradient([(0.0, '#b09a66'), (0.22, '#7a7a45'), (0.55, '#3f4a26'), (1.0, '#1b2410')], y)
    n = fbm(W, H, 77, octaves=5, base=6, sx=3.0, sy=1.0)
    col = col * (0.88 + 0.24 * n[..., None])
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), 'RGB').save(os.path.join(OUT, 'ground.png'))


def make_mound():
    W, H = 120, 36
    S = K * AA
    img = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(9)
    d.ellipse([22 * S, 14 * S, 98 * S, 30 * S], fill=(40, 30, 22, 150))
    d.ellipse([30 * S, 12 * S, 90 * S, 26 * S], fill=(58, 42, 30, 235))
    d.ellipse([40 * S, 13 * S, 80 * S, 23 * S], fill=(72, 52, 36, 255))
    for i in range(16):
        x = rng.uniform(34, 86); y = rng.uniform(14, 25); r = rng.uniform(1.4, 3.8)
        c = rng.choice([(98, 76, 54, 255), (70, 52, 38, 255), (120, 96, 70, 255)])
        d.ellipse([(x - r) * S, (y - r * 0.6) * S, (x + r) * S, (y + r * 0.6) * S], fill=c)
    d.arc([30 * S, 12 * S, 90 * S, 26 * S], 200, 340, fill=(190, 150, 96, 230), width=int(1.2 * S))
    img = img.resize((W * K, H * K), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.5))
    img.save(os.path.join(OUT, 'mound.png'))


# ================================================================== KATANA
SW_W, SW_H = 140, 600       # kanvas logis
SW_X0 = 70.0                # sumbu tengah pada dasar bilah
SW_G = 548.0                # y tempat bilah masuk tanah
TILT = math.radians(2.6)    # ujung gagang condong ke kanan
Y_K1, Y_T1, Y_F1 = 14.0, 140.0, 153.0
Y_TSUBA = 159.0
Y_HAB1, Y_BLADE0 = 189.0, 186.0


def xc(y):
    bow = np.where(y > Y_BLADE0, 15.0 * ((y - Y_BLADE0) / 380.0) ** 2, 0.0)   # sori (lengkung bilah)
    return SW_X0 + np.tan(TILT) * (SW_G - y) - bow


def make_sword():
    S = 4
    W, H = SW_W * S, SW_H * S
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    X = (xs + 0.5) / S
    Y = (ys + 0.5) / S
    u = X - xc(Y)                                    # koordinat lateral
    rgb = np.zeros((H, W, 3), np.float32)
    alpha = np.zeros((H, W), np.float32)
    rng = np.random.RandomState(4)
    grain = fbm(W, H, 3, octaves=4, base=60, sx=0.35, sy=3.0)

    sun = hexc('#ffd7a0')
    sky_top = hexc('#f0b07c')
    sky_low = hexc('#586a4a')

    def paint(mask, color, a=1.0):
        m = (mask * a)[..., None]
        np.copyto(rgb, rgb * (1 - m) + color * m)
        np.copyto(alpha, np.maximum(alpha, mask * a))

    def aa_mask(dist):          # dist<0 = di dalam; tepi halus (~1px)
        return np.clip(0.5 - dist * S * 0.9, 0, 1)

    # ---------------- bilah
    taper = (Y - Y_BLADE0) / 380.0
    hw = 8.6 - 0.9 * np.clip(taper, 0, 1.2)
    nB = u / hw
    in_blade = (Y >= Y_BLADE0 - 2) & (Y <= SW_H)
    maskB = aa_mask(np.abs(u) - hw) * in_blade
    refl_t = smooth(300.0, 470.0, Y)
    reflect = lerp(sky_top, sky_low, refl_t[..., None])
    steel = hexc('#aab5c2')
    col = np.zeros((H, W, 3), np.float32) + steel
    # punggung (mune)
    col = np.where((nB < -0.86)[..., None], hexc('#4c535e'), col)
    # shinogi-ji: poles mengkilap memantulkan langit/rumput
    sj = (nB >= -0.86) & (nB < -0.10)
    spec = np.exp(-((nB + 0.52) / 0.13) ** 2)
    shin = lerp(hexc('#8e99a8')[None, None, :], reflect, 0.55) + spec[..., None] * 55
    col = np.where(sj[..., None], shin, col)
    # garis shinogi
    ridge_m = np.exp(-((nB + 0.09) / 0.05) ** 2)
    col = col + ridge_m[..., None] * 70
    # ji (bidang datar) -> lebih terang
    ji = (nB >= -0.10)
    base_ji = lerp(hexc('#b4bfcb')[None, None, :], hexc('#e8eef5')[None, None, :], np.clip((nB + 0.1) / 1.1, 0, 1)[..., None])
    base_ji = lerp(base_ji, reflect, 0.22)
    base_ji = base_ji * (0.93 + 0.14 * grain[..., None])
    col = np.where(ji[..., None], base_ji, col)
    # hamon bergelombang
    uh = 0.56 + 0.10 * np.sin(Y * 0.085) + 0.07 * np.sin(Y * 0.23 + 1.3) + 0.035 * np.sin(Y * 0.55 + 0.4)
    nioi = np.exp(-((nB - uh) / 0.075) ** 2)
    col = col + nioi[..., None] * 48
    ha = (nB > uh + 0.04)
    col = np.where(ha[..., None], lerp(col, hexc('#f6f9fc')[None, None, :], 0.5), col)
    # rim light hangat dari kanan, sisi kiri sedikit lebih dingin
    col = col + (sun * 0.5) * smooth(0.55, 1.0, nB)[..., None] * 0.55
    col = col - smooth(0.2, 1.0, -nB)[..., None] * np.array([26, 22, 10], np.float32)
    col = np.clip(col, 0, 255)
    paint(maskB, col)

    # ---------------- habaki (kerah bilah)
    hh = 8.8 - 0.2 * (Y - Y_TSUBA)
    mH = aa_mask(np.abs(u) - 8.9) * ((Y >= 164) & (Y <= Y_HAB1))
    nH = np.clip(u / 8.9, -1, 1)
    z = np.sqrt(1 - nH ** 2)
    gold = hexc('#d4a64a')
    lam = np.clip(0.38 + 0.7 * (nH * 0.6 + z * 0.55), 0, 1.25)
    colH = gold[None, None, :] * lam[..., None] + (nH > 0.55)[..., None] * 40
    colH = np.where(((Y > 176.5) & (Y < 177.5))[..., None], colH * 0.6, colH)
    paint(mH, np.clip(colH, 0, 255))

    # ---------------- tsuba (pelindung bulat, tampak sedikit dari atas)
    cx = xc(np.full_like(Y, Y_TSUBA))
    ex = (X - cx) / 25.0
    ey = (Y - Y_TSUBA) / 4.8
    r_ = np.sqrt(ex ** 2 + ey ** 2)
    side = (Y - (Y_TSUBA + 2.6))
    ex2 = (X - cx) / 25.0
    ey2 = (Y - (Y_TSUBA + 2.6)) / 4.8
    r2 = np.sqrt(ex2 ** 2 + ey2 ** 2)
    m_side = np.clip(0.5 - (r2 - 1.0) * 25 * S * 0.05, 0, 1)
    colS = np.zeros((H, W, 3), np.float32) + hexc('#15171c')
    paint(m_side, colS)
    m_top = np.clip(0.5 - (r_ - 1.0) * 25 * S * 0.05, 0, 1)
    top_col = lerp(hexc('#2b2e36')[None, None, :], hexc('#4a4e5a')[None, None, :], np.clip(0.5 - ex * 0.5 + (-ey) * 0.2, 0, 1)[..., None])
    rim = smooth(0.78, 0.96, r_)
    top_col = lerp(top_col, hexc('#c79a3a')[None, None, :], rim[..., None] * 0.9)
    top_col = top_col + (ex > 0.2)[..., None] * rim[..., None] * 38
    paint(m_top, top_col)

    # ---------------- fuchi (cincin)
    mF = aa_mask(np.abs(u) - 10.3) * ((Y >= Y_T1) & (Y <= Y_F1))
    nF = np.clip(u / 10.3, -1, 1)
    lamF = np.clip(0.36 + 0.75 * (nF * 0.6 + np.sqrt(1 - nF ** 2) * 0.55), 0, 1.2)
    colF = hexc('#b58a36')[None, None, :] * lamF[..., None] + (nF > 0.6)[..., None] * 42
    colF = np.where(((Y > Y_T1 + 5.5) & (Y < Y_T1 + 6.6))[..., None], colF * 0.55, colF)
    paint(mF, np.clip(colF, 0, 255))

    # ---------------- tsuka (gagang, ito berbelit diamond + rayskin)
    hwT = 9.4 + 1.3 * np.sin(np.pi * np.clip((Y - Y_K1) / (Y_T1 - Y_K1), 0, 1))
    mT = aa_mask(np.abs(u) - hwT) * ((Y >= Y_K1) & (Y <= Y_T1 + 0.5))
    nT = np.clip(u / hwT, -1, 1)
    zT = np.sqrt(1 - nT ** 2)
    xe = np.arcsin(nT) * hwT * (2 / np.pi) * 1.05
    p = 11.0
    a1 = (Y * 0.82 + xe * 1.0) / p
    b1 = (Y * 0.82 - xe * 1.0) / p
    fa = np.abs(a1 - np.floor(a1) - 0.5)
    fb = np.abs(b1 - np.floor(b1) - 0.5)
    line = np.maximum(smooth(0.30, 0.22, fa), smooth(0.30, 0.22, fb))
    line = np.clip(line, 0, 1)
    cen = np.exp(-(((a1 - np.round(a1)) ** 2 + (b1 - np.round(b1)) ** 2) / 0.012))
    ito_dark = hexc('#15182c')
    ito_hi = hexc('#37457c')
    ito = lerp(ito_dark[None, None, :], ito_hi[None, None, :], (line * 0.85)[..., None])
    ito = lerp(ito, hexc('#e6dcc6')[None, None, :], (np.clip(cen, 0, 1) * (1 - line * 0.6))[..., None] * 0.9)
    lamT = np.clip(0.30 + 0.85 * (nT * 0.62 + zT * 0.5), 0, 1.3)
    ito = ito * lamT[..., None]
    ito = ito + (nT > 0.62)[..., None] * np.array([38, 28, 14], np.float32) * (0.5 + 0.5 * line[..., None])
    # menuki (hiasan emas) di bawah belitan
    menuki = np.exp(-(((Y - 78.0) / 5.5) ** 2 + ((xe - 1.5) / 3.6) ** 2) * 1.0)
    ito = lerp(ito, hexc('#d9ae4c')[None, None, :] * lamT[..., None], (np.clip(menuki * 2.2, 0, 1) * 0.95)[..., None])
    paint(mT, np.clip(ito, 0, 255))

    # ---------------- kashira (ujung gagang) bulat
    hwK = 10.0
    kt = np.clip((Y - 4.0) / 10.0, 0, 1)
    mK = aa_mask(np.sqrt(np.maximum(0, (np.abs(u) / hwK)) ** 2 + np.maximum(0, (4.0 - Y) / 4.0) ** 2) * hwK - hwK) * (Y >= 0) * (Y <= Y_K1 + 1)
    nK = np.clip(u / 10.0, -1, 1)
    lamK = np.clip(0.38 + 0.75 * (nK * 0.6 + np.sqrt(1 - nK ** 2) * 0.55), 0, 1.2)
    colK = hexc('#b58a36')[None, None, :] * lamK[..., None] + (nK > 0.55)[..., None] * 44
    colK = np.where(((Y > 9.5) & (Y < 10.6))[..., None], colK * 0.55, colK)
    paint(mK, np.clip(colK, 0, 255))

    # ---------------- bayangan halus dari rumput di bagian bawah bilah
    gshade = smooth(470.0, 548.0, Y)
    rgb = rgb * (1 - 0.55 * gshade[..., None] * (alpha[..., None] > 0))

    out = np.zeros((H, W, 4), np.float32)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.clip(alpha, 0, 1) * 255
    img = Image.fromarray(out.astype(np.uint8), 'RGBA').resize((SW_W * K, SW_H * K), Image.LANCZOS)
    img.save(os.path.join(OUT, 'sword.png'))
    return img


def write_data():
    tsuka_top = float(xc(np.array([6.0]))[0])
    d = {
        'SW_W': SW_W, 'SW_H': SW_H, 'SW_G': SW_G,
        'ribbon_x': float(xc(np.array([128.0]))[0]), 'ribbon_y': 128.0,
        'tsuba_x': float(xc(np.array([Y_TSUBA]))[0]), 'tsuba_y': Y_TSUBA,
        'top_x': tsuka_top, 'blade_x': float(xc(np.array([300.0]))[0]),
        'ground_x': float(xc(np.array([SW_G]))[0]),
    }
    lines = ['extends RefCounted', '# DIHASILKAN OTOMATIS oleh tools/art_menu.py - jangan diedit manual.',
             '# Koordinat logis pada sprite katana menu (piksel logika, titik asal = pojok kiri-atas).']
    lines.append('const SWORD_SIZE := Vector2(%d, %d)' % (SW_W, SW_H))
    lines.append('const SWORD_GROUND_Y := %.1f' % SW_G)
    lines.append('const SWORD_GROUND_X := %.1f' % d['ground_x'])
    lines.append('const RIBBON_ANCHOR := Vector2(%.1f, %.1f)' % (d['ribbon_x'], d['ribbon_y']))
    lines.append('const TSUBA_POS := Vector2(%.1f, %.1f)' % (d['tsuba_x'], d['tsuba_y']))
    lines.append('const HILT_TOP := Vector2(%.1f, 6.0)' % d['top_x'])
    lines.append('const BLADE_AT_300 := Vector2(%.1f, 300.0)' % d['blade_x'])
    lines.append('')
    lines.append('# Sumbu tengah katana pada ketinggian y (sama dengan xc() di generator).')
    lines.append('static func sword_x(y: float) -> float:')
    lines.append('    var bow := 0.0')
    lines.append('    if y > %.1f:' % Y_BLADE0)
    lines.append('        bow = 15.0 * pow((y - %.1f) / 380.0, 2.0)' % Y_BLADE0)
    lines.append('    return %.1f + tan(%.6f) * (%.1f - y) - bow' % (SW_X0, TILT, SW_G))
    open(os.path.join(ROOT, 'scripts', 'menu_art_data.gd'), 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    print('sky', make_sky())
    make_mountains(); make_hills()
    make_grass(); make_ground(); make_mound(); make_sword(); write_data()
    print('selesai ->', OUT)
