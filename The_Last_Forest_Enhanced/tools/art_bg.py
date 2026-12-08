import math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def grad(w, h, stops):
    """stops: list of (pos0..1, '#hex')"""
    ys = np.linspace(0, 1, h)
    out = np.zeros((h, w, 3), np.float32)
    cols = [np.array(hexc(c), np.float32) for _, c in stops]
    pos = [p for p, _ in stops]
    for ch in range(3):
        out[:, :, ch] = np.interp(ys, pos, [c[ch] for c in cols])[:, None]
    return Image.fromarray(out.astype(np.uint8), 'RGB').convert('RGBA')

def noise(w, h, scale, seed, octaves=4):
    rng = np.random.RandomState(seed)
    acc = np.zeros((h, w), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        sw, sh = max(2, int(w / scale * (2 ** o))), max(2, int(h / scale * (2 ** o)))
        n = rng.rand(sh, sw).astype(np.float32)
        n = ndi.zoom(n, (h / sh, w / sw), order=3)[:h, :w]
        if n.shape != (h, w):
            n = np.pad(n, ((0, h - n.shape[0]), (0, w - n.shape[1])), mode='edge')
        acc += n * amp; tot += amp; amp *= 0.5
    return acc / tot

def fog(img, y0, y1, color, strength, seed, scale=220):
    w, h = img.size
    n = noise(w, h, scale, seed)
    yy = np.linspace(0, 1, h)[:, None]
    band = np.clip(1 - np.abs((yy * h - (y0 + y1) / 2) / ((y1 - y0) / 2)), 0, 1) ** 1.2
    a = np.clip((n - 0.35) * 2.2, 0, 1) * band * strength
    layer = np.zeros((h, w, 4), np.uint8)
    layer[..., :3] = hexc(color); layer[..., 3] = (a * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(layer, 'RGBA'))

def glow_spot(img, cx, cy, r, color, strength):
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    a = np.clip(1 - d, 0, 1) ** 2 * strength
    layer = np.zeros((h, w, 4), np.uint8)
    layer[..., :3] = hexc(color); layer[..., 3] = (a * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(layer, 'RGBA'))

def ridge(w, y_base, amp, seed, freq=0.004):
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(5)]
    xs = np.arange(w)
    y = np.zeros(w)
    for k in range(5):
        y += math.pow(0.55, k) * np.sin(xs * freq * (2 ** k) + ph[k])
    return y_base + y * amp

def silhouette(img, ys, color, top=False, alpha=255):
    w, h = img.size
    d = ImageDraw.Draw(img, 'RGBA')
    pts = [(x, float(ys[x])) for x in range(0, w, 4)]
    if top:
        poly = [(0, 0)] + pts + [(w, 0)]
    else:
        poly = pts + [(w, h), (0, h)]
    d.polygon(poly, fill=hexc(color) + (alpha,))

def blur_layer(draw_fn, size, radius):
    lay = Image.new('RGBA', size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(lay, 'RGBA'))
    return lay.filter(ImageFilter.GaussianBlur(radius))

def shafts(img, xs, top_w, bot_w, y1, color, alpha, seed):
    w, h = img.size
    def f(d):
        for x in xs:
            d.polygon([(x - top_w, 0), (x + top_w, 0), (x + bot_w + 120, y1), (x - bot_w + 120, y1)], fill=hexc(color) + (alpha,))
    img.alpha_composite(blur_layer(f, img.size, 14))

def crystal(d, x, base_y, hgt, wid, cols, ang=0.0):
    """prisma kristal bersisi-bersisi. cols=(light, mid, dark, tip)"""
    tip = (x + math.sin(ang) * hgt, base_y - math.cos(ang) * hgt)
    l = (x - wid / 2, base_y); r = (x + wid / 2, base_y)
    mid = (x + math.sin(ang) * hgt * 0.15, base_y - hgt * 0.78)
    top_l = (x - wid * 0.42 + math.sin(ang) * hgt * 0.85, base_y - math.cos(ang) * hgt * 0.8)
    top_r = (x + wid * 0.42 + math.sin(ang) * hgt * 0.85, base_y - math.cos(ang) * hgt * 0.8)
    d.polygon([l, top_l, tip, top_r, r], fill=hexc(cols[1]) + (255,))
    d.polygon([l, top_l, tip, (x + math.sin(ang) * hgt * 0.35, base_y)], fill=hexc(cols[0]) + (255,))
    d.polygon([r, top_r, tip, (x + math.sin(ang) * hgt * 0.35, base_y)], fill=hexc(cols[2]) + (255,))
    d.line([l, top_l, tip, top_r, r], fill=hexc(cols[3]) + (255,), width=2)

def vine(d, x, y0, length, seed, col='#2d6b3f', leaf='#4aa05a', sway=14):
    rng = random.Random(seed)
    pts = []
    for i in range(int(length / 8)):
        pts.append((x + math.sin(i * 0.5 + seed) * sway * (i / (length / 8)), y0 + i * 8))
    d.line(pts, fill=hexc(col) + (255,), width=3)
    for i, p in enumerate(pts):
        if i % 2 == 0:
            s = rng.uniform(3, 6)
            d.ellipse([p[0] - s, p[1] - s * 0.6, p[0] + s, p[1] + s * 0.6], fill=hexc(leaf) + (255,))

def particles(img, n, colors, seed, rmin=1, rmax=3, ymax=None):
    rng = random.Random(seed)
    w, h = img.size
    def f(d):
        for _ in range(n):
            x, y = rng.uniform(0, w), rng.uniform(0, ymax or h)
            r = rng.uniform(rmin, rmax)
            c = hexc(rng.choice(colors))
            d.ellipse([x - r * 2.5, y - r * 2.5, x + r * 2.5, y + r * 2.5], fill=c + (40,))
            d.ellipse([x - r, y - r, x + r, y + r], fill=c + (230,))
    lay = blur_layer(f, img.size, 0.0)
    img.alpha_composite(lay)

def vignette(img, strength=0.5):
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 * 0.5 + ((yy - h / 2) / (h / 2)) ** 2)
    a = np.clip((d - 0.55) * strength * 1.6, 0, 0.85)
    lay = np.zeros((h, w, 4), np.uint8); lay[..., 3] = (a * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(lay, 'RGBA'))

# ======================================================================= STAGE 3: CRYSTAL CAVERN
def cave():
    W, H = 1920, 720
    far = grad(W, H, [(0, '#03060f'), (0.35, '#0a1d33'), (0.7, '#0c3347'), (1, '#04101c')])
    glow_spot(far, 960, 330, 620, '#1fb7c9', 0.28)
    glow_spot(far, 300, 420, 360, '#6a3fd0', 0.22)
    glow_spot(far, 1560, 380, 380, '#2a8fe0', 0.22)
    silhouette(far, ridge(W, 330, 70, 3), '#0a2236')
    shafts(far, [380, 980, 1500], 20, 70, 560, '#7ff2ff', 30, 1)
    # kristal jauh
    def far_crystals(d):
        rng = random.Random(5)
        for x in range(60, W, 110):
            if rng.random() < 0.75:
                for k in range(rng.randint(1, 3)):
                    crystal(d, x + rng.randint(-30, 30), 420 + rng.randint(-20, 40), rng.randint(60, 150), rng.randint(22, 42),
                            ('#5fe0f0', '#2aa4c4', '#146688', '#a8f4ff') if rng.random() < 0.6 else ('#b48cff', '#7a4fd8', '#4a2a96', '#dac4ff'), rng.uniform(-0.25, 0.25))
    lay = blur_layer(far_crystals, (W, H), 0.0)
    far.alpha_composite(lay.filter(ImageFilter.GaussianBlur(1.2)))
    far.alpha_composite(blur_layer(lambda d: far_crystals(d), (W, H), 18).point(lambda v: int(v * 0.55)))
    silhouette(far, ridge(W, 470, 40, 8, 0.006), '#071727')
    fog(far, 380, 600, '#3fd0e8', 0.35, 4)
    particles(far, 90, ['#9ff6ff', '#c9b8ff'], 2, 1, 2.2, 600)
    # mid layer
    MW = 2560
    mid = Image.new('RGBA', (MW, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(mid, 'RGBA')
    rng = random.Random(21)
    x = -30
    while x < MW:
        L = rng.randint(90, 300); wd = rng.randint(34, 90)
        pts = [(x - wd, 0), (x + wd, 0)]
        steps = 7
        for i in range(steps):
            t = (i + 1) / steps
            pts.append((x + wd * (1 - t) + rng.uniform(-6, 6) if i < steps - 1 else x, L * t))
        pts_left = [(x - wd * (1 - (i + 1) / steps) - rng.uniform(0, 6), L * (i + 1) / steps) for i in range(steps - 1)]
        poly = [(x - wd, 0), (x + wd, 0)] + [(x + wd * (1 - (i + 1) / steps) + rng.uniform(-4, 4), L * (i + 1) / steps) for i in range(steps - 1)] + [(x + rng.uniform(-3, 3), L)] + list(reversed(pts_left))
        d.polygon(poly, fill=(7, 20, 34, 255))
        d.polygon([(x - wd * 0.2, 0), (x + wd, 0)] + [(x + wd * (1 - (i + 1) / steps), L * (i + 1) / steps) for i in range(steps - 1)] + [(x, L)], fill=(12, 36, 56, 255))
        d.line([(x + wd, 0)] + [(x + wd * (1 - (i + 1) / steps), L * (i + 1) / steps) for i in range(steps - 1)] + [(x, L)], fill=(60, 170, 200, 120), width=2)
        x += rng.randint(110, 260)
    # tiang batu samping + kristal besar dari lantai (di balik tanah)
    for cx in (200, 760, 1380, 2050, 2420):
        cl = Image.new('RGBA', (MW, H), (0, 0, 0, 0)); cd = ImageDraw.Draw(cl, 'RGBA')
        for k in range(rng.randint(3, 5)):
            col = ('#7ff6ff', '#2fb6d6', '#176990', '#d8fcff') if (cx // 10 + k) % 3 else ('#c7a4ff', '#8a5fe8', '#52309e', '#eadcff')
            crystal(cd, cx + k * rng.randint(22, 40) - 50, 560 + rng.randint(0, 30), rng.randint(110, 250), rng.randint(36, 62), col, rng.uniform(-0.3, 0.3))
        mid.alpha_composite(blur_layer(lambda dd: [crystal(dd, cx + k * 30 - 50, 560, 180, 50, ('#7ff6ff', '#2fb6d6', '#176990', '#d8fcff'), 0.1) for k in range(3)], (MW, H), 26).point(lambda v: int(v * 0.5)))
        mid.alpha_composite(cl)
    fog(mid, 440, 640, '#2a9fc0', 0.3, 7, 260)
    particles(mid, 70, ['#bff9ff', '#e2d4ff'], 9, 1, 2.6, 620)
    return far, mid

# ======================================================================= STAGE 4: CORRUPTED SWAMP
def tree(d, x, y, ang, length, width, depth, rng, col, hl):
    if depth == 0 or length < 14: return
    x2, y2 = x + math.cos(ang) * length, y + math.sin(ang) * length
    d.line([(x, y), (x2, y2)], fill=col, width=max(2, int(width)))
    if width > 5:
        d.line([(x - width * 0.25, y), (x2 - width * 0.2, y2)], fill=hl, width=max(1, int(width * 0.18)))
    n = 2 if depth > 1 else 1
    for i in range(n):
        a2 = ang + rng.uniform(-0.75, 0.75)
        tree(d, x2, y2, a2, length * rng.uniform(0.68, 0.84), width * 0.68, depth - 1, rng, col, hl)

def swamp():
    W, H = 1920, 720
    far = grad(W, H, [(0, '#180a22'), (0.3, '#3a1233'), (0.55, '#7d2a48'), (0.72, '#c4584e'), (1, '#2a0d22')])
    # bulan merah raksasa
    glow_spot(far, 1180, 250, 520, '#ff5a4a', 0.42)
    m = Image.new('RGBA', (W, H), (0, 0, 0, 0)); md = ImageDraw.Draw(m)
    md.ellipse([1180 - 118, 250 - 118, 1180 + 118, 250 + 118], fill=(255, 150, 110, 255))
    md.ellipse([1180 - 118, 250 - 118, 1180 + 118, 250 + 118], outline=(255, 210, 170, 255), width=3)
    for (cx, cy, r) in ((1140, 220, 26), (1230, 290, 18), (1170, 300, 12), (1250, 215, 14)):
        md.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(222, 110, 90, 255))
    far.alpha_composite(m)
    # awan tipis
    fog(far, 120, 400, '#ff9a8a', 0.28, 12, 300)
    silhouette(far, ridge(W, 470, 36, 31, 0.0045), '#3a1236')
    # pohon mati jauh
    rng = random.Random(4)
    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0)); ld = ImageDraw.Draw(layer, 'RGBA')
    for x in range(40, W, 150):
        tree(ld, x + rng.randint(-30, 30), 520, -math.pi / 2 + rng.uniform(-0.2, 0.2), rng.randint(90, 150), rng.randint(10, 16), 5, rng, (36, 12, 40, 255), (70, 30, 70, 255))
    far.alpha_composite(layer)
    fog(far, 420, 620, '#d86a78', 0.45, 5, 240)
    silhouette(far, ridge(W, 560, 22, 41, 0.007), '#1c0a24')
    particles(far, 80, ['#ff9f8f', '#ffd0b0'], 6, 1, 2, 500)
    # mid
    MW = 2560
    mid = Image.new('RGBA', (MW, H), (0, 0, 0, 0)); d = ImageDraw.Draw(mid, 'RGBA')
    rng = random.Random(9)
    for x in (140, 640, 1180, 1760, 2300):
        h = rng.randint(220, 300)
        tr = Image.new('RGBA', (MW, H), (0, 0, 0, 0)); td = ImageDraw.Draw(tr, 'RGBA')
        # batang utama berakar
        wd = rng.randint(34, 52)
        td.polygon([(x - wd, 620), (x - wd * 0.5, 620 - h * 0.5), (x - wd * 0.3, 620 - h), (x + wd * 0.3, 620 - h), (x + wd * 0.55, 620 - h * 0.5), (x + wd, 620)], fill=(24, 8, 30, 255))
        td.polygon([(x - wd * 0.2, 620), (x - wd * 0.05, 620 - h), (x + wd * 0.3, 620 - h), (x + wd * 0.55, 620 - h * 0.5), (x + wd, 620)], fill=(40, 16, 48, 255))
        for sgn in (-1, 1):
            tree(td, x + sgn * wd * 0.2, 620 - h, -math.pi / 2 + sgn * rng.uniform(0.3, 0.9), rng.randint(100, 160), 22, 5, rng, (24, 8, 30, 255), (84, 40, 90, 255))
        mid.alpha_composite(tr)
    # lumut menjuntai dari atas
    for x in range(30, MW, 70):
        if rng.random() < 0.75:
            vine(d, x + rng.randint(-20, 20), 0, rng.randint(80, 300), x, '#3b1a46', '#7a3a7e', rng.randint(8, 18))
    # jamur bercahaya
    for x in range(100, MW, 210):
        if rng.random() < 0.8:
            y = 600 + rng.randint(-4, 8)
            r = rng.randint(14, 28)
            col = rng.choice([('#ff5a8a', '#b52a5e'), ('#b76dff', '#6a2fb5'), ('#ff8a4a', '#c24a28')])
            glow = blur_layer(lambda dd: dd.ellipse([x - r * 2, y - r * 2, x + r * 2, y + r * 0.2], fill=hexc(col[0]) + (150,)), (MW, H), 14)
            mid.alpha_composite(glow)
            d.rectangle([x - 3, y, x + 3, y + 30], fill=(60, 30, 60, 255))
            d.pieslice([x - r, y - r * 0.8, x + r, y + r * 0.8], 180, 360, fill=hexc(col[0]) + (255,))
            d.pieslice([x - r, y - r * 0.8, x + r, y + r * 0.8], 180, 360, fill=None, outline=hexc(col[1]) + (255,), width=2)
    fog(mid, 480, 680, '#a0426e', 0.4, 14, 250)
    particles(mid, 60, ['#ffb0c0', '#d6a6ff'], 3, 1, 2.4, 620)
    return far, mid

# ======================================================================= STAGE 5: RUINED SANCTUARY (seperti referensi)
def arch(d, cx, base, wd, hg, col, lite, dark):
    # tiang + lengkung
    pw = wd * 0.16
    for sx in (-1, 1):
        x0 = cx + sx * wd / 2
        d.rectangle([x0 - pw / 2, base - hg, x0 + pw / 2, base], fill=col)
        d.rectangle([x0 - pw / 2, base - hg, x0 - pw / 2 + 3, base], fill=lite)
        d.rectangle([x0 + pw / 2 - 3, base - hg, x0 + pw / 2, base], fill=dark)
    d.pieslice([cx - wd / 2 - pw / 2, base - hg - wd / 2, cx + wd / 2 + pw / 2, base - hg + wd / 2], 180, 360, fill=col)
    d.pieslice([cx - wd / 2 + pw / 2, base - hg - wd / 2 + pw, cx + wd / 2 - pw / 2, base - hg + wd / 2 - pw], 180, 360, fill=(0, 0, 0, 0))

def ruins():
    W, H = 1920, 720
    far = grad(W, H, [(0, '#050c1c'), (0.35, '#0d2748'), (0.65, '#1a4a72'), (1, '#0a2038')])
    glow_spot(far, 900, 300, 520, '#ffcf8a', 0.55)   # cahaya hangat di balik lengkungan
    glow_spot(far, 900, 330, 260, '#fff0c8', 0.55)
    shafts(far, [560, 900, 1240], 26, 80, 600, '#cfe8ff', 26, 3)
    # hutan siluet jauh
    rng = random.Random(2)
    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0)); ld = ImageDraw.Draw(layer, 'RGBA')
    for x in range(0, W, 38):
        hgt = rng.randint(180, 420)
        ld.rectangle([x, 520 - hgt, x + rng.randint(10, 22), 520], fill=(8, 28, 52, 255))
    far.alpha_composite(layer.filter(ImageFilter.GaussianBlur(2.2)))
    silhouette(far, ridge(W, 120, 40, 12, 0.005), '#06142a', top=True)
    # dinding arkade belakang dengan lengkungan
    wall = Image.new('RGBA', (W, H), (0, 0, 0, 0)); wd_ = ImageDraw.Draw(wall, 'RGBA')
    base = 470
    wd_.rectangle([280, 330, 1540, base], fill=(12, 28, 50, 255))
    wd_.rectangle([280, 322, 1540, 338], fill=(46, 82, 120, 255))
    # lengkungan: lubang menembus ke cahaya
    n = 7; seg = (1540 - 280) / n
    for i in range(n):
        cx = 280 + seg * (i + 0.5); aw = seg * 0.66
        wd_.rectangle([cx - aw / 2, 350, cx + aw / 2, base], fill=(0, 0, 0, 0))
        wd_.pieslice([cx - aw / 2, 350 - aw / 2, cx + aw / 2, 350 + aw / 2], 180, 360, fill=(0, 0, 0, 0))
    # isi lubang dengan cahaya (komposit di bawah dinding)
    back = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    glow_spot(back, 900, 400, 640, '#ffe3b0', 1.0)
    glow_spot(back, 900, 420, 360, '#ffffff', 0.8)
    far.alpha_composite(back)
    far.alpha_composite(wall)
    wd2 = ImageDraw.Draw(far, 'RGBA')
    for i in range(n):
        cx = 280 + seg * (i + 0.5); aw = seg * 0.66
        wd2.arc([cx - aw / 2 - 6, 350 - aw / 2 - 6, cx + aw / 2 + 6, 350 + aw / 2 + 6], 180, 360, fill=(70, 118, 160, 255), width=10)
        wd2.arc([cx - aw / 2 - 1, 350 - aw / 2 - 1, cx + aw / 2 + 1, 350 + aw / 2 + 1], 180, 360, fill=(18, 36, 62, 255), width=4)
    for i in range(n + 1):
        x = 280 + seg * i
        wd2.rectangle([x - 12, 330, x + 12, base], fill=(40, 74, 108, 255))
        wd2.rectangle([x - 12, 330, x - 8, base], fill=(78, 124, 164, 255))
    for i in range(14):
        vine(wd2, 300 + i * 95 + rng.randint(-20, 20), 326, rng.randint(40, 150), i, '#1d5a52', '#2f9a82', 8)
    # balustrade depan
    for x in range(200, 1700, 26):
        wd2.rectangle([x, 456, x + 10, 482], fill=(58, 96, 130, 255))
    wd2.rectangle([200, 448, 1700, 458], fill=(74, 118, 154, 255))
    fog(far, 400, 660, '#7ab8e8', 0.55, 7, 260)
    particles(far, 70, ['#bfe6ff', '#fff0cf'], 5, 1, 2, 620)
    # mid: kolom & lengkungan patah di tepi
    MW = 2560
    mid = Image.new('RGBA', (MW, H), (0, 0, 0, 0)); d = ImageDraw.Draw(mid, 'RGBA')
    col, lite, dark = (38, 70, 104, 255), (92, 144, 186, 255), (18, 36, 62, 255)
    for cx in (110, 520, 1010, 1520, 2020, 2440):
        hgt = rng.randint(330, 470)
        pw = 56
        d.rectangle([cx - pw / 2, 640 - hgt, cx + pw / 2, 640], fill=col)
        d.rectangle([cx - pw / 2, 640 - hgt, cx - pw / 2 + 7, 640], fill=lite)
        d.rectangle([cx + pw / 2 - 8, 640 - hgt, cx + pw / 2, 640], fill=dark)
        for k in range(0, hgt, 38):
            d.rectangle([cx - pw / 2, 640 - k, cx + pw / 2, 640 - k + 3], fill=dark)
        d.rectangle([cx - pw / 2 - 10, 640 - hgt - 14, cx + pw / 2 + 10, 640 - hgt], fill=lite)
        d.rectangle([cx - pw / 2 - 10, 640 - hgt - 14, cx + pw / 2 + 10, 640 - hgt - 8], fill=col)
        # pecahan lengkungan
        if rng.random() < 0.7:
            side = rng.choice([-1, 1])
            d.pieslice([min(cx, cx + 220 * side), 640 - hgt - 80, max(cx, cx + 220 * side), 640 - hgt + 80], 180 if side > 0 else 270, 270 if side > 0 else 360, fill=col)
        for v in range(3):
            vine(d, cx + rng.randint(-22, 22), 640 - hgt, rng.randint(60, 200), cx + v, '#1d5a52', '#35b08a', 10)
    # tanaman semak
    for x in range(40, MW, 120):
        for k in range(5):
            bx = x + rng.randint(-30, 30); by = 650
            d.polygon([(bx, by), (bx + rng.randint(-26, 26), by - rng.randint(26, 70)), (bx + 10, by)], fill=(20, 80, 70, 255))
    fog(mid, 520, 720, '#6aa8d8', 0.4, 22, 260)
    particles(mid, 50, ['#d8f0ff', '#ffe9c0'], 8, 1, 2.4, 640)
    return far, mid

# ======================================================================= STAGE 6: ABYSS (hidden boss)
def abyss():
    W, H = 1920, 720
    far = grad(W, H, [(0, '#020006'), (0.5, '#10051f'), (1, '#05020c')])
    glow_spot(far, 960, 340, 560, '#6a2cff', 0.35)
    glow_spot(far, 960, 340, 240, '#52fff0', 0.45)
    # retakan cahaya
    lay = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay, 'RGBA')
    rng = random.Random(14)
    for k in range(9):
        x = 960 + rng.randint(-40, 40); y = 0
        pts = [(x, y)]
        while y < H:
            y += rng.randint(20, 50); x += rng.randint(-30, 30); pts.append((x, y))
        d.line(pts, fill=(170, 255, 250, 200), width=rng.randint(2, 5))
    far.alpha_composite(lay.filter(ImageFilter.GaussianBlur(2.5)))
    far.alpha_composite(lay.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.8)))
    # reruntuhan terbalik melayang
    for x in range(80, W, 260):
        sh = Image.new('RGBA', (W, H), (0, 0, 0, 0)); sd = ImageDraw.Draw(sh, 'RGBA')
        y = rng.randint(60, 360); wdt = rng.randint(70, 150); ht = rng.randint(60, 200)
        sd.polygon([(x, y), (x + wdt, y + 10), (x + wdt * 0.7, y + ht), (x + wdt * 0.3, y + ht * 1.3), (x + 6, y + ht * 0.6)], fill=(14, 8, 34, 255), outline=(82, 255, 240, 120))
        far.alpha_composite(sh)
    fog(far, 380, 680, '#5a2cc0', 0.45, 3, 280)
    particles(far, 140, ['#52fff0', '#b48cff'], 2, 1, 2.2)
    MW = 2560
    mid = Image.new('RGBA', (MW, H), (0, 0, 0, 0)); d = ImageDraw.Draw(mid, 'RGBA')
    for k in range(16):
        x = rng.randint(0, MW); y = rng.randint(80, 520); r = rng.randint(14, 60)
        pts = [(x + math.cos(a) * r * rng.uniform(0.6, 1.1), y + math.sin(a) * r * rng.uniform(0.6, 1.1)) for a in np.linspace(0, 6.28, 7)[:-1]]
        d.polygon(pts, fill=(18, 10, 40, 255), outline=(120, 255, 245, 170))
    fog(mid, 520, 720, '#7a3ee0', 0.5, 9, 250)
    particles(mid, 80, ['#9ffcf4', '#d4b8ff'], 5, 1, 2.6)
    return far, mid

def save_all(outdir):
    import os
    os.makedirs(outdir, exist_ok=True)
    for name, fn in (('cave', cave), ('swamp', swamp), ('ruins', ruins), ('abyss', abyss)):
        far, mid = fn()
        far = far.convert('RGB'); far.save(f'{outdir}/bg_{name}_far.png', optimize=True)
        mid.save(f'{outdir}/bg_{name}_mid.png', optimize=True)
        print(name, far.size, mid.size)

if __name__ == '__main__':
    import sys
    save_all(sys.argv[1] if len(sys.argv) > 1 else '/tmp/bg')
