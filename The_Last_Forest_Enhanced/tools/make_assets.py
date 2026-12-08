"""Membuat seluruh aset gambar game. Jalankan: python3 tools/make_assets.py"""
import os, json, math
from PIL import Image
import artlib
from artlib import strip, hue_shift, detail_pass
import art_hero, art_enemies, art_bosses, art_bg, art_radahn
artlib.set_scale(2)

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
A = os.path.join(ROOT, 'assets')
for d in ('hero', 'enemies', 'bosses'):
    os.makedirs(os.path.join(A, d), exist_ok=True)

# ---- hero (katana + Starscourge Greatsword, data posisi pedang/kepala) -> lihat art_hero.export_all
data = {}
data['HERO'] = art_hero.export_all(A, os.path.join(ROOT, 'scripts'))

# ---- musuh (3 tema)
E = art_enemies.build_all()
en = {}
for kind, anims in E.items():
    sp = art_enemies.SPEC[kind]
    en[kind] = dict(cell=list(sp['cell']), foot=list(sp['foot']), anims={a: len(f) for a, f in anims.items()})
    for var, tf in art_enemies.VARIANTS.items():
        for a, frames in anims.items():
            st = strip([detail_pass(f, seed=9) for f in frames])
            if tf is not None:
                st = hue_shift(st, *tf[kind])
            st.save(f'{A}/enemies/{kind}_{var}_{a}.png')
data['ENEMY'] = en

# ---- boss lama (Warden/Colossus/King) tetap skala 1
artlib.set_scale(1)
w = art_bosses.warden_parts(); c = art_bosses.colossus_parts(); k = art_bosses.king_parts()
for n, im in w.items(): im.save(f'{A}/bosses/warden_{n}.png')
for n, im in c.items(): im.save(f'{A}/bosses/colossus_{n}.png')
for n, im in k.items(): im.save(f'{A}/bosses/king_{n}.png')
data['BOSS'] = dict(
    warden=dict(body=[art_bosses.W1, art_bosses.H1], foot=list(art_bosses.FOOT1), arm_pivot=list(art_bosses.WARDEN_ARM_PIVOT), shoulder=list(art_bosses.WARDEN_SHOULDER)),
    colossus=dict(body=[art_bosses.W2, art_bosses.H2], foot=list(art_bosses.FOOT2), arm_pivot=list(art_bosses.COLOSSUS_ARM_PIVOT), shoulder=list(art_bosses.COLOSSUS_SHOULDER)),
    king=dict(body=[art_bosses.W3, art_bosses.H3], foot=list(art_bosses.FOOT3), sword_pivot=list(art_bosses.KING_SWORD_PIVOT)),
)

artlib.set_scale(2)
# ---- boss baru: Radahn + Maliketh + Tree Sentinel
BI, BMETA = art_radahn.build()
for n, im in BI.items(): im.save(f'{A}/bosses/{n}.png')
data['BOSS2'] = BMETA

# ---- latar
art_bg.save_all(A)
import art_menu
art_menu.OUT = os.path.join(A, 'menu'); os.makedirs(art_menu.OUT, exist_ok=True)
art_menu.make_sky(); art_menu.make_mountains(); art_menu.make_hills(); art_menu.make_grass(); art_menu.make_ground(); art_menu.make_mound(); art_menu.make_sword(); art_menu.write_data()

# ---- data untuk GDScript
def gd(v, ind=0):
    if isinstance(v, dict):
        return '{' + ', '.join(f'"{k}": {gd(x)}' for k, x in v.items()) + '}'
    if isinstance(v, (list, tuple)):
        if len(v) == 2 and all(isinstance(i, (int, float)) for i in v):
            return f'Vector2({v[0]}, {v[1]})'
        return '[' + ', '.join(gd(x) for x in v) + ']'
    return str(v)
with open(os.path.join(ROOT, 'scripts', 'art_data.gd'), 'w') as f:
    f.write('extends RefCounted\n# DIHASILKAN OTOMATIS oleh tools/make_assets.py — jangan diedit manual.\n\nconst ART_K := 2   # sprite hero/musuh/boss baru berskala 2x (dirender 0.5x)\n')
    for name, v in data.items():
        f.write(f'const {name} := {gd(v)}\n')
print('selesai')
