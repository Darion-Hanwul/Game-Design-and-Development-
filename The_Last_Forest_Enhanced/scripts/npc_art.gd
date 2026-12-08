extends RefCounted
# Gambar NPC prosedural bergaya piksel (tanpa file gambar). Titik asal = telapak kaki, menghadap kanan.
const PArt = preload("res://scripts/pickup_art.gd")
const OUT := Color("#0b1411")

const PAL := {
    "keeper": {"skin": "#d9b08c", "robe": "#9fb59a", "trim": "#e0c070", "pants": "#5d6f5c", "boot": "#3b2f26"},
    "smith": {"skin": "#c98f6a", "robe": "#8a8f98", "trim": "#5a3b25", "pants": "#3d3a44", "boot": "#2b2522"},
    "herb": {"skin": "#e3b896", "robe": "#4f9a62", "trim": "#e8d9a0", "pants": "#3c6b46", "boot": "#5a3b25"},
    "hunter": {"skin": "#c9926d", "robe": "#3f6b4a", "trim": "#8a6a3a", "pants": "#4a3f33", "boot": "#2f2620"},
    "guard": {"skin": "#d9a98a", "robe": "#b99a52", "trim": "#f0d27a", "pants": "#4a4f66", "boot": "#2f2f3a"},
    "child": {"skin": "#efc5a3", "robe": "#e6c04f", "trim": "#a8542f", "pants": "#6b4a36", "boot": "#4a3326"},
}


static func _r(ci: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
    ci.draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, h + 2.0), OUT)
    ci.draw_rect(Rect2(x, y, w, h), col)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
    ci.draw_colored_polygon(pts, col)
    var l := PackedVector2Array(pts)
    l.append(pts[0])
    ci.draw_polyline(l, OUT, 1.5, true)


static func draw(ci: CanvasItem, kind: String, t: float, facing: int, talking: bool = false, origin: Vector2 = Vector2.ZERO, sc: float = 1.0, sit: bool = false) -> void:
    var p: Dictionary = PAL[kind]
    var skin := Color(String(p["skin"]))
    var robe := Color(String(p["robe"]))
    var trim := Color(String(p["trim"]))
    var pants := Color(String(p["pants"]))
    var boot := Color(String(p["boot"]))
    var br := sin(t * 2.2) * 1.2
    var wide := 1.28 if kind == "smith" else 1.0
    var bw := 12.0 * wide
    ci.draw_set_transform(origin, 0.0, Vector2(sc * float(facing), sc))
    # bayangan
    ci.draw_colored_polygon(PArt.ellipse(Vector2(0.0, 1.0), 22.0, 4.0, 18), Color(0, 0, 0, 0.3))
    var hy := -70.0 + br
    var top := -58.0 + br
    if sit:
        hy = -50.0 + br
        top = -38.0 + br
        _r(ci, -4.0, -12.0, 34.0, 10.0, pants)
        _r(ci, 26.0, -14.0, 9.0, 12.0, boot)
        _r(ci, -bw, top, bw * 2.0, 30.0, robe)
    else:
        _r(ci, -8.0, -26.0, 6.0, 24.0, pants)
        _r(ci, 2.0, -26.0, 6.0, 24.0, pants)
        _r(ci, -9.0, -7.0, 8.0, 7.0, boot)
        _r(ci, 1.0, -7.0, 8.0, 7.0, boot)
        if kind == "keeper" or kind == "herb":
            _poly(ci, PackedVector2Array([Vector2(-bw - 3.0, -4.0), Vector2(-bw, top), Vector2(bw, top), Vector2(bw + 3.0, -4.0)]), robe)
        else:
            _r(ci, -bw, top, bw * 2.0, 34.0, robe)
    # kerah hijau / cadar belakang (di belakang kepala)
    match kind:
        "keeper":
            _poly(ci, PackedVector2Array([Vector2(-14.0, hy + 8.0), Vector2(-13.0, hy - 8.0), Vector2(0.0, hy - 17.0), Vector2(13.0, hy - 8.0), Vector2(14.0, hy + 8.0), Vector2(0.0, hy + 6.0)]), Color("#263b37"))
        "herb":
            _r(ci, -17.0, hy - 2.0, 7.0, 22.0, Color("#6b3f2a"))
        "hunter":
            _poly(ci, PackedVector2Array([Vector2(-bw - 4.0, top + 2.0), Vector2(-4.0, top - 4.0), Vector2(4.0, top - 4.0), Vector2(bw + 4.0, top + 2.0), Vector2(bw + 2.0, top + 26.0), Vector2(-bw - 2.0, top + 26.0)]), Color("#2f5238"))
    # lengan
    var armc := robe.darkened(0.1)
    _r(ci, -bw - 5.0, top + 1.0, 6.0, 24.0, armc)
    _r(ci, bw - 1.0, top + 1.0, 6.0, 24.0, armc)
    _r(ci, -bw - 5.0, top + 24.0, 6.0, 5.0, skin)
    _r(ci, bw - 1.0, top + 24.0, 6.0, 5.0, skin)
    # sabuk
    _r(ci, -bw, top + 24.0 + (0.0 if not sit else -2.0), bw * 2.0, 4.0, trim)
    if kind == "smith":
        _r(ci, -bw + 3.0, top + 4.0, bw * 2.0 - 6.0, 28.0, Color("#6b4a2d"))
        _r(ci, -bw + 5.0, top + 6.0, bw * 2.0 - 10.0, 4.0, Color("#85603b"))
    # kepala
    ci.draw_circle(Vector2(0.0, hy), 12.0, OUT)
    ci.draw_circle(Vector2(0.0, hy), 11.0, skin)
    var blink := 1.0 if fposmod(t, 3.6) > 0.14 else 0.3
    _r(ci, 3.0, hy - 2.0, 2.5, 3.0 * blink, OUT)
    _r(ci, 8.0, hy - 2.0, 2.5, 3.0 * blink, OUT)
    if talking and int(t * 9.0) % 2 == 0:
        _r(ci, 5.0, hy + 5.0, 5.0, 3.0, Color("#5a1f1f"))
    else:
        ci.draw_rect(Rect2(5.0, hy + 5.0, 5.0, 1.5), Color("#7a3a2f"))
    # aksesori per karakter
    match kind:
        "keeper":
            _poly(ci, PackedVector2Array([Vector2(2.0, hy + 5.0), Vector2(11.0, hy + 4.0), Vector2(9.0, hy + 19.0), Vector2(3.0, hy + 14.0)]), Color("#eef1f3"))
            _poly(ci, PackedVector2Array([Vector2(-12.0, hy - 5.0), Vector2(-4.0, hy - 15.0), Vector2(8.0, hy - 15.0), Vector2(12.0, hy - 6.0), Vector2(0.0, hy - 8.0)]), Color("#31504a"))
            _r(ci, bw + 8.0, top - 38.0 + br * 0.3, 4.0, 96.0, Color("#9b7951"))
            var cp := Vector2(bw + 10.0, top - 46.0)
            PArt.glow(ci, cp, 9.0, Color(0.5, 0.95, 1.0), 0.8 + 0.3 * sin(t * 3.0))
            _poly(ci, PackedVector2Array([cp + Vector2(0.0, -11.0), cp + Vector2(7.0, 0.0), cp + Vector2(0.0, 11.0), cp + Vector2(-7.0, 0.0)]), Color("#8fe9ff"))
        "smith":
            _poly(ci, PackedVector2Array([Vector2(-11.0, hy - 6.0), Vector2(11.0, hy - 6.0), Vector2(11.0, hy - 2.0), Vector2(-11.0, hy - 2.0)]), Color("#b03a32"))
            _r(ci, bw + 4.0, top + 6.0, 4.0, 36.0, Color("#8a6a42"))
            _r(ci, bw - 3.0, top - 2.0, 18.0, 10.0, Color("#6e7780"))
            _r(ci, bw - 3.0, top - 2.0, 18.0, 3.0, Color("#aab4bd"))
        "herb":
            _poly(ci, PackedVector2Array([Vector2(-22.0, hy - 6.0), Vector2(0.0, hy - 12.0), Vector2(22.0, hy - 6.0), Vector2(0.0, hy - 3.0)]), Color("#c9a45e"))
            _poly(ci, PackedVector2Array([Vector2(-9.0, hy - 8.0), Vector2(-6.0, hy - 21.0), Vector2(6.0, hy - 21.0), Vector2(9.0, hy - 8.0)]), Color("#b8924d"))
            _r(ci, -9.0, hy - 10.0, 18.0, 3.0, Color("#4f9a62"))
            PArt.draw_potion(ci, Vector2(bw + 5.0, top + 30.0), 8.0, t)
            _r(ci, -bw - 12.0, top + 20.0, 11.0, 10.0, Color("#9a7447"))
            _r(ci, -bw - 11.0, top + 15.0, 3.0, 6.0, Color("#3f9a4e"))
            _r(ci, -bw - 7.0, top + 14.0, 3.0, 7.0, Color("#59b563"))
        "hunter":
            _poly(ci, PackedVector2Array([Vector2(-11.0, hy - 3.0), Vector2(-8.0, hy - 13.0), Vector2(8.0, hy - 13.0), Vector2(12.0, hy - 4.0), Vector2(0.0, hy - 6.0)]), Color("#3a2b22"))
            _r(ci, -8.0, top - 1.0, 16.0, 5.0, Color("#b0452f"))
            ci.draw_arc(Vector2(-bw - 6.0, top + 10.0), 30.0, -1.2, 1.2, 14, Color("#6b4a2d"), 3.0, true)
            ci.draw_line(Vector2(-bw - 6.0 + cos(-1.2) * 30.0, top + 10.0 + sin(-1.2) * 30.0), Vector2(-bw - 6.0 + cos(1.2) * 30.0, top + 10.0 + sin(1.2) * 30.0), Color("#d9d2bf"), 1.0)
            _r(ci, -bw - 1.0, top - 14.0, 6.0, 20.0, Color("#5a3b25"))
            _r(ci, -bw, top - 18.0, 2.0, 5.0, Color("#d9d2bf"))
            _r(ci, -bw + 3.0, top - 17.0, 2.0, 5.0, Color("#d9d2bf"))
        "guard":
            _r(ci, -12.0, hy - 6.0, 24.0, 5.0, Color("#f1ecdf"))
            _r(ci, -3.0, hy - 12.0, 8.0, 7.0, Color("#f1ecdf"))
            _r(ci, 6.0, hy - 5.0, 4.0, 4.0, Color("#b02f2f"))
            ci.draw_colored_polygon(PArt.ellipse(Vector2(bw - 2.0, top + 3.0), 10.0, 6.0, 14), Color("#f0d27a"))
            ci.draw_polyline(PArt.closed(PArt.ellipse(Vector2(bw - 2.0, top + 3.0), 10.0, 6.0, 14)), OUT, 1.5, true)
            _r(ci, -bw - 5.0, top + 4.0, 6.0, 26.0, Color("#f1ecdf"))
            ci.draw_line(Vector2(-bw - 22.0, 2.0), Vector2(-bw - 18.0, top - 40.0), Color("#8a6a42"), 3.0)
            _poly(ci, PackedVector2Array([Vector2(-bw - 22.0, top - 40.0), Vector2(-bw - 14.0, top - 40.0), Vector2(-bw - 18.0, top - 58.0)]), Color("#f0d27a"))
        "child":
            _poly(ci, PackedVector2Array([Vector2(-12.0, hy - 2.0), Vector2(-9.0, hy - 13.0), Vector2(2.0, hy - 15.0), Vector2(11.0, hy - 9.0), Vector2(12.0, hy - 2.0), Vector2(0.0, hy - 6.0)]), Color("#6b4328"))
            var lp := Vector2(bw + 8.0, top + 30.0 + sin(t * 2.0) * 1.5)
            PArt.glow(ci, lp, 9.0, Color(1.0, 0.72, 0.3), 1.0 + 0.2 * sin(t * 7.0))
            _r(ci, lp.x - 4.0, lp.y - 5.0, 8.0, 11.0, Color("#ffd27a"))
            _r(ci, lp.x - 5.0, lp.y - 7.0, 10.0, 3.0, Color("#5a3b25"))
            ci.draw_line(Vector2(bw + 4.0, top + 25.0), Vector2(lp.x, lp.y - 7.0), Color("#5a3b25"), 1.5)
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
