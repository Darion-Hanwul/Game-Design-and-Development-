"""Membuat sprite THE HOLLOW KING (bayangan bungkuk bermata putih, lengan cakar panjang).
Hasil: assets/bosses/king_body.png (300x380) dan assets/bosses/king_arm.png (200x120).
Sprite menghadap KIRI. Digambar di resolusi rendah lalu diperbesar 2x (nearest) agar tampak pixel-art."""
import random, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

random.seed(11)
BODY = (9, 15, 19, 255)
MID = (14, 24, 30, 255)
RIM = (46, 150, 150, 255)
GLOW = (110, 255, 245)


def rim_light(layer, depth=2, color=RIM):
    a = layer.split()[3]
    shifted = ImageChops.offset(a, depth, depth)
    edge = ImageChops.subtract(a, shifted)
    edge = edge.point(lambda v: 255 if v > 40 else 0)
    col = Image.new('RGBA', layer.size, color)
    out = layer.copy()
    out.paste(col, (0, 0), edge)
    return out


def outer_glow(layer, color=(30, 140, 140), radius=5, strength=0.55):
    a = layer.split()[3].filter(ImageFilter.GaussianBlur(radius))
    a = a.point(lambda v: int(v * strength))
    glow = Image.new('RGBA', layer.size, color + (0,))
    glow.putalpha(a)
    return Image.alpha_composite(glow, layer)


def jag(draw, pts, spikes=1, color=BODY, ln=(5, 12)):
    # tambahkan duri bulu di sepanjang sisi poligon
    for i in range(len(pts)):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % len(pts)]
        n = max(1, int(math.dist((x0, y0), (x1, y1)) / 7))
        for k in range(n):
            t = (k + random.random()) / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            dx, dy = (y1 - y0), -(x1 - x0)
            d = math.hypot(dx, dy) or 1
            dx, dy = dx / d * spikes, dy / d * spikes
            L = random.uniform(*ln)
            tipx, tipy = x + dx * L + random.uniform(-2, 2), y + dy * L + random.uniform(-2, 2)
            draw.polygon([(x - 2, y - 1), (tipx, tipy), (x + 2, y + 1)], fill=color)


def make_body():
    W, H = 150, 190
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # kaki belakang & depan (digitigrade)
    for pts, w in [([(104, 122), (124, 146), (120, 168), (134, 186)], 6), ([(98, 120), (112, 146), (100, 168), (86, 186)], 7)]:
        d.line(pts, fill=BODY, width=w, joint='curve')
        for p in pts[1:3]:
            d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=BODY)
        x, y = pts[-1]
        d.polygon([(x - 9, y - 1), (x + 4, y - 4), (x + 6, y)], fill=BODY)
    # lengan belakang menggantung
    d.line([(94, 70), (112, 94), (120, 116)], fill=MID, width=5, joint='curve')
    for dx in (-3, 0, 3):
        d.line([(120, 116), (122 + dx, 130)], fill=BODY, width=2)
    # jubah compang-camping
    for x in range(70, 106, 5):
        h = random.randint(42, 74)
        d.polygon([(x, 92), (x + 6, 92), (x + 3 + random.randint(-3, 3), 92 + h)], fill=MID)
    # badan bungkuk
    torso = [(48, 70), (66, 48), (96, 58), (118, 100), (112, 128), (84, 120), (60, 94)]
    d.polygon(torso, fill=BODY)
    jag(d, [(66, 48), (96, 58), (118, 100), (112, 128)], spikes=1, ln=(5, 14))
    jag(d, [(48, 70), (66, 48)], spikes=1, ln=(3, 8))
    # kepala memanjang menunduk
    head = [(18, 72), (32, 56), (52, 58), (62, 70), (54, 86), (34, 90), (22, 82)]
    d.polygon(head, fill=BODY)
    jag(d, [(32, 56), (52, 58), (62, 70)], spikes=1, ln=(4, 10))
    # tanduk / sulur ke belakang
    d.line([(40, 57), (56, 40), (78, 34)], fill=BODY, width=3, joint='curve')
    d.line([(48, 58), (66, 46), (92, 44)], fill=BODY, width=2, joint='curve')
    d.line([(24, 70), (14, 60), (10, 48)], fill=BODY, width=2)
    img = rim_light(img)
    img = outer_glow(img)
    d = ImageDraw.Draw(img)
    # mata + mulut bersinar
    eye_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    e = ImageDraw.Draw(eye_layer)
    e.polygon([(24, 68), (38, 63), (40, 67), (26, 72)], fill=GLOW + (255,))
    e.polygon([(41, 63), (50, 62), (51, 65), (42, 66)], fill=GLOW + (255,))
    e.line([(22, 80), (30, 84), (42, 85), (52, 82)], fill=GLOW + (255,), width=2)
    for x in range(26, 50, 5):
        e.line([(x, 82), (x + 1, 87)], fill=GLOW + (230,), width=1)
    halo = eye_layer.filter(ImageFilter.GaussianBlur(3))
    halo.putalpha(halo.split()[3].point(lambda v: min(255, v * 2)))
    img = Image.alpha_composite(img, halo)
    img = Image.alpha_composite(img, eye_layer)
    return img.resize((W * 2, H * 2), Image.NEAREST)


def make_arm():
    W, H = 100, 60
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # lengan panjang kurus (bahu di kanan)
    d.line([(94, 24), (74, 30), (58, 34), (40, 30), (26, 30)], fill=BODY, width=6, joint='curve')
    d.polygon([(96, 18), (84, 22), (84, 34), (96, 34)], fill=BODY)
    jag(d, [(96, 18), (84, 22), (70, 28)], spikes=1, ln=(3, 7))
    d.ellipse([54, 30, 62, 38], fill=BODY)  # siku
    # telapak + jari bercakar
    d.ellipse([16, 24, 30, 38], fill=BODY)
    claws = [[(18, 26), (8, 20), (2, 14), (0, 8)], [(16, 30), (6, 30), (0, 28), (-2, 22)],
             [(17, 34), (8, 38), (3, 44), (2, 52)], [(21, 37), (14, 44), (12, 52), (13, 58)],
             [(24, 24), (20, 14), (22, 6)]]
    for c in claws:
        d.line(c, fill=BODY, width=3, joint='curve')
    img = rim_light(img)
    d = ImageDraw.Draw(img)
    for c in claws:
        x, y = c[-1]
        d.line([(x, y), (x + (c[-2][0] - x) * 0.4, y + (c[-2][1] - y) * 0.4)], fill=(200, 250, 245, 255), width=1)
    img = outer_glow(img, radius=3, strength=0.5)
    return img.resize((W * 2, H * 2), Image.NEAREST)


make_body().save('assets/bosses/king_body.png')
make_arm().save('assets/bosses/king_arm.png')
print('ok')
