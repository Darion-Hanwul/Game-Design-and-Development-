"""Mini renderer pixel-art berbasis rig: bentuk vektor -> mask -> shading piksel + outline."""
import math, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

SS = 6  # supersample
K = 2   # 1 piksel desain = K piksel tekstur


def set_scale(k):
    global K
    K = int(k)


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def shade_colors(c):
    c = hexc(c) if isinstance(c, str) else c
    sh = mix(c, (20, 18, 52), 0.42)
    dk = mix(c, (8, 8, 24), 0.68)
    hi = mix(c, (255, 244, 220), 0.38)
    return dict(base=c, shadow=sh, dark=dk, hi=hi)


class Mask:
    """Kanvas bentuk (grayscale) pada resolusi supersample. Koordinat dalam piksel akhir."""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.k = K
        self.im = Image.new('L', (w * SS * self.k, h * SS * self.k), 0)
        self.d = ImageDraw.Draw(self.im)

    def _p(self, p):
        return (p[0] * SS * self.k, p[1] * SS * self.k)

    def poly(self, pts):
        self.d.polygon([self._p(p) for p in pts], fill=255)
        return self

    def ell(self, c, rx, ry=None, rot=0.0):
        ry = rx if ry is None else ry
        if rot == 0.0:
            q = SS * self.k
            self.d.ellipse([(c[0] - rx) * q, (c[1] - ry) * q, (c[0] + rx) * q, (c[1] + ry) * q], fill=255)
        else:
            pts = []
            for i in range(40):
                a = i / 40 * math.tau
                x, y = math.cos(a) * rx, math.sin(a) * ry
                pts.append((c[0] + x * math.cos(rot) - y * math.sin(rot), c[1] + x * math.sin(rot) + y * math.cos(rot)))
            self.poly(pts)
        return self

    def cap(self, a, b, r0, r1=None):
        r1 = r0 if r1 is None else r1
        a = np.array(a, float); b = np.array(b, float)
        v = b - a
        L = np.linalg.norm(v)
        if L < 1e-6:
            return self.ell(a, r0)
        n = np.array([-v[1], v[0]]) / L
        self.poly([a + n * r0, b + n * r1, b - n * r1, a - n * r0])
        self.ell(a, r0); self.ell(b, r1)
        return self

    def chain(self, pts, r0, r1):
        n = len(pts) - 1
        for i in range(n):
            ra = r0 + (r1 - r0) * i / n
            rb = r0 + (r1 - r0) * (i + 1) / n
            self.cap(pts[i], pts[i + 1], ra, rb)
        return self

    def line(self, a, b, w):
        self.d.line([self._p(a), self._p(b)], fill=255, width=max(1, int(w * SS * self.k)))
        return self

    def erase_poly(self, pts):
        self.d.polygon([self._p(p) for p in pts], fill=0)
        return self

    def erase_ell(self, c, rx, ry=None):
        ry = rx if ry is None else ry
        q = SS * self.k
        self.d.ellipse([(c[0] - rx) * q, (c[1] - ry) * q, (c[0] + rx) * q, (c[1] + ry) * q], fill=0)
        return self

    def bool(self):
        a = np.asarray(self.im.resize((self.w * self.k, self.h * self.k), Image.BOX), dtype=np.float32)
        return a > 118


def _shift(M, dy, dx):
    S = np.zeros_like(M)
    h, w = M.shape
    ys, yd = (slice(max(0, -dy), h - max(0, dy)), slice(max(0, dy), h - max(0, -dy)))
    xs, xd = (slice(max(0, -dx), w - max(0, dx)), slice(max(0, dx), w - max(0, -dx)))
    S[yd, xd] = M[ys, xs]
    return S


class Sprite:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.k = K
        self.img = np.zeros((h * self.k, w * self.k, 4), np.uint8)

    def add(self, mask, color, band=None, outline=True, hi=True, alpha=1.0, flat=False):
        M = mask.bool() if isinstance(mask, Mask) else mask
        if not M.any():
            return self
        pal = shade_colors(color)
        kk = self.k
        out = np.zeros((self.h * kk, self.w * kk, 4), np.uint8)
        out[M, :3] = pal['base']
        out[M, 3] = 255
        if not flat:
            area = M.sum() / float(kk * kk)
            k = band if band is not None else (1 if area < 90 else (2 if area < 600 else 3))
            sb = max(1, int(round(k * kk * 0.75)))
            shadow = M & ~_shift(M, -sb, -sb)
            mid = M & ~_shift(M, -(sb // 2), -(sb // 2)) & ~shadow
            yy, xx = np.mgrid[0:M.shape[0], 0:M.shape[1]]
            out[mid & ((xx + yy) % 2 == 0), :3] = pal['shadow']
            out[shadow, :3] = pal['shadow']
            if hi:
                hl = M & ~_shift(M, kk, kk)
                out[hl, :3] = pal['hi']
        if outline:
            er = ndi.binary_erosion(M, structure=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]), iterations=kk, border_value=0)
            edge = M & ~er
            out[edge, :3] = pal['dark']
        if alpha < 1.0:
            out[..., 3] = (out[..., 3] * alpha).astype(np.uint8)
        self._over(out)
        return self

    def _over(self, layer):
        a = layer[..., 3:4].astype(np.float32) / 255.0
        base = self.img.astype(np.float32)
        ba = base[..., 3:4] / 255.0
        oa = a + ba * (1 - a)
        rgb = (layer[..., :3] * a + base[..., :3] * ba * (1 - a)) / np.maximum(oa, 1e-6)
        self.img = np.concatenate([rgb, oa * 255.0], axis=-1).astype(np.uint8)

    def px(self, pts, color, alpha=1.0):
        """Gambar piksel tunggal/daftar piksel (detail seperti mata)."""
        kk = self.k
        layer = np.zeros((self.h * kk, self.w * kk, 4), np.uint8)
        c = hexc(color) if isinstance(color, str) else color
        for (x, y) in pts:
            x, y = int(round(x)), int(round(y))
            if 0 <= x < self.w and 0 <= y < self.h:
                layer[y * kk:(y + 1) * kk, x * kk:(x + 1) * kk, :3] = c
                layer[y * kk:(y + 1) * kk, x * kk:(x + 1) * kk, 3] = int(255 * alpha)
        self._over(layer)
        return self

    def rect(self, x, y, w, h, color, alpha=1.0):
        return self.px([(i, j) for i in range(int(x), int(x + w)) for j in range(int(y), int(y + h))], color, alpha)

    def glow(self, c, r, color, strength=0.5):
        kk = self.k
        yy, xx = np.mgrid[0:self.h * kk, 0:self.w * kk]
        d = np.sqrt((xx - c[0] * kk) ** 2 + (yy - c[1] * kk) ** 2) / (r * kk)
        a = np.clip(1 - d, 0, 1) ** 2 * strength
        layer = np.zeros((self.h * kk, self.w * kk, 4), np.uint8)
        layer[..., :3] = hexc(color) if isinstance(color, str) else color
        layer[..., 3] = (a * 255).astype(np.uint8)
        self._over(layer)
        return self

    def outline(self, color='#0b0d18', width=1):
        A = self.img[..., 3] > 0
        D = ndi.binary_dilation(A, structure=np.ones((3, 3)), iterations=width * self.k)
        edge = D & ~A
        layer = np.zeros_like(self.img)
        layer[edge, :3] = hexc(color) if isinstance(color, str) else color
        layer[edge, 3] = 255
        base = self.img.copy()
        base[edge] = layer[edge]
        self.img = base
        return self

    def image(self):
        return Image.fromarray(self.img, 'RGBA')


def ik2(hip, foot, l1, l2, bend=1):
    """IK dua tulang. bend=+1: sendi menekuk ke arah +x."""
    hip = np.array(hip, float); foot = np.array(foot, float)
    d = foot - hip
    dist = np.linalg.norm(d)
    dist = min(dist, l1 + l2 - 0.01)
    dist = max(dist, abs(l1 - l2) + 0.01)
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(l1 * l1 - a * a, 0))
    u = d / (np.linalg.norm(d) + 1e-9)
    mid = hip + u * a
    n = np.array([-u[1], u[0]])
    if n[0] * bend < 0:
        n = -n
    knee = mid + n * h
    foot = hip + u * dist if np.linalg.norm(foot - hip) > l1 + l2 else foot
    return knee, foot


def strip(frames):
    """Gabungkan daftar Image RGBA menjadi satu strip horizontal."""
    w, h = frames[0].size
    s = Image.new('RGBA', (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def hue_shift(img, deg=0, sat=1.0, val=1.0):
    import colorsys
    a = np.array(img).astype(np.float32) / 255.0
    rgb = a[..., :3]
    mx = rgb.max(-1); mn = rgb.min(-1)
    df = mx - mn
    h = np.zeros_like(mx)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    m = df > 1e-6
    rc = (mx == r) & m; gc = (mx == g) & m & ~rc; bc = m & ~rc & ~gc
    h[rc] = ((g - b)[rc] / df[rc]) % 6
    h[gc] = ((b - r)[gc] / df[gc]) + 2
    h[bc] = ((r - g)[bc] / df[bc]) + 4
    h = (h / 6.0 + deg / 360.0) % 1.0
    s = np.where(mx > 0, df / np.maximum(mx, 1e-6), 0) * sat
    s = np.clip(s, 0, 1)
    v = np.clip(mx * val, 0, 1)
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p = v * (1 - s); q = v * (1 - f * s); t = v * (1 - (1 - f) * s)
    out = np.zeros_like(rgb)
    for k, (R, G, B) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        sel = i == k
        out[..., 0][sel] = R[sel]; out[..., 1][sel] = G[sel]; out[..., 2][sel] = B[sel]
    a[..., :3] = out
    return Image.fromarray((a * 255).astype(np.uint8), 'RGBA')


def _bayer4():
    return np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 - 0.5


def detail_pass(img, strength=1.0, seed=7, grain=0.09, rim=0.20, volume=0.22):
    """Volume + grain material + rim light + dither pada sprite RGBA."""
    a = np.array(img).astype(np.float32)
    H, W = a.shape[:2]
    A = a[..., 3] > 100
    if not A.any():
        return img
    rgb = a[..., :3].copy()
    rng = np.random.RandomState(seed)
    def blocks(bs):
        n = rng.rand(H // bs + 2, W // bs + 2)
        return np.kron(n, np.ones((bs, bs)))[:H, :W]
    g = (blocks(2) - 0.5) * grain + (blocks(4) - 0.5) * grain * 0.9
    inner = ndi.binary_erosion(A, iterations=3)
    dist = ndi.distance_transform_edt(A)
    scale = max(4.0, 0.16 * math.sqrt(A.sum()))
    vol = np.clip(dist / scale, 0, 1)
    sm = ndi.gaussian_filter(dist, 2.0)
    gy, gx = np.gradient(sm)
    light = np.clip(0.7 * (gx + gy), -1, 1)
    mult = 1.0 + (vol - 0.6) * volume + light * 0.4 * volume
    mult = np.where(inner, mult + g, mult)
    rgb *= mult[..., None]
    e_tl = A & ~ndi.binary_erosion(A, structure=np.array([[0, 0, 0], [0, 1, 1], [0, 1, 1]]), iterations=2, border_value=0)
    e_br = A & ~ndi.binary_erosion(A, structure=np.array([[1, 1, 0], [1, 1, 0], [0, 0, 0]]), iterations=2, border_value=0)
    outl = A & ~ndi.binary_erosion(A, iterations=2)
    m1 = e_tl & ~outl & (light < -0.05)
    rgb[m1] = rgb[m1] * (1 - rim) + np.array((255, 236, 205), np.float32) * rim
    m2 = e_br & ~outl & (light > 0.05)
    rgb[m2] = rgb[m2] * (1 - rim * 0.55) + np.array((60, 80, 140), np.float32) * rim * 0.55
    bay = np.tile(_bayer4(), (H // 4 + 1, W // 4 + 1))[:H, :W]
    q = 14.0
    rgb = np.round((rgb + bay[..., None] * q * 0.8) / q) * q
    a[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')
