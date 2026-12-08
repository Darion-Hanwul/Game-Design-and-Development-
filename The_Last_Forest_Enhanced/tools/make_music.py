"""Generator musik latar ORISINAL (sintesis numpy) — satu lagu per stage, loop mulus.
Jalankan: python3 tools/make_music.py   (butuh numpy, scipy, ffmpeg)
Lagu-lagu ini bergaya/bersuasana seperti genre soundtrack game (RPG pedesaan, hutan gelap, gua kristal, rawa, epik, void),
tetapi BUKAN salinan lagu game komersial mana pun."""
import os, subprocess, wave
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'music')
SCALES = {
    'major': [0, 2, 4, 5, 7, 9, 11], 'minor': [0, 2, 3, 5, 7, 8, 10], 'dorian': [0, 2, 3, 5, 7, 9, 10],
    'phrygian': [0, 1, 3, 5, 7, 8, 10], 'lydian': [0, 2, 4, 6, 7, 9, 11], 'harmonic': [0, 2, 3, 5, 7, 8, 11],
    'pent': [0, 2, 4, 7, 9], 'locrian': [0, 1, 3, 5, 6, 8, 10],
    'in': [0, 1, 5, 7, 8], 'yo': [0, 2, 5, 7, 9], 'hira': [0, 2, 3, 7, 8],   # skala tradisional Jepang (miyako-bushi, yo, hirajoshi)
}
mf = lambda m: 440.0 * 2 ** ((m - 69) / 12.0)


def tt(d): return np.arange(int(d * SR)) / SR
def env(n, a, r):
    e = np.ones(n); na = max(1, int(a * SR)); nr = max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, min(na, n)); e[-nr:] *= np.linspace(1, 0, min(nr, n)); return e
def lp(x, fc, order=2):
    return sosfilt(butter(order, min(fc, SR * 0.45), 'low', fs=SR, output='sos'), x)
def hp(x, fc, order=2):
    return sosfilt(butter(order, fc, 'high', fs=SR, output='sos'), x)

# ---------------------------------------------------------------- instrumen
def pad(f, d, rng, bright=0.5):
    t = tt(d); y = np.zeros_like(t)
    for det in (-0.07, 0.0, 0.08):
        ff = f * (1 + det * 0.01 * 3) * 1.0
        for k in range(1, 8):
            y += np.sin(2 * np.pi * ff * k * t + rng.random() * 6.28) / (k ** (1.6 - bright)) * 0.3
    y *= 1 + 0.06 * np.sin(2 * np.pi * 0.2 * t + rng.random() * 6)
    return y * env(len(t), min(1.4, d * 0.4), min(1.6, d * 0.45))
def pluck(f, d=1.6):
    t = tt(d); y = np.zeros_like(t)
    for k in range(1, 9):
        y += np.sin(2 * np.pi * f * k * t) * np.exp(-t * (2.2 + k * 1.8)) / k
    return y * 0.9
def bell(f, d=3.0, idx=2.5):
    t = tt(d)
    return np.sin(2 * np.pi * f * t + idx * np.exp(-3 * t) * np.sin(2 * np.pi * f * 3.5 * t)) * np.exp(-1.1 * t) * 0.7
def flute(f, d, rng):
    t = tt(d); vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 2)
    y = np.sin(2 * np.pi * f * vib * t) + 0.25 * np.sin(2 * np.pi * 2 * f * vib * t) + 0.08 * np.sin(2 * np.pi * 3 * f * t)
    br = hp(rng.standard_normal(len(t)), 2200) * 0.05
    return (y * 0.55 + br) * env(len(t), 0.09, min(0.35, d * 0.4))
def brass(f, d):
    t = tt(d); y = np.zeros_like(t)
    for k in range(1, 12):
        y += np.sin(2 * np.pi * f * k * t) / k * (0.6 + 0.4 * np.minimum(1, t * 3))
    return lp(y, 2400) * 0.4 * env(len(t), 0.22, min(0.5, d * 0.4))
def choir(f, d, rng):
    t = tt(d); y = np.zeros_like(t)
    for det in (-0.012, 0.0, 0.011):
        ff = f * (1 + det)
        for k in range(1, 20):
            fk = ff * k
            w = np.exp(-((fk - 800) / 300) ** 2) + 0.7 * np.exp(-((fk - 1150) / 350) ** 2) + 0.25 * np.exp(-((fk - 2800) / 500) ** 2) + 0.05
            y += np.sin(2 * np.pi * fk * t * (1 + 0.003 * np.sin(2 * np.pi * 4.6 * t)) + rng.random() * 6.28) * w / k ** 0.5 * 0.1
    return y * env(len(t), min(1.8, d * 0.4), min(1.8, d * 0.45))
def drone(f, d, rng, wob=0.0):
    t = tt(d)
    y = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * 2 * f * t + 0.5) + 0.25 * np.sin(2 * np.pi * 3.01 * f * t)
    y *= 0.8 + 0.2 * np.sin(2 * np.pi * (0.13 + wob) * t + rng.random() * 6)
    return y * env(len(t), min(2.5, d * 0.3), min(2.5, d * 0.3)) * 0.5
def marimba(f, d=1.4):
    t = tt(d)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 5.0) + 0.38 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 20) + 0.12 * np.sin(2 * np.pi * 9.2 * f * t) * np.exp(-t * 40)
    return y * 0.95
def kalimba(f, d=2.0):
    t = tt(d)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.0) + 0.45 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t * 13) + 0.15 * np.sin(2 * np.pi * 8.3 * f * t) * np.exp(-t * 25)
    return y * 0.9
def piano(f, d=2.6):
    t = tt(d); y = np.zeros_like(t)
    for k in range(1, 9):
        y += np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) * np.exp(-t * (1.1 + 0.9 * k)) / (k ** 1.1)
    y += lp(np.random.default_rng(int(f)).standard_normal(len(t)), 2500) * np.exp(-t * 60) * 0.08
    return y * 0.9
def strings(f, d, rng):
    t = tt(d); y = np.zeros_like(t)
    for det in (-0.006, 0.0, 0.007):
        ff = f * (1 + det)
        for k in range(1, 13):
            y += np.sin(2 * np.pi * ff * k * t * (1 + 0.002 * np.sin(2 * np.pi * 5.1 * t)) + rng.random() * 6.28) / k
    return lp(y, 2600) * 0.12 * env(len(t), min(1.0, d * 0.35), min(1.4, d * 0.4))
def koto(f, d=2.4):
    t = tt(d); bend = 1 + 0.012 * np.exp(-t * 25); y = np.zeros_like(t)
    for k in range(1, 7):
        y += np.sin(2 * np.pi * f * k * bend * t) * np.exp(-t * (1.6 + k * 1.4)) / k ** 0.9
    y += hp(np.random.default_rng(int(f)).standard_normal(len(t)), 3000) * np.exp(-t * 90) * 0.12
    return y * 0.9
def shaku(f, d, rng):
    t = tt(d); scoop = 1 - 0.03 * np.exp(-t * 14); vib = 1 + 0.008 * np.sin(2 * np.pi * 5.0 * t) * np.minimum(1, t * 1.5)
    y = np.sin(2 * np.pi * f * scoop * vib * t) + 0.18 * np.sin(2 * np.pi * 2 * f * vib * t) + 0.05 * np.sin(2 * np.pi * 3 * f * t)
    breath = lp(hp(rng.standard_normal(len(t)), 800), 4500) * 0.2 * (0.6 + 0.4 * np.exp(-t * 3))
    return (y * 0.5 + breath) * env(len(t), 0.12, min(0.4, d * 0.4))
def square(f, d, duty=0.5, vol=0.3):
    t = tt(d); y = np.where((f * t) % 1.0 < duty, 1.0, -1.0) * vol
    return y * env(len(t), 0.004, min(0.09, d * 0.5)) * (0.75 + 0.25 * np.exp(-t * 6))
def tri(f, d, vol=0.5):
    t = tt(d); y = (2 * np.abs(2 * ((f * t) % 1.0) - 1) - 1) * vol
    return np.round(y * 8) / 8 * env(len(t), 0.004, min(0.06, d * 0.5))
def chip_kick():
    t = tt(0.16); f = 40 + 160 * np.exp(-t * 40)
    return np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t * 20) * 0.5
def chip_snare():
    t = tt(0.14); return np.sign(np.random.default_rng(2).standard_normal(len(t))) * np.exp(-t * 28) * 0.35
def chip_hat():
    t = tt(0.04); return np.sign(np.random.default_rng(4).standard_normal(len(t))) * np.exp(-t * 90) * 0.18
def bongo(vol=0.6):
    t = tt(0.28); f = 110 + 90 * np.exp(-t * 22)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 15)
    y += hp(np.random.default_rng(5).standard_normal(len(t)), 1800) * np.exp(-t * 70) * 0.25
    return y * vol
def kick(vol=1.0):
    t = tt(0.4); f = 45 + 110 * np.exp(-t * 28)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * vol
def taiko(vol=1.0, rng=None):
    t = tt(1.4); f = 52 + 70 * np.exp(-t * 14)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2)
    n = lp(np.random.default_rng(3).standard_normal(len(t)), 900) * np.exp(-t * 30) * 0.6
    return (y + n) * vol
def hat(vol=0.3, rng=None):
    t = tt(0.09); r = np.random.default_rng(int(vol * 1000))
    return hp(r.standard_normal(len(t)), 7000) * np.exp(-t * 55) * vol
def shaker(vol=0.2):
    t = tt(0.16); r = np.random.default_rng(7)
    return hp(r.standard_normal(len(t)), 4500) * np.exp(-((t - 0.05) / 0.05) ** 2) * vol
def drip(vol=0.4):
    t = tt(0.18); f = 1500 * np.exp(-t * 6) + 380
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 20) * vol
def wind(d, rng, vol=0.25, fc=700):
    n = lp(rng.standard_normal(int(d * SR)), fc, 2)
    t = tt(d); return n * (0.5 + 0.5 * np.sin(2 * np.pi * (1.0 / d) * 2 * t + 1.0)) * vol * 6

# ---------------------------------------------------------------- mesin komposisi
def chord_notes(scale, root, deg, n=3):
    sc = SCALES[scale]; out = []
    for i in range(n):
        idx = deg + i * 2; octv, k = divmod(idx, len(sc)); out.append(root + sc[k] + 12 * octv)
    return out

def place(buf, x, start):
    i = int(start * SR)
    if i >= len(buf): return
    x = x[: len(buf) - i]; buf[i:i + len(x)] += x

def render(spec, seed):
    rng = np.random.default_rng(seed); r2 = np.random.default_rng(seed + 1)
    bpm = spec['bpm']; bars = spec['bars']; beat = 60.0 / bpm; bar = beat * 4
    total = bars * bar; N = int(total * SR)
    L = np.zeros(N + int(6 * SR)); R = np.zeros_like(L)
    sc = spec['scale']; root = spec['root']; prog = spec['prog']
    def add(x, start, pan=0.0, vol=1.0):
        gl = vol * np.sqrt(0.5 * (1 - pan)); gr = vol * np.sqrt(0.5 * (1 + pan))
        place(L, x * gl, start); place(R, x * gr, start)
    for lay in spec['layers']:
        kind = lay['k']; vol = lay.get('v', 1.0); pan = lay.get('pan', 0.0)
        oct_ = lay.get('oct', 0)
        for b in range(bars):
            deg = prog[b % len(prog)]; t0 = b * bar
            ch = chord_notes(sc, root + 12 * oct_, deg, lay.get('n', 3))
            if kind == 'pad':
                span = lay.get('span', 1)
                if b % span == 0:
                    for m in ch: add(pad(mf(m), bar * span + 1.5, rng, lay.get('bright', 0.5)), t0, pan + rng.uniform(-0.3, 0.3), vol * 0.35)
            elif kind == 'strings':
                span = lay.get('span', 2)
                if b % span == 0:
                    for m in ch: add(strings(mf(m), bar * span + 1.2, rng), t0, pan + rng.uniform(-0.5, 0.5), vol)
            elif kind == 'choir':
                span = lay.get('span', 2)
                if b % span == 0:
                    for m in ch: add(choir(mf(m), bar * span + 1.0, rng), t0, rng.uniform(-0.4, 0.4), vol)
            elif kind == 'bass':
                m = ch[0] - 12
                if lay.get('pulse', False):
                    for i in range(8): add(drone(mf(m), beat * 0.6, rng) * env(int(beat * 0.6 * SR), 0.01, 0.2), t0 + i * beat / 2, 0, vol * 0.9)
                else: add(drone(mf(m), bar + 0.4, rng, 0.0), t0, 0, vol)
            elif kind == 'bass_tri':
                m = ch[0] - 12
                for i in range(8):
                    add(tri(mf(m + (7 if i % 4 == 3 else 0)), beat * 0.45), t0 + i * beat / 2, 0, vol * 0.8)
            elif kind == 'drone':
                if b % lay.get('span', 4) == 0: add(drone(mf(root - 24 + SCALES[sc][deg % len(SCALES[sc])]), bar * lay.get('span', 4) + 2, rng, lay.get('wob', 0.0)), t0, 0, vol)
            elif kind in ('arp_pluck', 'arp_bell', 'arp_marimba', 'arp_kalimba', 'arp_piano', 'arp_koto', 'arp_square'):
                step = lay.get('step', 0.5); steps = int(4 / step)
                pat = lay.get('pat', [0, 1, 2, 1])
                for i in range(steps):
                    if r2.random() < lay.get('skip', 0.0): continue
                    m = ch[pat[i % len(pat)] % len(ch)] + 12 * lay.get('up', 1)
                    x = {'arp_pluck': lambda: pluck(mf(m)), 'arp_bell': lambda: bell(mf(m), 3.0, lay.get('idx', 2.2)),
                         'arp_marimba': lambda: marimba(mf(m)), 'arp_kalimba': lambda: kalimba(mf(m)), 'arp_piano': lambda: piano(mf(m), 2.2),
                         'arp_koto': lambda: koto(mf(m)), 'arp_square': lambda: square(mf(m), 0.2, 0.25, 0.22)}[kind]()
                    add(x, t0 + i * step * beat, pan + 0.3 * np.sin(i), vol * 0.55)
            elif kind in ('mel_flute', 'mel_bell', 'mel_pluck', 'mel_brass', 'mel_marimba', 'mel_kalimba', 'mel_piano', 'mel_strings', 'mel_koto', 'mel_shaku', 'mel_square'):
                # frasa 2 bar: motif acak berseed, mendekati nada akor
                if b % 2 == 0:
                    pos = 0.0; lastdeg = deg + 2
                    while pos < 8 - 0.01:
                        if r2.random() < lay.get('rest', 0.25): pos += lay.get('unit', 1.0); continue
                        lastdeg = int(np.clip(lastdeg + r2.choice([-2, -1, -1, 0, 1, 1, 2]), deg - 1, deg + 6))
                        octv, k = divmod(lastdeg, len(SCALES[sc])); m = root + 12 * (oct_ + 1) + SCALES[sc][k] + 12 * octv
                        du = float(r2.choice(lay.get('durs', [1.0, 1.0, 2.0]))); du = min(du, 8 - pos)
                        dd = du * beat * 1.05
                        x = {'mel_flute': lambda: flute(mf(m), dd + 0.2, rng), 'mel_bell': lambda: bell(mf(m), 2.6),
                             'mel_pluck': lambda: pluck(mf(m), 1.4), 'mel_brass': lambda: brass(mf(m), dd + 0.1),
                             'mel_marimba': lambda: marimba(mf(m), 1.6), 'mel_kalimba': lambda: kalimba(mf(m), 2.2),
                             'mel_piano': lambda: piano(mf(m), 3.0), 'mel_strings': lambda: strings(mf(m), dd + 0.5, rng),
                             'mel_koto': lambda: koto(mf(m), 2.6), 'mel_shaku': lambda: shaku(mf(m), dd + 0.3, rng),
                             'mel_square': lambda: square(mf(m), dd, lay.get('duty', 0.5), 0.4)}[kind]()
                        add(x, t0 + pos * beat, pan, vol * 0.5); pos += du
            elif kind == 'drums':
                style = lay.get('style', 'soft')
                for i in range(4):
                    tb = t0 + i * beat
                    if style == 'taiko':
                        if i in (0, 2) or (lay.get('dense') and i == 3): add(taiko(0.9 if i == 0 else 0.6), tb, 0, vol)
                        if lay.get('dense'): add(taiko(0.35), tb + beat * 0.5, 0, vol * 0.7)
                    elif style == 'drive':
                        add(kick(0.9), tb, 0, vol); add(hat(0.28), tb + beat * 0.5, 0.2, vol); add(taiko(0.4), tb + beat * 0.75, 0, vol * 0.5)
                        if i % 2 == 1: add(taiko(0.8), tb, 0, vol)
                    elif style == 'folk':
                        add(shaker(0.22), tb, 0.3, vol); add(shaker(0.14), tb + beat * 0.5, -0.3, vol)
                        if i in (0, 2): add(kick(0.35), tb, 0, vol)
                    elif style == 'tribal':
                        if i in (0, 2): add(bongo(0.7), tb, -0.2, vol)
                        add(bongo(0.38), tb + beat * 0.5, 0.25, vol)
                        if lay.get('dense') and i in (1, 3): add(taiko(0.55), tb, 0, vol)
                    elif style == 'chip':
                        if i in (0, 2): add(chip_kick(), tb, 0, vol)
                        if i in (1, 3): add(chip_snare(), tb, 0, vol * 0.8)
                        add(chip_hat(), tb + beat * 0.5, 0.2, vol * 0.8)
                    elif style == 'soft':
                        if i == 0: add(kick(0.3), tb, 0, vol)
            elif kind == 'drips':
                for _ in range(lay.get('count', 3)):
                    add(drip(r2.uniform(0.15, 0.4)), t0 + r2.uniform(0, bar), r2.uniform(-0.8, 0.8), vol)
            elif kind == 'wind':
                if b % 4 == 0: add(wind(bar * 4, rng, 0.2, lay.get('fc', 700)), t0, 0, vol)
    # reverb ruang (IR: derau meluruh) + gabung ekor ke awal => loop mulus
    wet = spec.get('rev', 0.3); rt = spec.get('rt', 2.6)
    ir_t = np.arange(int(rt * SR)) / SR; irr = np.random.default_rng(11)
    ir = lp(irr.standard_normal(len(ir_t)), 5000) * np.exp(-ir_t * (6.9 / rt)); ir /= np.sqrt(np.sum(ir ** 2)) * 1.0
    ir2 = lp(irr.standard_normal(len(ir_t)), 4200) * np.exp(-ir_t * (6.9 / rt)); ir2 /= np.sqrt(np.sum(ir2 ** 2))
    L2 = fftconvolve(L, ir)[: len(L) + 0]; R2 = fftconvolve(R, ir2)[: len(R) + 0]
    L = L * (1 - wet * 0.5) + L2 * wet * 0.9; R = R * (1 - wet * 0.5) + R2 * wet * 0.9
    outL = L[:N].copy(); outR = R[:N].copy(); tail = len(L) - N
    outL[:min(tail, N)] += L[N:N + min(tail, N)]; outR[:min(tail, N)] += R[N:N + min(tail, N)]
    y = np.stack([outL, outR], 1)
    y = y - y.mean(0)
    y /= np.max(np.abs(y)) + 1e-9
    return (y * spec.get('gain', 0.8)).astype(np.float32)

TRACKS = {
  # Menu: tenang & megah (piano/harpa, pad, seruling)
  'menu': dict(bpm=66, bars=16, root=50, scale='dorian', prog=[0, 5, 3, 4], rev=0.42, rt=3.4, layers=[
      dict(k='pad', v=0.9, span=2, bright=0.3), dict(k='arp_bell', v=0.7, step=1.0, pat=[0, 1, 2, 1], up=1, idx=1.4),
      dict(k='mel_flute', v=0.9, rest=0.3, durs=[2, 2, 4, 1], oct=0), dict(k='bass', v=0.7)]),
  # Prolog / desa: hangat bernuansa folk
  'prolog': dict(bpm=92, bars=16, root=55, scale='pent', prog=[0, 2, 3, 1], rev=0.22, rt=1.8, layers=[
      dict(k='arp_pluck', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 1], up=1), dict(k='pad', v=0.5, span=2, bright=0.4),
      dict(k='mel_flute', v=0.9, rest=0.2, durs=[1, 1, 0.5, 2], oct=0), dict(k='drums', style='folk', v=0.8), dict(k='bass', v=0.6)]),
  # Stage 1 Greenwood: hutan tenang, seruling & harpa
  'stage_1': dict(bpm=76, bars=16, root=52, scale='dorian', prog=[0, 3, 4, 2], rev=0.38, rt=3.0, layers=[
      dict(k='pad', v=0.8, span=2, bright=0.35), dict(k='arp_pluck', v=0.7, step=1.0, pat=[0, 2, 1, 2], up=1),
      dict(k='mel_flute', v=1.0, rest=0.35, durs=[2, 1, 2, 4], oct=0), dict(k='wind', v=0.5), dict(k='bass', v=0.6)]),
  # Stage 2 Darkwood: gelap, drone & choir, bel jarang
  'stage_2': dict(bpm=58, bars=16, root=45, scale='phrygian', prog=[0, 1, 0, 6], rev=0.5, rt=4.0, layers=[
      dict(k='drone', v=0.9, span=4), dict(k='choir', v=0.8, span=2, n=3), dict(k='mel_bell', v=0.8, rest=0.55, durs=[2, 4], oct=0),
      dict(k='wind', v=0.7, fc=500), dict(k='drips', v=0.4, count=2)]),
  # Stage 3 Crystal Cavern: bel kaca, arpeggio berkilau
  'stage_3': dict(bpm=84, bars=16, root=53, scale='lydian', prog=[0, 4, 1, 3], rev=0.5, rt=3.6, layers=[
      dict(k='pad', v=0.6, span=2, bright=0.6), dict(k='arp_bell', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2, idx=2.8, skip=0.15),
      dict(k='mel_bell', v=0.8, rest=0.4, durs=[1, 2, 2], oct=0), dict(k='bass', v=0.55), dict(k='drips', v=0.25, count=2)]),
  # Stage 4 Swamp: aneh, tetesan, drone bergoyang
  'stage_4': dict(bpm=56, bars=12, root=45, scale='phrygian', prog=[0, 1, 5, 1], rev=0.5, rt=4.2, layers=[
      dict(k='drone', v=1.0, span=4, wob=0.07), dict(k='pad', v=0.6, span=2, bright=0.15), dict(k='mel_bell', v=0.8, rest=0.5, durs=[1, 2, 4], oct=-1, idx=4.0),
      dict(k='drips', v=0.7, count=4), dict(k='wind', v=0.6, fc=400)]),
  # Stage 5 Last Sanctuary: epik, choir + taiko + kuningan
  'stage_5': dict(bpm=108, bars=16, root=50, scale='harmonic', prog=[0, 5, 3, 4], rev=0.35, rt=3.0, layers=[
      dict(k='choir', v=1.0, span=2), dict(k='pad', v=0.5, span=2, bright=0.5), dict(k='drums', style='taiko', v=1.0, dense=True),
      dict(k='bass', v=0.9, pulse=True), dict(k='mel_brass', v=0.9, rest=0.15, durs=[1, 2, 1, 0.5], oct=0), dict(k='arp_pluck', v=0.5, step=0.5, pat=[0, 1, 2, 1], up=1)]),
  # Stage 6 Abyss: void dalam
  'stage_6': dict(bpm=50, bars=12, root=47, scale='locrian', prog=[0, 1, 4, 1], rev=0.55, rt=5.0, layers=[
      dict(k='drone', v=1.0, span=4, wob=0.03), dict(k='choir', v=0.55, span=4, n=2), dict(k='mel_bell', v=0.6, rest=0.65, durs=[4, 2], oct=-1, idx=3.5),
      dict(k='wind', v=0.7, fc=350)]),
  # Boss (Tree Sentinel): drum perang, bass menderu, kuningan
  'boss_sentinel': dict(bpm=124, bars=16, root=52, scale='minor', prog=[0, 0, 5, 3], rev=0.25, rt=2.2, layers=[
      dict(k='drums', style='drive', v=1.0), dict(k='bass', v=1.0, pulse=True), dict(k='choir', v=0.6, span=2),
      dict(k='mel_brass', v=0.8, rest=0.3, durs=[0.5, 1, 1, 2], oct=0), dict(k='arp_pluck', v=0.5, step=0.25, pat=[0, 2, 1, 2], up=1)]),
}

PACKS = {
  # SPIRIT FOREST — etereal & hangat ala petualangan hutan roh: marimba, kalimba, seruling, paduan suara tanpa lirik, drum tangan
  'spirit': {
    'menu': dict(bpm=68, bars=12, root=50, scale='lydian', prog=[0, 4, 3, 1], rev=0.45, rt=3.6, layers=[
        dict(k='pad', v=0.7, span=2, bright=0.4), dict(k='arp_marimba', v=0.7, step=1.0, pat=[0, 1, 2, 1], up=1), dict(k='mel_flute', v=0.9, rest=0.3, durs=[2, 2, 4, 1]), dict(k='choir', v=0.5, span=4), dict(k='bass', v=0.5)]),
    'prolog': dict(bpm=96, bars=12, root=55, scale='pent', prog=[0, 2, 3, 1], rev=0.3, rt=2.4, layers=[
        dict(k='arp_kalimba', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 1], up=1), dict(k='mel_marimba', v=0.8, rest=0.25, durs=[1, 1, 0.5, 2]), dict(k='drums', style='tribal', v=0.7), dict(k='pad', v=0.4, span=2), dict(k='bass', v=0.5)]),
    'stage_1': dict(bpm=80, bars=12, root=52, scale='lydian', prog=[0, 3, 4, 2], rev=0.42, rt=3.2, layers=[
        dict(k='arp_marimba', v=0.7, step=0.5, pat=[0, 2, 1, 2], up=1, skip=0.2), dict(k='mel_flute', v=1.0, rest=0.35, durs=[2, 1, 2, 4]), dict(k='choir', v=0.5, span=4), dict(k='drums', style='tribal', v=0.45), dict(k='wind', v=0.4)]),
    'stage_2': dict(bpm=64, bars=12, root=47, scale='dorian', prog=[0, 5, 3, 4], rev=0.5, rt=4.0, layers=[
        dict(k='drone', v=0.8, span=4), dict(k='choir', v=0.8, span=2), dict(k='mel_kalimba', v=0.8, rest=0.5, durs=[2, 2, 4]), dict(k='drips', v=0.3, count=2), dict(k='wind', v=0.5, fc=500)]),
    'stage_3': dict(bpm=90, bars=12, root=53, scale='lydian', prog=[0, 4, 1, 3], rev=0.5, rt=3.6, layers=[
        dict(k='arp_kalimba', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2, skip=0.15), dict(k='mel_bell', v=0.7, rest=0.4, durs=[1, 2, 2]), dict(k='pad', v=0.6, span=2, bright=0.6), dict(k='choir', v=0.4, span=4)]),
    'stage_4': dict(bpm=60, bars=12, root=46, scale='phrygian', prog=[0, 1, 5, 1], rev=0.5, rt=4.2, layers=[
        dict(k='drone', v=0.9, span=4, wob=0.06), dict(k='choir', v=0.7, span=4, n=2), dict(k='mel_marimba', v=0.7, rest=0.5, durs=[1, 2, 4], oct=-1), dict(k='drips', v=0.6, count=4)]),
    'stage_5': dict(bpm=104, bars=12, root=50, scale='dorian', prog=[0, 5, 3, 4], rev=0.35, rt=3.0, layers=[
        dict(k='choir', v=1.0, span=2), dict(k='drums', style='tribal', v=0.9, dense=True), dict(k='arp_marimba', v=0.6, step=0.5, pat=[0, 1, 2, 1], up=1), dict(k='mel_flute', v=0.9, rest=0.2, durs=[1, 2, 1, 0.5]), dict(k='bass', v=0.8, pulse=True)]),
    'stage_6': dict(bpm=54, bars=12, root=47, scale='pent', prog=[0, 3, 1, 4], rev=0.55, rt=5.0, layers=[
        dict(k='drone', v=1.0, span=4, wob=0.03), dict(k='choir', v=0.6, span=4, n=2), dict(k='mel_bell', v=0.6, rest=0.6, durs=[4, 2], oct=-1), dict(k='wind', v=0.6, fc=380)]),
    'boss_sentinel': dict(bpm=118, bars=12, root=52, scale='minor', prog=[0, 0, 5, 3], rev=0.28, rt=2.4, layers=[
        dict(k='drums', style='tribal', v=1.0, dense=True), dict(k='bass', v=1.0, pulse=True), dict(k='choir', v=0.7, span=2), dict(k='mel_brass', v=0.7, rest=0.3, durs=[0.5, 1, 1, 2]), dict(k='arp_marimba', v=0.5, step=0.25, pat=[0, 2, 1, 2], up=1)]),
  },
  # MELANKOLIS — piano & gesek yang pilu, bergaya petualangan 2D yang sunyi dan indah
  'melankolis': {
    'menu': dict(bpm=60, bars=12, root=50, scale='minor', prog=[0, 5, 2, 6], rev=0.5, rt=3.8, layers=[
        dict(k='arp_piano', v=0.8, step=1.0, pat=[0, 1, 2, 1], up=1), dict(k='strings', v=0.8, span=2), dict(k='mel_piano', v=0.9, rest=0.35, durs=[2, 2, 4, 1])]),
    'prolog': dict(bpm=80, bars=12, root=53, scale='dorian', prog=[0, 2, 3, 1], rev=0.4, rt=3.0, layers=[
        dict(k='arp_piano', v=0.8, step=0.5, pat=[0, 1, 2, 1], up=1), dict(k='strings', v=0.6, span=2), dict(k='mel_strings', v=0.7, rest=0.3, durs=[2, 1, 2]), dict(k='bass', v=0.5)]),
    'stage_1': dict(bpm=72, bars=12, root=52, scale='minor', prog=[0, 3, 4, 2], rev=0.45, rt=3.4, layers=[
        dict(k='arp_piano', v=0.7, step=1.0, pat=[0, 2, 1, 2], up=1), dict(k='strings', v=0.7, span=2), dict(k='mel_piano', v=0.9, rest=0.4, durs=[2, 1, 2, 4]), dict(k='wind', v=0.3)]),
    'stage_2': dict(bpm=58, bars=12, root=45, scale='phrygian', prog=[0, 1, 0, 6], rev=0.55, rt=4.2, layers=[
        dict(k='strings', v=1.0, span=4, n=3), dict(k='mel_piano', v=0.7, rest=0.55, durs=[2, 4], oct=-1), dict(k='drone', v=0.6, span=4), dict(k='wind', v=0.5, fc=500)]),
    'stage_3': dict(bpm=78, bars=12, root=53, scale='lydian', prog=[0, 4, 1, 3], rev=0.55, rt=4.0, layers=[
        dict(k='arp_piano', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2, skip=0.15), dict(k='strings', v=0.6, span=2), dict(k='mel_bell', v=0.6, rest=0.5, durs=[2, 2])]),
    'stage_4': dict(bpm=54, bars=12, root=45, scale='locrian', prog=[0, 1, 5, 1], rev=0.55, rt=4.4, layers=[
        dict(k='strings', v=0.9, span=4, n=2), dict(k='mel_piano', v=0.6, rest=0.6, durs=[1, 2, 4], oct=-1), dict(k='drips', v=0.6, count=4), dict(k='drone', v=0.7, span=4, wob=0.07)]),
    'stage_5': dict(bpm=96, bars=12, root=50, scale='minor', prog=[0, 5, 3, 4], rev=0.4, rt=3.2, layers=[
        dict(k='strings', v=1.0, span=2), dict(k='arp_piano', v=0.7, step=0.5, pat=[0, 1, 2, 1], up=1), dict(k='mel_strings', v=0.9, rest=0.2, durs=[1, 2, 1, 0.5]), dict(k='drums', style='soft', v=0.8), dict(k='bass', v=0.8, pulse=True)]),
    'stage_6': dict(bpm=48, bars=12, root=47, scale='minor', prog=[0, 5, 6, 4], rev=0.6, rt=5.2, layers=[
        dict(k='strings', v=0.9, span=4, n=2), dict(k='mel_piano', v=0.5, rest=0.65, durs=[4, 2], oct=-1), dict(k='drone', v=0.8, span=4, wob=0.03)]),
    'boss_sentinel': dict(bpm=112, bars=12, root=50, scale='harmonic', prog=[0, 0, 5, 3], rev=0.3, rt=2.6, layers=[
        dict(k='strings', v=1.0, span=1), dict(k='drums', style='drive', v=0.9), dict(k='bass', v=0.9, pulse=True), dict(k='mel_strings', v=0.9, rest=0.2, durs=[0.5, 1, 1, 2]), dict(k='arp_piano', v=0.6, step=0.25, pat=[0, 2, 1, 2], up=1)]),
  },
  # EPIK — orkestra gelap bergaya RPG aksi berat: paduan suara, taiko, kuningan, gesek rendah
  'epik': {
    'menu': dict(bpm=62, bars=12, root=47, scale='harmonic', prog=[0, 5, 3, 4], rev=0.5, rt=4.0, layers=[
        dict(k='choir', v=0.9, span=2), dict(k='strings', v=0.7, span=2), dict(k='mel_brass', v=0.6, rest=0.5, durs=[2, 4], oct=-1), dict(k='drone', v=0.6, span=4)]),
    'prolog': dict(bpm=78, bars=12, root=50, scale='minor', prog=[0, 5, 2, 6], rev=0.4, rt=3.0, layers=[
        dict(k='strings', v=0.8, span=2), dict(k='mel_strings', v=0.8, rest=0.3, durs=[2, 1, 2]), dict(k='drums', style='taiko', v=0.5), dict(k='bass', v=0.6)]),
    'stage_1': dict(bpm=84, bars=12, root=48, scale='dorian', prog=[0, 3, 4, 2], rev=0.4, rt=3.2, layers=[
        dict(k='strings', v=0.8, span=2), dict(k='choir', v=0.6, span=4), dict(k='drums', style='taiko', v=0.55), dict(k='mel_brass', v=0.6, rest=0.45, durs=[2, 1, 2, 4]), dict(k='bass', v=0.7)]),
    'stage_2': dict(bpm=66, bars=12, root=43, scale='phrygian', prog=[0, 1, 0, 6], rev=0.5, rt=4.2, layers=[
        dict(k='drone', v=1.0, span=4), dict(k='choir', v=0.9, span=2), dict(k='drums', style='taiko', v=0.5), dict(k='mel_brass', v=0.5, rest=0.6, durs=[2, 4], oct=-1)]),
    'stage_3': dict(bpm=88, bars=12, root=50, scale='harmonic', prog=[0, 4, 1, 3], rev=0.5, rt=3.6, layers=[
        dict(k='strings', v=0.8, span=2), dict(k='arp_bell', v=0.7, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2, skip=0.2), dict(k='choir', v=0.7, span=2), dict(k='drums', style='taiko', v=0.6)]),
    'stage_4': dict(bpm=60, bars=12, root=43, scale='locrian', prog=[0, 1, 5, 1], rev=0.55, rt=4.4, layers=[
        dict(k='drone', v=1.0, span=4, wob=0.08), dict(k='choir', v=0.7, span=4, n=2), dict(k='drums', style='taiko', v=0.4), dict(k='drips', v=0.5, count=3)]),
    'stage_5': dict(bpm=112, bars=12, root=48, scale='harmonic', prog=[0, 5, 3, 4], rev=0.35, rt=3.0, layers=[
        dict(k='choir', v=1.0, span=2), dict(k='strings', v=0.8, span=1), dict(k='drums', style='taiko', v=1.0, dense=True), dict(k='bass', v=1.0, pulse=True), dict(k='mel_brass', v=1.0, rest=0.12, durs=[1, 2, 1, 0.5])]),
    'stage_6': dict(bpm=52, bars=12, root=45, scale='locrian', prog=[0, 1, 4, 1], rev=0.6, rt=5.2, layers=[
        dict(k='drone', v=1.0, span=4, wob=0.03), dict(k='choir', v=0.8, span=4, n=2), dict(k='mel_brass', v=0.4, rest=0.7, durs=[4, 2], oct=-1)]),
    'boss_sentinel': dict(bpm=128, bars=12, root=50, scale='phrygian', prog=[0, 0, 5, 3], rev=0.28, rt=2.4, layers=[
        dict(k='drums', style='taiko', v=1.0, dense=True), dict(k='bass', v=1.0, pulse=True), dict(k='choir', v=0.9, span=1), dict(k='mel_brass', v=0.9, rest=0.2, durs=[0.5, 1, 1, 2]), dict(k='strings', v=0.7, span=1)]),
  },
}

PACKS['jepang'] = {
  # JEPANG — koto, shakuhachi, taiko: tenang & khidmat (orisinal, bergaya musik tradisional Jepang)
  'menu': dict(bpm=60, bars=12, root=50, scale='in', prog=[0, 2, 1, 3], rev=0.45, rt=3.4, layers=[
      dict(k='pad', v=0.5, span=2, bright=0.25), dict(k='arp_koto', v=0.8, step=1.0, pat=[0, 1, 2, 1], up=1), dict(k='mel_shaku', v=0.9, rest=0.35, durs=[2, 4, 2]), dict(k='wind', v=0.3)]),
  'prolog': dict(bpm=84, bars=12, root=52, scale='yo', prog=[0, 2, 3, 1], rev=0.3, rt=2.2, layers=[
      dict(k='arp_koto', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 1], up=1), dict(k='mel_shaku', v=0.8, rest=0.3, durs=[1, 2, 1, 2]), dict(k='drums', style='folk', v=0.6), dict(k='bass', v=0.5)]),
  'stage_1': dict(bpm=72, bars=12, root=50, scale='yo', prog=[0, 3, 2, 1], rev=0.4, rt=3.0, layers=[
      dict(k='pad', v=0.5, span=2, bright=0.3), dict(k='arp_koto', v=0.8, step=0.5, pat=[0, 2, 1, 2], up=1, skip=0.2), dict(k='mel_shaku', v=1.0, rest=0.35, durs=[2, 1, 2, 4]), dict(k='wind', v=0.5)]),
  'stage_2': dict(bpm=56, bars=12, root=45, scale='in', prog=[0, 1, 0, 3], rev=0.5, rt=4.0, layers=[
      dict(k='pad', v=0.7, span=2, bright=0.1), dict(k='mel_shaku', v=0.9, rest=0.45, durs=[2, 4], oct=-1), dict(k='drums', style='taiko', v=0.35), dict(k='wind', v=0.6, fc=500), dict(k='drips', v=0.3, count=2)]),
  'stage_3': dict(bpm=80, bars=12, root=53, scale='hira', prog=[0, 2, 1, 3], rev=0.5, rt=3.6, layers=[
      dict(k='pad', v=0.5, span=2, bright=0.6), dict(k='arp_koto', v=0.9, step=0.5, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2, skip=0.15), dict(k='mel_bell', v=0.7, rest=0.4, durs=[1, 2, 2]), dict(k='drips', v=0.25, count=2)]),
  'stage_4': dict(bpm=54, bars=12, root=45, scale='in', prog=[0, 1, 3, 1], rev=0.5, rt=4.2, layers=[
      dict(k='pad', v=0.6, span=2, bright=0.12), dict(k='mel_shaku', v=0.8, rest=0.5, durs=[1, 2, 4], oct=-1), dict(k='drips', v=0.7, count=4), dict(k='wind', v=0.6, fc=400)]),
  'stage_5': dict(bpm=104, bars=12, root=50, scale='in', prog=[0, 2, 1, 3], rev=0.35, rt=3.0, layers=[
      dict(k='drums', style='taiko', v=1.0, dense=True), dict(k='bass', v=0.9, pulse=True), dict(k='arp_koto', v=0.7, step=0.25, pat=[0, 1, 2, 1], up=1), dict(k='mel_shaku', v=0.9, rest=0.2, durs=[1, 2, 1, 0.5]), dict(k='choir', v=0.5, span=2)]),
  'stage_6': dict(bpm=48, bars=12, root=47, scale='in', prog=[0, 1, 3, 1], rev=0.55, rt=5.0, layers=[
      dict(k='pad', v=0.7, span=4, bright=0.1), dict(k='mel_shaku', v=0.7, rest=0.65, durs=[4, 2], oct=-1), dict(k='wind', v=0.7, fc=350), dict(k='drips', v=0.3, count=2)]),
  'boss_sentinel': dict(bpm=126, bars=12, root=50, scale='in', prog=[0, 0, 2, 1], rev=0.25, rt=2.2, layers=[
      dict(k='drums', style='taiko', v=1.0, dense=True), dict(k='bass', v=1.0, pulse=True), dict(k='arp_koto', v=0.8, step=0.25, pat=[0, 2, 1, 2], up=1), dict(k='mel_koto', v=0.8, rest=0.25, durs=[0.5, 1, 1, 2]), dict(k='choir', v=0.5, span=1)]),
}
PACKS['retro'] = {
  # RETRO 8-BIT — gelombang kotak & segitiga + drum noise ala konsol klasik (orisinal)
  'menu': dict(bpm=96, bars=16, root=50, scale='dorian', prog=[0, 5, 3, 4], rev=0.04, rt=0.8, layers=[
      dict(k='arp_square', v=0.6, step=0.25, pat=[0, 1, 2, 1, 2, 1, 0, 1], up=1), dict(k='mel_square', v=0.7, rest=0.3, durs=[2, 1, 1, 2], duty=0.5), dict(k='bass_tri', v=0.9), dict(k='drums', style='chip', v=0.6)]),
  'prolog': dict(bpm=104, bars=16, root=55, scale='pent', prog=[0, 2, 3, 1], rev=0.04, rt=0.8, layers=[
      dict(k='arp_square', v=0.6, step=0.25, pat=[0, 2, 1, 2], up=1), dict(k='mel_square', v=0.7, rest=0.25, durs=[1, 1, 0.5, 2], duty=0.25), dict(k='bass_tri', v=0.9), dict(k='drums', style='chip', v=0.7)]),
  'stage_1': dict(bpm=112, bars=16, root=52, scale='major', prog=[0, 3, 4, 0], rev=0.04, rt=0.8, layers=[
      dict(k='arp_square', v=0.6, step=0.25, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=1), dict(k='mel_square', v=0.8, rest=0.2, durs=[1, 1, 0.5, 0.5, 2], duty=0.5), dict(k='bass_tri', v=0.9), dict(k='drums', style='chip', v=0.8)]),
  'stage_2': dict(bpm=96, bars=16, root=45, scale='phrygian', prog=[0, 1, 0, 6], rev=0.05, rt=0.8, layers=[
      dict(k='arp_square', v=0.5, step=0.25, pat=[0, 2, 1, 2], up=1, skip=0.15), dict(k='mel_square', v=0.7, rest=0.35, durs=[2, 1, 1], duty=0.125), dict(k='bass_tri', v=1.0), dict(k='drums', style='chip', v=0.7)]),
  'stage_3': dict(bpm=124, bars=16, root=53, scale='lydian', prog=[0, 4, 1, 3], rev=0.05, rt=0.8, layers=[
      dict(k='arp_square', v=0.7, step=0.25, pat=[0, 1, 2, 1, 2, 1, 0, 2], up=2), dict(k='mel_square', v=0.7, rest=0.3, durs=[1, 2, 1, 0.5], duty=0.25), dict(k='bass_tri', v=0.9), dict(k='drums', style='chip', v=0.8)]),
  'stage_4': dict(bpm=88, bars=16, root=45, scale='locrian', prog=[0, 1, 5, 1], rev=0.05, rt=0.8, layers=[
      dict(k='arp_square', v=0.5, step=0.5, pat=[0, 2, 1, 2], up=1, skip=0.2), dict(k='mel_square', v=0.6, rest=0.45, durs=[2, 1, 4], duty=0.125), dict(k='bass_tri', v=1.0), dict(k='drums', style='chip', v=0.6)]),
  'stage_5': dict(bpm=140, bars=16, root=50, scale='harmonic', prog=[0, 5, 3, 4], rev=0.05, rt=0.8, layers=[
      dict(k='arp_square', v=0.7, step=0.25, pat=[0, 1, 2, 1], up=1), dict(k='mel_square', v=0.9, rest=0.15, durs=[0.5, 1, 0.5, 1], duty=0.5), dict(k='bass_tri', v=1.0), dict(k='drums', style='chip', v=1.0)]),
  'stage_6': dict(bpm=76, bars=16, root=47, scale='locrian', prog=[0, 1, 4, 1], rev=0.06, rt=1.0, layers=[
      dict(k='arp_square', v=0.4, step=0.5, pat=[0, 1, 2, 1], up=1, skip=0.3), dict(k='mel_square', v=0.5, rest=0.55, durs=[4, 2], duty=0.125, oct=-1), dict(k='bass_tri', v=0.9), dict(k='drums', style='chip', v=0.4)]),
  'boss_sentinel': dict(bpm=156, bars=16, root=52, scale='minor', prog=[0, 0, 5, 3], rev=0.04, rt=0.8, layers=[
      dict(k='arp_square', v=0.8, step=0.25, pat=[0, 2, 1, 2], up=1), dict(k='mel_square', v=0.9, rest=0.2, durs=[0.5, 1, 1, 0.5], duty=0.25), dict(k='bass_tri', v=1.0), dict(k='drums', style='chip', v=1.0)]),
}

def encode(name, y):
    wav = os.path.join(OUT, name + '.wav'); ogg = os.path.join(OUT, name + '.ogg')
    with wave.open(wav, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '4', ogg], check=True)
    os.remove(wav)

if __name__ == '__main__':
    import sys
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:]
    if not want or 'standar' in want:   # lagu bawaan (folder assets/music)
        for i, (name, spec) in enumerate(TRACKS.items()):
            y = render(spec, 100 + i * 7); encode(name, y)
            print(name, round(len(y) / SR, 1), 's')
    # paket gaya: assets/music/<paket>/<lagu>.ogg   (python3 tools/make_music.py spirit melankolis epik)
    for pack, tracks in PACKS.items():
        if want and pack not in want:
            continue
        out_dir = os.path.join(OUT, pack); os.makedirs(out_dir, exist_ok=True)
        for i, (name, spec) in enumerate(tracks.items()):
            y = render(spec, 500 + i * 11 + len(pack)); wavp = os.path.join(out_dir, name + '.wav'); oggp = os.path.join(out_dir, name + '.ogg')
            with wave.open(wavp, 'wb') as w:
                w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype('<i2').tobytes())
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wavp, '-c:a', 'libvorbis', '-q:a', '3', oggp], check=True); os.remove(wavp)
            print(pack, name, round(len(y) / SR, 1), 's')
