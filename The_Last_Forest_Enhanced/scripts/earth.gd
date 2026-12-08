extends StaticBody2D
# Blok tanah: tanah cokelat berpiksel dengan rumput di atasnya.
# Titik asal = pojok kiri-atas permukaan tanah.

@export var size := Vector2(200.0, 40.0)
@export var seed_value := 1
@export var floating := false
@export var with_collision := true
@export var theme_name := "forest"

const CELL := 8.0
const DIRT := [Color("#6b4430"), Color("#5f3d2b"), Color("#74492f"), Color("#553626")]
const PArtGlow = preload("res://scripts/pickup_art.gd")
const GRASS := [Color("#3f9a4e"), Color("#4fb35a"), Color("#2f7d43")]


func _ready() -> void:
    collision_layer = 1
    collision_mask = 0
    if with_collision:
        var cs := CollisionShape2D.new()
        var rect := RectangleShape2D.new()
        rect.size = size
        cs.shape = rect
        cs.position = size * 0.5
        add_child(cs)


func _draw() -> void:
    if theme_name != "forest":
        _draw_themed()
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var cols := int(ceil(size.x / CELL))
    var rows := int(ceil(size.y / CELL))
    # --- tanah: variasi warna per sel + gradien kedalaman + lapisan humus hangat di bawah rumput
    for cy in range(rows):
        var depth := float(cy) / float(maxi(rows, 1))
        for cx in range(cols):
            var c: Color = DIRT[rng.randi() % 4]
            c = c.darkened(clampf(depth * 0.62, 0.0, 0.7))
            var r2 := rng.randf()
            if r2 < 0.05:
                c = c.lightened(0.16)
            elif r2 < 0.10:
                c = c.darkened(0.18)
            if cy < 2:
                c = c.lerp(Color("#7a5232"), 0.28)
            var w := minf(CELL, size.x - float(cx) * CELL)
            var h := minf(CELL, size.y - float(cy) * CELL)
            draw_rect(Rect2(float(cx) * CELL, float(cy) * CELL, w, h), c)
    # --- lapisan tanah (strata) tipis
    var ly := 36.0
    while ly < size.y - 8.0:
        for i in range(int(size.x / 240.0) + 1):
            var x0 := rng.randf_range(0.0, maxf(size.x - 60.0, 1.0))
            var ln := rng.randf_range(60.0, 200.0)
            var yy := ly + rng.randf_range(-3.0, 3.0)
            draw_rect(Rect2(x0, yy, minf(ln, size.x - x0), 2.0), Color(0.0, 0.0, 0.0, 0.14))
            draw_rect(Rect2(x0, yy + 2.0, minf(ln, size.x - x0), 1.0), Color(1.0, 0.9, 0.7, 0.05))
        ly += rng.randf_range(30.0, 44.0)
    # --- batu, akar, fosil kecil
    if size.y > 60.0:
        var n := int(size.x / 90.0)
        for i in range(n):
            var sx := rng.randf_range(10.0, size.x - 30.0)
            var sy := rng.randf_range(34.0, size.y - 22.0)
            var sw := rng.randf_range(12.0, 24.0)
            var sh := rng.randf_range(8.0, 13.0)
            var dk := sy / size.y * 0.5
            draw_rect(Rect2(sx - 1.0, sy - 1.0, sw + 2.0, sh + 2.0), Color(0.1, 0.07, 0.05, 0.8))
            draw_rect(Rect2(sx, sy, sw, sh), Color("#7d6a58").darkened(dk))
            draw_rect(Rect2(sx, sy, sw, 3.0), Color("#a89681").darkened(dk))
            draw_rect(Rect2(sx + 2.0, sy + 4.0, 3.0, 2.0), Color("#bdae9a").darkened(dk))
            draw_rect(Rect2(sx, sy + sh - 2.0, sw, 2.0), Color("#4d3f33"))
        for i in range(int(size.x / 260.0)):
            var rx := rng.randf_range(20.0, size.x - 20.0)
            var ry := 22.0
            for k in range(6):
                var nx := rx + rng.randf_range(-14.0, 14.0)
                var ny := ry + rng.randf_range(10.0, 18.0)
                draw_line(Vector2(rx, ry), Vector2(nx, ny), Color("#2d1e14"), 4.0)
                draw_line(Vector2(rx, ry), Vector2(nx, ny), Color("#4a3322"), 2.0)
                rx = nx
                ry = ny
                if ry > size.y - 8.0:
                    break
    # --- bayangan makin gelap ke bawah + sisi
    for i in range(8):
        var fy := size.y * (0.42 + float(i) * 0.075)
        draw_rect(Rect2(0.0, fy, size.x, size.y - fy), Color(0.05, 0.02, 0.03, 0.07))
    draw_rect(Rect2(0.0, 0.0, 3.0, size.y), Color(0.12, 0.07, 0.05, 0.8))
    draw_rect(Rect2(size.x - 3.0, 0.0, 3.0, size.y), Color(0.12, 0.07, 0.05, 0.8))
    draw_rect(Rect2(3.0, 0.0, 1.0, size.y), Color(1.0, 0.85, 0.6, 0.09))
    # --- sisi bawah platform melayang: tanah menggantung + akar & sulur
    if floating:
        draw_rect(Rect2(0.0, size.y - 5.0, size.x, 5.0), Color("#2c1d14"))
        var gx := 8.0
        while gx < size.x - 8.0:
            var ln2 := rng.randf_range(8.0, 26.0)
            draw_colored_polygon(PackedVector2Array([Vector2(gx - 5.0, size.y - 2.0), Vector2(gx + 5.0, size.y - 2.0), Vector2(gx + 1.0, size.y + ln2)]), Color("#3b2a1d"))
            draw_colored_polygon(PackedVector2Array([Vector2(gx - 5.0, size.y - 2.0), Vector2(gx, size.y - 2.0), Vector2(gx + 1.0, size.y + ln2)]), Color("#2c1d14"))
            if rng.randf() < 0.45:
                var vl := rng.randf_range(14.0, 34.0)
                draw_line(Vector2(gx + 6.0, size.y), Vector2(gx + 8.0, size.y + vl), Color("#2f7d43"), 2.0)
                draw_rect(Rect2(gx + 6.0, size.y + vl * 0.5, 5.0, 3.0), Color("#4fb35a"))
                draw_rect(Rect2(gx + 4.0, size.y + vl, 5.0, 3.0), Color("#8be07a"))
            gx += rng.randf_range(12.0, 22.0)
    # --- bibir humus lumut di bawah rumput
    var lx := 0.0
    while lx < size.x:
        var lip := rng.randf_range(5.0, 12.0)
        var moss := rng.randf() < 0.55
        draw_rect(Rect2(lx, 0.0, 6.0, lip), Color("#3a6a32") if moss else Color("#4a2f1f"))
        draw_rect(Rect2(lx, lip - 2.0, 6.0, 2.0), Color("#2a4a26") if moss else Color("#35210f"))
        lx += 6.0
    # --- rumput: lapisan belakang (gelap, tinggi) lalu depan (terang)
    var bx := 2
    while float(bx) < size.x:
        var bh := rng.randf_range(10.0, 18.0)
        draw_colored_polygon(PackedVector2Array([Vector2(float(bx), 2.0), Vector2(float(bx) + 4.0, 2.0), Vector2(float(bx) + 2.0 + rng.randf_range(-1.5, 1.5), -bh)]), GRASS[2].darkened(0.1))
        bx += rng.randi_range(5, 9)
    var x := 0
    while float(x) < size.x:
        var gh := rng.randf_range(9.0, 14.0)
        var gc: Color = GRASS[rng.randi() % 3]
        draw_rect(Rect2(float(x), 0.0, 4.0, gh), gc)
        draw_rect(Rect2(float(x), 0.0, 4.0, 3.0), Color("#8be07a"))
        draw_rect(Rect2(float(x), gh, 4.0, 3.0), Color("#2a5a34"))
        if rng.randf() < 0.6:
            var th := rng.randf_range(3.0, 10.0)
            draw_rect(Rect2(float(x) + 1.0, -th, 2.0, th), gc.lightened(0.12))
            draw_rect(Rect2(float(x) + 1.0, -th, 2.0, 2.0), Color("#c6f59a"))
        x += 4
    # --- hiasan permukaan: bunga bercahaya, bunga putih, jamur, kerikil, semanggi
    var fn := int(size.x / 80.0)
    for i in range(fn):
        var fx := rng.randf_range(10.0, size.x - 10.0)
        var kind := rng.randi() % 5
        if kind <= 1:
            draw_rect(Rect2(fx, -11.0, 2.0, 11.0), Color("#2f7d43"))
            PArtGlow.glow(self, Vector2(fx + 1.0, -12.0), 6.0, Color(0.5, 0.95, 1.0), 0.5)
            draw_rect(Rect2(fx - 2.0, -15.0, 6.0, 5.0), Color("#7fe8ff"))
            draw_rect(Rect2(fx, -14.0, 2.0, 3.0), Color("#ffffff"))
        elif kind == 2:
            draw_rect(Rect2(fx, -9.0, 2.0, 9.0), Color("#2f7d43"))
            for a in [Vector2(-3, -11), Vector2(3, -11), Vector2(0, -14), Vector2(0, -8)]:
                draw_rect(Rect2(fx + a.x, a.y, 3.0, 3.0), Color("#f4f0e6"))
            draw_rect(Rect2(fx, -11.0, 2.0, 3.0), Color("#ffd54a"))
        elif kind == 3:
            draw_rect(Rect2(fx, -7.0, 3.0, 7.0), Color("#e8dcc0"))
            draw_colored_polygon(PackedVector2Array([Vector2(fx - 5.0, -6.0), Vector2(fx + 1.5, -14.0), Vector2(fx + 8.0, -6.0)]), Color("#c8402f"))
            draw_rect(Rect2(fx - 1.0, -11.0, 2.0, 2.0), Color("#ffffff"))
            draw_rect(Rect2(fx + 3.0, -9.0, 2.0, 2.0), Color("#ffffff"))
        else:
            draw_rect(Rect2(fx, -4.0, 8.0, 4.0), Color("#8a8f98"))
            draw_rect(Rect2(fx, -4.0, 8.0, 1.0), Color("#c4c9d2"))
            draw_rect(Rect2(fx + 9.0, -2.0, 4.0, 2.0), Color("#6f747c"))


const PAL := {
    "cave": {"base": [Color("#26364d"), Color("#223249"), Color("#2d4260"), Color("#1f2d44")], "rim": Color("#5fd8ee"), "acc": [Color("#7ff6ff"), Color("#b48cff")], "line": Color("#14202f")},
    "swamp": {"base": [Color("#33202f"), Color("#2e1c2c"), Color("#3f2740"), Color("#271726")], "rim": Color("#b24a7a"), "acc": [Color("#ff5a8a"), Color("#b76dff")], "line": Color("#1a0e1a")},
    "ruins": {"base": [Color("#2e405a"), Color("#2a3b54"), Color("#34496a"), Color("#27364d")], "rim": Color("#8fb4d8"), "acc": [Color("#c0303a"), Color("#6aa8d8")], "line": Color("#16212f")},
    "abyss": {"base": [Color("#150f2a"), Color("#120c26"), Color("#1b1236"), Color("#0e0a1e")], "rim": Color("#52fff0"), "acc": [Color("#52fff0"), Color("#b48cff")], "line": Color("#07050f")}
}


func _draw_themed() -> void:
    var pal: Dictionary = PAL.get(theme_name, PAL["cave"])
    var base: Array = pal["base"]
    var rim: Color = pal["rim"]
    var acc: Array = pal["acc"]
    var line: Color = pal["line"]
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var cols := int(ceil(size.x / CELL))
    var rows := int(ceil(size.y / CELL))
    for cy in range(rows):
        var depth := float(cy) / float(maxi(rows, 1))
        for cx in range(cols):
            var c: Color = base[rng.randi() % 4]
            c = c.darkened(clampf(depth * 0.7, 0.0, 0.75))
            var w := minf(CELL, size.x - float(cx) * CELL)
            var h := minf(CELL, size.y - float(cy) * CELL)
            draw_rect(Rect2(float(cx) * CELL, float(cy) * CELL, w, h), c)
    # retakan / batu bata
    if theme_name == "ruins":
        var by := 0.0
        var row := 0
        while by < minf(size.y, 330.0):
            draw_rect(Rect2(0.0, by, size.x, 2.0), line)
            var bx := 0.0 if row % 2 == 0 else 40.0
            while bx < size.x:
                draw_rect(Rect2(bx, by, 2.0, 40.0), line)
                bx += 80.0
            by += 40.0
            row += 1
    else:
        for i in range(int(size.x / 70.0)):
            var sx := rng.randf_range(0.0, size.x)
            var sy := rng.randf_range(10.0, minf(size.y, 200.0))
            draw_line(Vector2(sx, sy), Vector2(sx + rng.randf_range(-14.0, 14.0), sy + rng.randf_range(10.0, 30.0)), line, 2.0)
    # kedalaman: makin gelap ke bawah, bintik terang acak, tepi sisi bercahaya
    for i in range(8):
        var fy := size.y * (0.4 + float(i) * 0.075)
        draw_rect(Rect2(0.0, fy, size.x, size.y - fy), Color(0.0, 0.0, 0.03, 0.08))
    for i in range(int(size.x * size.y / 2600.0)):
        var px := floorf(rng.randf_range(0.0, size.x) / 4.0) * 4.0
        var py := floorf(rng.randf_range(0.0, minf(size.y, 260.0)) / 4.0) * 4.0
        draw_rect(Rect2(px, py, 4.0, 4.0), Color(rim.r, rim.g, rim.b, 0.10))
    draw_rect(Rect2(0.0, 0.0, 3.0, size.y), Color(0, 0, 0, 0.5))
    draw_rect(Rect2(size.x - 3.0, 0.0, 3.0, size.y), Color(0, 0, 0, 0.5))
    draw_rect(Rect2(3.0, 0.0, 1.0, size.y), Color(rim.r, rim.g, rim.b, 0.12))
    if floating:
        draw_rect(Rect2(0.0, size.y - 5.0, size.x, 5.0), line)
        var gx := 6.0
        while gx < size.x - 6.0:
            var ln := rng.randf_range(6.0, 20.0)
            draw_colored_polygon(PackedVector2Array([Vector2(gx, size.y), Vector2(gx + 8.0, size.y), Vector2(gx + 4.0, size.y + ln)]), acc[0] if theme_name != "ruins" else base[2])
            gx += rng.randf_range(14.0, 24.0)
    # permukaan
    if theme_name == "ruins" or theme_name == "abyss":
        # lantai bergaya perspektif: pita permukaan yang melebar ke atas
        var topc: Color = Color("#4d6d93") if theme_name == "ruins" else Color("#241a48")
        draw_rect(Rect2(0.0, -26.0, size.x, 44.0), topc)
        draw_rect(Rect2(0.0, -26.0, size.x, 3.0), rim)
        draw_rect(Rect2(0.0, 16.0, size.x, 3.0), line)
        var sx2 := 0.0
        while sx2 < size.x:
            draw_line(Vector2(sx2 + 8.0, -26.0), Vector2(sx2, 18.0), line, 2.0)
            sx2 += 90.0
        draw_line(Vector2(0.0, -4.0), Vector2(size.x, -4.0), Color(line.r, line.g, line.b, 0.6), 1.0)
        # retakan, serpihan batu, dan rune bercahaya di lantai
        for i in range(int(size.x / 110.0)):
            var cx := rng.randf_range(10.0, size.x - 30.0)
            var cy := rng.randf_range(-20.0, 8.0)
            draw_polyline(PackedVector2Array([Vector2(cx, cy), Vector2(cx + 8.0, cy + 5.0), Vector2(cx + 5.0, cy + 11.0), Vector2(cx + 16.0, cy + 14.0)]), line, 2.0)
            if rng.randf() < 0.5:
                draw_rect(Rect2(cx + 20.0, cy + 6.0, 5.0, 3.0), topc.lightened(0.12))
        for i in range(int(size.x / 220.0)):
            var rx2 := rng.randf_range(20.0, size.x - 40.0)
            var ra := 0.35 + 0.25 * sin(float(i) * 1.7)
            var rc: Color = acc[i % 2]
            PArtGlow.glow(self, Vector2(rx2 + 8.0, -8.0), 9.0, rc, 0.5)
            draw_line(Vector2(rx2, -14.0), Vector2(rx2 + 16.0, -14.0), Color(rc.r, rc.g, rc.b, ra + 0.3), 2.0)
            draw_line(Vector2(rx2 + 8.0, -14.0), Vector2(rx2 + 8.0, 0.0), Color(rc.r, rc.g, rc.b, ra + 0.3), 2.0)
            draw_line(Vector2(rx2 + 2.0, -3.0), Vector2(rx2 + 14.0, -3.0), Color(rc.r, rc.g, rc.b, ra + 0.3), 2.0)
        return
    draw_rect(Rect2(0.0, 0.0, size.x, 4.0), rim)
    var x := 0.0
    while x < size.x:
        var r := rng.randf()
        if theme_name == "cave" and r < 0.3:
            var ca: Color = acc[rng.randi() % 2]
            PArtGlow.glow(self, Vector2(x + 6.0, -6.0), 8.0, ca, 0.45)
            var nspire := rng.randi_range(1, 3)
            for k in range(nspire):
                var sxp := x + float(k) * 6.0 - 2.0
                var h2 := rng.randf_range(8.0, 24.0) * (1.0 - float(k) * 0.2)
                draw_colored_polygon(PackedVector2Array([Vector2(sxp, 0.0), Vector2(sxp + 4.5, -h2), Vector2(sxp + 9.0, 0.0)]), ca.darkened(0.15))
                draw_colored_polygon(PackedVector2Array([Vector2(sxp, 0.0), Vector2(sxp + 4.5, -h2), Vector2(sxp + 4.5, 0.0)]), ca.lightened(0.45))
                draw_rect(Rect2(sxp + 3.0, -h2 * 0.6, 1.5, 2.0), Color(1, 1, 1, 0.8))
        elif theme_name == "swamp":
            if r < 0.5:
                var dl := rng.randf_range(6.0, 16.0)
                draw_rect(Rect2(x, 0.0, 6.0, dl), Color("#5a2a5e"))
                draw_rect(Rect2(x + 1.0, dl, 4.0, 2.0), Color("#7a3a7e"))
                draw_rect(Rect2(x + 1.0, 0.0, 2.0, dl * 0.7), Color("#8a4a8e"))
            if r > 0.9:
                var ca2: Color = acc[rng.randi() % 2]
                PArtGlow.glow(self, Vector2(x + 3.5, -10.0), 9.0, ca2, 0.55)
                draw_rect(Rect2(x + 2.0, -8.0, 3.0, 8.0), Color("#3a2038"))
                draw_colored_polygon(PackedVector2Array([Vector2(x - 3.0, -7.0), Vector2(x + 3.5, -16.0), Vector2(x + 10.0, -7.0)]), ca2)
                draw_rect(Rect2(x, -13.0, 3.0, 2.0), ca2.lightened(0.5))
        x += 8.0
