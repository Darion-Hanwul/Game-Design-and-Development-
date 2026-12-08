extends RefCounted
# Efek suara parry hasil sintesis (tanpa file audio): denting logam saat tangkisan sempurna,
# benturan tumpul saat block biasa.

const RATE := 22050
static var _cache := {}


static func clang(perfect: bool) -> AudioStreamWAV:
    var key := "perfect" if perfect else "block"
    if _cache.has(key):
        return _cache[key]
    var dur := 0.55 if perfect else 0.22
    var n := int(float(RATE) * dur)
    var partials: Array = [[1760.0, 1.0, 9.0], [2790.0, 0.7, 12.0], [4180.0, 0.5, 16.0], [5870.0, 0.3, 24.0]] if perfect else [[620.0, 1.0, 22.0], [1410.0, 0.5, 30.0]]
    var buf := PackedFloat32Array()
    buf.resize(n)
    var peak := 0.0
    for i in range(n):
        var t := float(i) / float(RATE)
        var v := 0.0
        for p in partials:
            v += float(p[1]) * sin(TAU * float(p[0]) * t) * exp(-float(p[2]) * t)
        # benturan awal (noise singkat) + hentakan rendah
        v += (randf() * 2.0 - 1.0) * exp(-t * 170.0) * 1.6
        v += sin(TAU * 170.0 * t) * exp(-t * 28.0) * 0.8
        buf[i] = v
        peak = maxf(peak, absf(v))
    var bytes := PackedByteArray()
    bytes.resize(n * 2)
    var norm := 0.85 / maxf(peak, 0.001)
    for i in range(n):
        bytes.encode_s16(i * 2, int(clampf(buf[i] * norm, -1.0, 1.0) * 32767.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = bytes
    _cache[key] = w
    return w


static func _wav(buf: PackedFloat32Array, peak_norm: float = 0.85, loop: bool = false) -> AudioStreamWAV:
    var n := buf.size()
    var peak := 0.001
    for i in range(n):
        peak = maxf(peak, absf(buf[i]))
    var bytes := PackedByteArray()
    bytes.resize(n * 2)
    var norm := peak_norm / peak
    for i in range(n):
        bytes.encode_s16(i * 2, int(clampf(buf[i] * norm, -1.0, 1.0) * 32767.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = bytes
    if loop:
        w.loop_mode = AudioStreamWAV.LOOP_FORWARD
        w.loop_begin = 0
        w.loop_end = n
    return w


# Desing tebasan pedang: noise yang disaring, nada naik lalu turun. kind: 0 ringan, 1 berat/penutup.
static func swing(kind: int) -> AudioStreamWAV:
    var key := "swing%d" % kind
    if _cache.has(key):
        return _cache[key]
    var dur := 0.20 if kind == 0 else 0.34
    var n := int(float(RATE) * dur)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var lp := 0.0
    for i in range(n):
        var t := float(i) / float(RATE)
        var k := float(i) / float(n)
        var env := sin(PI * pow(k, 0.7))
        var cutoff := lerpf(0.10, 0.55, sin(PI * k)) if kind == 0 else lerpf(0.06, 0.40, sin(PI * k))
        lp += (randf() * 2.0 - 1.0 - lp) * cutoff
        buf[i] = lp * env * 1.6 + sin(TAU * lerpf(300.0, 900.0, k) * t) * env * 0.08
    var w := _wav(buf, 0.6)
    _cache[key] = w
    return w


# Hantaman berat ke tanah (heavy / gelombang gravitasi).
static func slam() -> AudioStreamWAV:
    if _cache.has("slam"):
        return _cache["slam"]
    var n := int(float(RATE) * 0.6)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var lp := 0.0
    for i in range(n):
        var t := float(i) / float(RATE)
        lp += (randf() * 2.0 - 1.0 - lp) * 0.12
        buf[i] = sin(TAU * (70.0 - 30.0 * t) * t) * exp(-t * 7.0) * 1.4 + lp * exp(-t * 11.0) * 1.2 + sin(TAU * 1500.0 * t) * exp(-t * 60.0) * 0.3
    var w := _wav(buf, 0.9)
    _cache["slam"] = w
    return w


# Angin padang rumput (loop 6 detik, noise tersaring dengan embusan pelan).
static func wind() -> AudioStreamWAV:
    if _cache.has("wind"):
        return _cache["wind"]
    var secs := 6.0
    var n := int(float(RATE) * secs)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var lp := 0.0
    var lp2 := 0.0
    for i in range(n):
        var t := float(i) / float(RATE)
        var gust := 0.5 + 0.5 * sin(TAU * t / secs * 1.0 + 0.6) * 0.6 + 0.25 * sin(TAU * t / secs * 3.0)
        lp += (randf() * 2.0 - 1.0 - lp) * (0.02 + 0.03 * gust)
        lp2 += (lp - lp2) * 0.15
        buf[i] = lp2 * (0.35 + gust)
    # sambungkan ujung ke awal agar loop mulus
    var fade := int(RATE / 4)
    for i in range(fade):
        var k := float(i) / float(fade)
        buf[i] = buf[i] * k + buf[n - fade + i] * (1.0 - k)
    var w := _wav(buf, 0.5, true)
    _cache["wind"] = w
    return w
