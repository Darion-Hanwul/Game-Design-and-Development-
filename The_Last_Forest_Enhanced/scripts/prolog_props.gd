extends Node2D
# Properti desa prolog (gambar prosedural). Titik asal = permukaan tanah.
const PArt = preload("res://scripts/pickup_art.gd")
const OUT := Color("#0b1411")
var kind := "hut"
var flip := 1.0
var t := 0.0


func _ready() -> void:
    t = randf() * 10.0


func _process(delta: float) -> void:
    t += delta
    if kind in ["campfire", "forge", "stump", "lantern", "dead_tree"]:
        queue_redraw()


func _box(x: float, y: float, w: float, h: float, col: Color) -> void:
    draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), OUT)
    draw_rect(Rect2(x, y, w, h), col)


func _flame(c: Vector2, s: float) -> void:
    PArt.glow(self, c + Vector2(0.0, -s * 0.5), s * 1.1, Color(1.0, 0.55, 0.2), 1.0 + 0.25 * sin(t * 9.0))
    for i in range(3):
        var k := float(i) / 2.0
        var h := s * (1.2 - k * 0.45) * (1.0 + 0.18 * sin(t * 11.0 + float(i) * 2.0))
        var w := s * (0.75 - k * 0.3)
        var col: Color = [Color("#ff7a21"), Color("#ffb347"), Color("#fff1a6")][i]
        draw_colored_polygon(PackedVector2Array([c + Vector2(-w, 0.0), c + Vector2(-w * 0.5, -h * 0.55), c + Vector2(sin(t * 7.0 + float(i)) * 3.0, -h), c + Vector2(w * 0.55, -h * 0.5), c + Vector2(w, 0.0)]), col)


func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
    match kind:
        "hut":
            _box(-70.0, -92.0, 140.0, 92.0, Color("#4a3426"))
            for i in range(6):
                _box(-70.0 + float(i) * 23.3, -92.0, 2.0, 92.0, Color("#38281d"))
            draw_colored_polygon(PackedVector2Array([Vector2(-92.0, -90.0), Vector2(0.0, -156.0), Vector2(92.0, -90.0)]), Color("#2e4a36"))
            draw_polyline(PackedVector2Array([Vector2(-92.0, -90.0), Vector2(0.0, -156.0), Vector2(92.0, -90.0), Vector2(-92.0, -90.0)]), OUT, 2.0)
            _box(-20.0, -62.0, 30.0, 62.0, Color("#2a1d15"))
            _box(26.0, -66.0, 28.0, 26.0, Color("#ffcf7a"))
            PArt.glow(self, Vector2(40.0, -53.0), 18.0, Color(1.0, 0.75, 0.35), 0.7)
            draw_line(Vector2(40.0, -66.0), Vector2(40.0, -40.0), OUT, 2.0)
            draw_line(Vector2(26.0, -53.0), Vector2(54.0, -53.0), OUT, 2.0)
        "stump":
            draw_colored_polygon(PArt.ellipse(Vector2(0.0, 0.0), 44.0, 8.0, 20), Color(0, 0, 0, 0.25))
            draw_colored_polygon(PackedVector2Array([Vector2(-38.0, 0.0), Vector2(-30.0, -34.0), Vector2(30.0, -34.0), Vector2(38.0, 0.0)]), Color("#5e4129"))
            draw_colored_polygon(PArt.ellipse(Vector2(0.0, -34.0), 30.0, 7.0, 20), Color("#8a6740"))
            draw_polyline(PArt.closed(PArt.ellipse(Vector2(0.0, -34.0), 20.0, 4.5, 20)), Color("#6e5030"), 1.5)
            var cp := Vector2(0.0, -62.0 + sin(t * 2.0) * 4.0)
            PArt.glow(self, cp, 14.0, Color(0.5, 0.95, 1.0), 1.0 + 0.3 * sin(t * 3.0))
            draw_colored_polygon(PackedVector2Array([cp + Vector2(0.0, -16.0), cp + Vector2(10.0, 0.0), cp + Vector2(0.0, 16.0), cp + Vector2(-10.0, 0.0)]), Color("#8fe9ff"))
            draw_colored_polygon(PackedVector2Array([cp + Vector2(0.0, -16.0), cp + Vector2(0.0, 16.0), cp + Vector2(-10.0, 0.0)]), Color("#d9fbff"))
        "forge":
            _box(-46.0, -66.0, 64.0, 66.0, Color("#5b5f66"))
            _box(-52.0, -74.0, 76.0, 10.0, Color("#3b3f46"))
            _box(-34.0, -52.0, 40.0, 34.0, Color("#1a1210"))
            _flame(Vector2(-14.0, -20.0), 14.0)
            # landasan
            _box(40.0, -34.0, 14.0, 34.0, Color("#4a3b2c"))
            draw_colored_polygon(PackedVector2Array([Vector2(26.0, -34.0), Vector2(72.0, -34.0), Vector2(66.0, -46.0), Vector2(36.0, -46.0)]), Color("#7b848d"))
            draw_polyline(PackedVector2Array([Vector2(26.0, -34.0), Vector2(72.0, -34.0), Vector2(66.0, -46.0), Vector2(36.0, -46.0), Vector2(26.0, -34.0)]), OUT, 1.5)
        "herb_table":
            _box(-52.0, -44.0, 104.0, 8.0, Color("#8a6a42"))
            _box(-46.0, -36.0, 6.0, 36.0, Color("#5a3b25"))
            _box(40.0, -36.0, 6.0, 36.0, Color("#5a3b25"))
            for i in range(4):
                var bx := -38.0 + float(i) * 24.0
                draw_circle(Vector2(bx, -52.0), 7.0, OUT)
                draw_circle(Vector2(bx, -52.0), 6.0, [Color("#e23a52"), Color("#4f9a62"), Color("#e8b94a"), Color("#6aa9e8")][i])
                draw_rect(Rect2(bx - 2.0, -64.0, 4.0, 6.0), Color("#d9e6ea"))
            for i in range(5):
                var hx := -50.0 + float(i) * 25.0
                draw_line(Vector2(hx, -150.0), Vector2(hx, -120.0 + float(i % 2) * 8.0), Color("#6b4a2d"), 1.5)
                draw_colored_polygon(PackedVector2Array([Vector2(hx - 5.0, -118.0 + float(i % 2) * 8.0), Vector2(hx + 5.0, -118.0 + float(i % 2) * 8.0), Vector2(hx, -98.0 + float(i % 2) * 8.0)]), [Color("#4f9a62"), Color("#8ab84f"), Color("#b34a6a")][i % 3])
            draw_line(Vector2(-60.0, -150.0), Vector2(60.0, -150.0), Color("#6b4a2d"), 3.0)
        "rack":
            _box(-44.0, -100.0, 6.0, 100.0, Color("#5a3b25"))
            _box(38.0, -100.0, 6.0, 100.0, Color("#5a3b25"))
            _box(-50.0, -104.0, 100.0, 6.0, Color("#6e4c2e"))
            draw_colored_polygon(PackedVector2Array([Vector2(-30.0, -98.0), Vector2(-6.0, -98.0), Vector2(-10.0, -52.0), Vector2(-20.0, -40.0), Vector2(-26.0, -60.0)]), Color("#3b3540"))
            draw_colored_polygon(PackedVector2Array([Vector2(6.0, -98.0), Vector2(30.0, -98.0), Vector2(26.0, -58.0), Vector2(16.0, -44.0), Vector2(8.0, -60.0)]), Color("#5a4a3a"))
            draw_circle(Vector2(-17.0, -80.0), 2.0, Color("#eef2f6"))
        "campfire":
            draw_colored_polygon(PArt.ellipse(Vector2(0.0, 0.0), 40.0, 7.0, 20), Color(0, 0, 0, 0.3))
            for a in [-0.45, 0.45, 0.0]:
                draw_set_transform(Vector2(0.0, -4.0), a, Vector2(flip, 1.0))
                draw_rect(Rect2(-26.0, -4.0, 52.0, 8.0), Color("#6b4a2d"))
                draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
            for i in range(7):
                draw_circle(Vector2(-30.0 + float(i) * 10.0, 2.0 + float(i % 2)), 5.0, Color("#7d848c"))
            _flame(Vector2(0.0, -8.0), 22.0)
            for i in range(5):
                var ph := fposmod(t * 0.7 + float(i) * 0.2, 1.0)
                draw_circle(Vector2(sin(t * 2.0 + float(i) * 1.7) * 10.0, -30.0 - ph * 90.0), 1.6, Color(1.0, 0.7, 0.3, 1.0 - ph))
        "lantern":
            _box(-3.0, -118.0, 6.0, 118.0, Color("#4a3426"))
            _box(-3.0, -118.0, 30.0, 5.0, Color("#4a3426"))
            _box(18.0, -112.0, 16.0, 22.0, Color("#ffd27a"))
            PArt.glow(self, Vector2(26.0, -101.0), 22.0, Color(1.0, 0.75, 0.35), 1.0 + 0.2 * sin(t * 6.0))
        "sign":
            _box(-3.0, -86.0, 6.0, 86.0, Color("#4a3426"))
            draw_colored_polygon(PackedVector2Array([Vector2(-60.0, -88.0), Vector2(46.0, -88.0), Vector2(62.0, -73.0), Vector2(46.0, -58.0), Vector2(-60.0, -58.0)]), Color("#8a6a42"))
            draw_polyline(PackedVector2Array([Vector2(-60.0, -88.0), Vector2(46.0, -88.0), Vector2(62.0, -73.0), Vector2(46.0, -58.0), Vector2(-60.0, -58.0), Vector2(-60.0, -88.0)]), OUT, 2.0)
            draw_line(Vector2(-48.0, -78.0), Vector2(30.0, -78.0), Color("#3b2a1c"), 3.0)
            draw_line(Vector2(-48.0, -68.0), Vector2(14.0, -68.0), Color("#3b2a1c"), 3.0)
        "dead_tree":
            # sisa Eldertree yang tumbang: batang raksasa dengan urat getah hitam
            draw_colored_polygon(PackedVector2Array([Vector2(-150.0, 0.0), Vector2(-120.0, -250.0), Vector2(-60.0, -420.0), Vector2(-20.0, -330.0), Vector2(30.0, -460.0), Vector2(80.0, -300.0), Vector2(130.0, -230.0), Vector2(170.0, 0.0)]), Color("#2a2230"))
            draw_polyline(PackedVector2Array([Vector2(-150.0, 0.0), Vector2(-120.0, -250.0), Vector2(-60.0, -420.0), Vector2(-20.0, -330.0), Vector2(30.0, -460.0), Vector2(80.0, -300.0), Vector2(130.0, -230.0), Vector2(170.0, 0.0)]), Color("#120e18"), 3.0)
            for i in range(6):
                var x0 := -100.0 + float(i) * 45.0
                var pts := PackedVector2Array()
                for j in range(8):
                    pts.append(Vector2(x0 + sin(float(j) * 1.3 + float(i)) * 12.0, -float(j) * 34.0))
                draw_polyline(pts, Color(0.4, 0.1, 0.55, 0.55 + 0.3 * sin(t * 2.0 + float(i))), 3.0)
            PArt.glow(self, Vector2(0.0, -250.0), 60.0, Color(1.0, 0.8, 0.3), 0.35 + 0.15 * sin(t * 1.5))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
