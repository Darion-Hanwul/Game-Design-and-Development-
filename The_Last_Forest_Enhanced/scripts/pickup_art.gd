extends RefCounted
# Gambar prosedural Koin, Potion, dan kristal Dash (dipakai pickup di dunia dan ikon HUD).
# Semua fungsi menggambar di sebuah CanvasItem pada titik pusat `c`; `r` = jari-jari dasar.


static func ellipse(c: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(n):
        var a := TAU * float(i) / float(n)
        pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
    return pts


static func closed(pts: PackedVector2Array) -> PackedVector2Array:
    var out := PackedVector2Array(pts)
    out.append(pts[0])
    return out


static func star4(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
    var pts := PackedVector2Array([
        p + Vector2(0.0, -s), p + Vector2(s * 0.22, -s * 0.22), p + Vector2(s, 0.0), p + Vector2(s * 0.22, s * 0.22),
        p + Vector2(0.0, s), p + Vector2(-s * 0.22, s * 0.22), p + Vector2(-s, 0.0), p + Vector2(-s * 0.22, -s * 0.22),
    ])
    ci.draw_colored_polygon(pts, col)


static func glow(ci: CanvasItem, c: Vector2, r: float, col: Color, strength: float = 1.0) -> void:
    for i in range(5):
        var k := float(i) / 4.0
        ci.draw_circle(c, r * (2.6 - k * 1.7), Color(col.r, col.g, col.b, (0.025 + k * 0.045) * strength))


static func sparkles(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color, n: int = 3) -> void:
    for i in range(n):
        var ph := t * 1.7 + float(i) * 2.1
        var a := maxf(0.0, sin(ph))
        if a <= 0.02:
            continue
        var ang := float(i) * 2.4 + floorf(ph / PI) * 1.3
        var p := c + Vector2(cos(ang), sin(ang)) * r * (1.25 + 0.25 * float(i % 2))
        star4(ci, p, r * 0.26 * a + 1.0, Color(col.r, col.g, col.b, a))


# ------------------------------------------------------------------ KOIN

static func draw_coin(ci: CanvasItem, c: Vector2, r: float, t: float, spin: bool = true) -> void:
    var cs := cos(t * 2.8) if spin else 1.0
    var w := maxf(absf(cs), 0.16)
    var side := 1.0 if cs >= 0.0 else -1.0
    glow(ci, c, r, Color(1.0, 0.78, 0.25), 1.0)
    # sisi tebal koin (bagian tepi yang terlihat saat berputar)
    var thick := r * 0.2 * (1.0 - w) + 1.2
    ci.draw_colored_polygon(ellipse(c + Vector2(thick * side * -1.0, 0.0), r * w, r), Color("#8a5a0c"))
    ci.draw_colored_polygon(ellipse(c + Vector2(thick * side * -0.5, 0.0), r * w, r), Color("#b87a14"))
    # muka koin
    ci.draw_colored_polygon(ellipse(c, r * w, r), Color("#e8a91f"))
    ci.draw_colored_polygon(ellipse(c, r * w * 0.86, r * 0.86), Color("#ffd24d"))
    ci.draw_polyline(closed(ellipse(c, r * w * 0.68, r * 0.68)), Color("#c98a12"), 1.4, true)
    ci.draw_colored_polygon(ellipse(c + Vector2(-r * 0.06 * w, -r * 0.1), r * w * 0.6, r * 0.58), Color("#ffe27a"))
    # lambang daun / permata di tengah
    var e := Vector2(w, 1.0)
    var gem := PackedVector2Array([
        c + Vector2(0.0, -r * 0.46) * e, c + Vector2(r * 0.3, 0.0) * e, c + Vector2(0.0, r * 0.46) * e, c + Vector2(-r * 0.3, 0.0) * e,
    ])
    ci.draw_colored_polygon(gem, Color("#d99a1a"))
    var gem2 := PackedVector2Array([
        c + Vector2(0.0, -r * 0.34) * e, c + Vector2(r * 0.18, 0.0) * e, c + Vector2(0.0, r * 0.34) * e, c + Vector2(-r * 0.18, 0.0) * e,
    ])
    ci.draw_colored_polygon(gem2, Color("#fff3b0"))
    # kilap tepi
    ci.draw_arc(c, r, PI * 1.05, PI * 1.55, 10, Color(1, 1, 1, 0.55 * w), 1.6, true)
    ci.draw_polyline(closed(ellipse(c, r * w, r)), Color("#7a4d08"), 1.2, true)
    # sapuan kilau
    var sw := fposmod(t * 0.9, 2.2)
    if sw < 1.0:
        var x := lerpf(-r * w, r * w, sw)
        var hh := r * sqrt(maxf(0.0, 1.0 - pow(x / maxf(r * w, 0.01), 2.0))) * 0.9
        var band := PackedVector2Array([c + Vector2(x - 2.2, -hh), c + Vector2(x + 2.2, -hh), c + Vector2(x - 2.2 - hh * 0.4, hh), c + Vector2(x - 6.6 - hh * 0.4, hh)])
        ci.draw_colored_polygon(band, Color(1, 1, 1, 0.5))
    sparkles(ci, c, r, t, Color(1.0, 0.95, 0.6))


# ------------------------------------------------------------------ POTION

static func draw_potion(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
    var u := r / 10.0
    var pulse := 0.8 + 0.2 * sin(t * 3.0)
    glow(ci, c + Vector2(0.0, 2.0 * u), r, Color(1.0, 0.25, 0.4), pulse)
    var bc := c + Vector2(0.0, 3.0 * u)   # pusat labu
    var R := 7.4 * u
    # badan kaca
    ci.draw_colored_polygon(ellipse(bc, R, R, 36), Color(0.78, 0.92, 0.98, 0.22))
    ci.draw_rect(Rect2(c + Vector2(-2.8 * u, -8.4 * u), Vector2(5.6 * u, 6.6 * u)), Color(0.78, 0.92, 0.98, 0.22))
    # cairan: busur bawah labu + permukaan bergelombang
    var level := 0.8 * u + sin(t * 2.2) * 0.25 * u
    var dy := level - 3.0 * u
    var xx := sqrt(maxf(R * R - dy * dy, 0.01))
    var a0 := atan2(dy, xx)
    var a1 := atan2(dy, -xx) + TAU
    var liq := PackedVector2Array()
    for i in range(24):
        liq.append(bc + Vector2(cos(lerpf(a0, a1, float(i) / 23.0)), sin(lerpf(a0, a1, float(i) / 23.0))) * (R - 0.6 * u))
    for i in range(8):
        var k := float(i) / 7.0
        var px := lerpf(-xx, xx, k)
        liq.append(Vector2(c.x + px * 0.92, c.y + level + sin(t * 4.0 + k * 6.0) * 0.55 * u))
    ci.draw_colored_polygon(liq, Color("#e23a52"))
    # lapisan lebih gelap di dasar
    ci.draw_colored_polygon(ellipse(bc + Vector2(0.0, 2.6 * u), R * 0.78, R * 0.46, 24), Color(0.62, 0.1, 0.24, 0.55))
    # lambang salib penyembuh
    ci.draw_rect(Rect2(bc + Vector2(-0.8 * u, -1.9 * u), Vector2(1.6 * u, 5.2 * u)), Color(1, 1, 1, 0.78))
    ci.draw_rect(Rect2(bc + Vector2(-2.4 * u, -0.1 * u), Vector2(4.8 * u, 1.6 * u)), Color(1, 1, 1, 0.78))
    # gelembung naik
    for i in range(3):
        var ph := fposmod(t * 0.55 + float(i) * 0.33, 1.0)
        var bx := c.x + (float(i) - 1.0) * 2.7 * u + sin(t * 3.0 + float(i)) * 0.5 * u
        var by := c.y + lerpf(7.5 * u, level + 0.4 * u, ph)
        ci.draw_circle(Vector2(bx, by), (0.7 + 0.3 * float(i % 2)) * u, Color(1.0, 0.8, 0.85, 0.75 * (1.0 - ph * 0.5)))
    # kilau kaca
    ci.draw_arc(bc, R * 0.82, PI * 1.08, PI * 1.5, 10, Color(1, 1, 1, 0.8), 1.6 * maxf(u, 0.6), true)
    ci.draw_circle(bc + Vector2(-3.8 * u, -2.6 * u), 0.9 * u, Color(1, 1, 1, 0.9))
    ci.draw_rect(Rect2(c + Vector2(-1.8 * u, -7.8 * u), Vector2(0.8 * u, 4.0 * u)), Color(1, 1, 1, 0.55))
    # kontur kaca
    ci.draw_polyline(closed(ellipse(bc, R, R, 36)), Color(0.85, 0.96, 1.0, 0.9), 1.4, true)
    ci.draw_line(c + Vector2(-2.8 * u, -8.4 * u), c + Vector2(-2.8 * u, -2.4 * u), Color(0.85, 0.96, 1.0, 0.9), 1.4, true)
    ci.draw_line(c + Vector2(2.8 * u, -8.4 * u), c + Vector2(2.8 * u, -2.4 * u), Color(0.85, 0.96, 1.0, 0.9), 1.4, true)
    # cincin emas di leher & sumbat gabus
    ci.draw_rect(Rect2(c + Vector2(-3.4 * u, -9.0 * u), Vector2(6.8 * u, 1.7 * u)), Color("#d9b25e"))
    ci.draw_rect(Rect2(c + Vector2(-3.4 * u, -9.0 * u), Vector2(6.8 * u, 0.6 * u)), Color("#f6e0a0"))
    ci.draw_rect(Rect2(c + Vector2(-2.6 * u, -12.6 * u), Vector2(5.2 * u, 3.8 * u)), Color("#a8744a"))
    ci.draw_rect(Rect2(c + Vector2(-2.6 * u, -12.6 * u), Vector2(5.2 * u, 1.0 * u)), Color("#c79468"))
    ci.draw_rect(Rect2(c + Vector2(-0.4 * u, -11.4 * u), Vector2(0.8 * u, 2.4 * u)), Color("#7d5232"))
    sparkles(ci, c + Vector2(0.0, -1.0 * u), r * 1.1, t, Color(1.0, 0.7, 0.8))


# ------------------------------------------------------------------ KRISTAL DASH

static func draw_dash(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
    glow(ci, c, r, Color(0.42, 0.95, 0.85), 1.1)
    var rot := t * 1.4
    var tall := Vector2(0.62, 1.15)
    var pts := PackedVector2Array([Vector2(0, -r) * tall, Vector2(r * 0.8, 0) * tall, Vector2(0, r) * tall, Vector2(-r * 0.8, 0) * tall])
    var sx := absf(cos(rot)) * 0.6 + 0.4
    var scaled := PackedVector2Array()
    for p in pts:
        scaled.append(c + Vector2(p.x * sx, p.y))
    ci.draw_colored_polygon(scaled, Color("#3fc7b4"))
    ci.draw_colored_polygon(PackedVector2Array([scaled[0], scaled[1], c]), Color("#7ff0dd"))
    ci.draw_colored_polygon(PackedVector2Array([scaled[0], c, scaled[3]]), Color("#b8fff0"))
    ci.draw_polyline(closed(scaled), Color("#e6fffa"), 1.4, true)
    # sayap tipis
    for s in [-1.0, 1.0]:
        var wy := sin(t * 5.0) * 2.0
        ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * r * 0.55, -2.0), c + Vector2(s * r * 1.6, -r * 0.5 + wy), c + Vector2(s * r * 1.25, r * 0.15 + wy)]), Color(0.8, 1.0, 0.96, 0.55))
    sparkles(ci, c, r, t, Color(0.8, 1.0, 0.96))
