extends RefCounted
# PROCEDURAL CONTENT GENERATION: arena boss stage 4 dibuat acak tiap dimuat (seed berbeda).
# Aturan generator: platform melayang selalu bisa dijangkau (selisih tinggi <= 45 px, tinggi 360-420 dari tanah 470),
# jarak antar platform acak 260-400 px, tiap platform dihiasi 2-4 koin, dan 2 potion diletakkan di platform terpilih.


static func generate(x0: float, x1: float, seed_value: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var floats: Array = []
    var coins: Array = []
    var potions: Array = []
    var x := x0 + 140.0
    var last_y := 400.0
    while x < x1 - 220.0:
        var w := rng.randf_range(110.0, 190.0)
        var y := clampf(last_y + rng.randf_range(-45.0, 45.0), 360.0, 420.0)
        floats.append([x, y, w])
        var n := rng.randi_range(2, 4)
        for i in range(n):
            coins.append([x + (float(i) + 0.5) * w / float(n), y - 36.0])
        last_y = y
        x += w + rng.randf_range(260.0, 400.0)
    if floats.size() >= 3:
        for k in [floats.size() / 3, (floats.size() * 2) / 3]:
            var f: Array = floats[k]
            potions.append([float(f[0]) + float(f[2]) * 0.5, float(f[1]) - 42.0])
    return {"floats": floats, "coins": coins, "potions": potions}
