extends Node2D
# Efek pada katana menu: kain merah berkibar tertiup angin (mode "ribbon") atau kilau yang menyapu bilah ("glint").
# Koordinat lokal = koordinat piksel logika sprite katana.

const MenuArt = preload("res://scripts/menu_art_data.gd")

@export var mode := "ribbon"
var t := 0.0


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    if mode == "ribbon":
        _draw_ribbon()
    else:
        _draw_glint()


func _draw_ribbon() -> void:
    var a: Vector2 = MenuArt.RIBBON_ANCHOR
    _tail(a + Vector2(-8.0, 2.5), 84.0, 7.0, 1.7, Color("#7d1a22"), Color("#c23a44"))
    _tail(a + Vector2(-8.0, -1.5), 62.0, 5.5, 0.0, Color("#8e1c24"), Color("#d44a52"))
    # simpul kain
    draw_rect(Rect2(a.x - 10.5, a.y - 4.0, 21.0, 8.0), Color("#7d1a22"))
    draw_rect(Rect2(a.x - 10.5, a.y - 4.0, 21.0, 2.0), Color("#b3303a"))
    draw_rect(Rect2(a.x + 6.5, a.y - 4.0, 4.0, 8.0), Color(0.85, 0.35, 0.3, 0.8))


func _tail(origin: Vector2, length: float, width: float, ph: float, c1: Color, c2: Color) -> void:
    var n := 16
    var gust := 0.75 + 0.25 * sin(t * 0.6 + ph)
    var tops: Array = []
    var widths: Array = []
    for i in range(n + 1):
        var k := float(i) / float(n)
        var wave := sin(t * 3.4 - k * 5.0 + ph) * (2.0 + 9.0 * k) * gust
        var wave2 := sin(t * 5.7 - k * 8.0 + ph * 2.0) * 2.0 * k
        tops.append(origin + Vector2(-k * length * (0.86 + 0.14 * gust), wave + wave2 + k * k * 10.0))
        widths.append(width * (1.0 - 0.5 * k))
    for i in range(n):
        var k0 := float(i) / float(n)
        var p0: Vector2 = tops[i]
        var p1: Vector2 = tops[i + 1]
        var w0: float = widths[i]
        var w1: float = widths[i + 1]
        var col := c1.lerp(c2, k0)
        draw_colored_polygon(PackedVector2Array([p0, p1, p1 + Vector2(0.0, w1), p0 + Vector2(0.0, w0)]), col)


func _draw_glint() -> void:
    var period := 7.5
    var ph := fposmod(t, period) / period
    if ph > 0.05 and ph < 0.5:
        var k := (ph - 0.05) / 0.45
        var y := lerpf(196.0, 470.0, k * k * (3.0 - 2.0 * k))
        var x: float = MenuArt.sword_x(y) + 2.5
        _flare(Vector2(x, y), sin(k * PI))
    var g := fposmod(t + 3.2, period) / period
    if g > 0.1 and g < 0.3:
        var f := sin((g - 0.1) / 0.2 * PI)
        _flare(Vector2(MenuArt.sword_x(158.0) + 22.0, 158.0), f * 0.6)


func _flare(p: Vector2, f: float) -> void:
    if f <= 0.01:
        return
    for i in range(6):
        draw_circle(p, 16.0 - float(i) * 2.4, Color(1.0, 0.9, 0.7, 0.045 * f * float(i + 1)))
    var warm := Color(1.0, 0.95, 0.82, 0.9 * f)
    draw_line(p + Vector2(-34.0, 0.0) * f, p + Vector2(34.0, 0.0) * f, warm, 1.5)
    draw_line(p + Vector2(0.0, -30.0) * f, p + Vector2(0.0, 30.0) * f, warm, 1.5)
    draw_line(p + Vector2(-16.0, -16.0) * f, p + Vector2(16.0, 16.0) * f, Color(1.0, 0.95, 0.82, 0.5 * f), 1.0)
    draw_line(p + Vector2(-16.0, 16.0) * f, p + Vector2(16.0, -16.0) * f, Color(1.0, 0.95, 0.82, 0.5 * f), 1.0)
    var a: Vector2 = Vector2(MenuArt.sword_x(p.y - 28.0) + 2.5, p.y - 28.0)
    var b: Vector2 = Vector2(MenuArt.sword_x(p.y + 28.0) + 2.5, p.y + 28.0)
    draw_line(a, b, Color(1.0, 0.95, 0.85, 0.45 * f), 4.0)
