"""Membuat ulang SEMUA sprite pahlawan (katana + Starscourge Greatsword) beserta data posisi pedang/kepala.
Jalankan: python3 tools/make_hero_only.py   (butuh Pillow, numpy, scipy)"""
import os
import artlib
import art_hero
artlib.set_scale(2)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
hero = art_hero.export_all(os.path.join(ROOT, 'assets'), os.path.join(ROOT, 'scripts'))
print('hero selesai:', hero['anims'])
