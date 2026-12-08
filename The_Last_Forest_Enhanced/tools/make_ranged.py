"""Membuat HANYA sprite archer & mage (tanpa mengulang seluruh aset). Jalankan: python3 tools/make_ranged.py"""
import os
import artlib
from artlib import strip, hue_shift, detail_pass
import art_enemies
artlib.set_scale(2)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
A = os.path.join(ROOT, 'assets')
out = {}
for kind in ('archer', 'mage'):
    sp = art_enemies.SPEC[kind]
    anims = {a: [sp['fn'](a, i, n) for i in range(n)] for a, n in sp['anims'].items()}
    out[kind] = dict(cell=sp['cell'], foot=sp['foot'], anims=sp['anims'])
    for var, tf in art_enemies.VARIANTS.items():
        for a, frames in anims.items():
            st = strip([detail_pass(f, seed=9) for f in frames])
            if tf is not None:
                st = hue_shift(st, *tf[kind])
            st.save(f'{A}/enemies/{kind}_{var}_{a}.png')
print(out)
