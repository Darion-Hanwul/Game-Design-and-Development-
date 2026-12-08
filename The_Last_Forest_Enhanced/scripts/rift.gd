extends Node2D
# Retakan dimensi rahasia menuju HIDDEN BOSS. Tak terlihat sampai ditemukan.

var t := 0.0
var open_t := 0.0
var revealed := false


func reveal() -> void:
    revealed = true


func _process(delta: float) -> void:
    t += delta
    if revealed:
        open_t = minf(1.0, open_t + delta * 0.8)
    queue_redraw()


func _draw() -> void:
    if open_t <= 0.0:
        return
    var k := open_t
    draw_circle(Vector2(0, -70), 120.0 * k, Color(0.3, 1.0, 0.95, 0.10))
    for i in range(5):
        var h := 150.0 * k - float(i) * 6.0
        var w := (26.0 - float(i) * 4.0) * k
        draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-w, -h * 0.5 + sin(t * 3.0 + float(i)) * 4.0), Vector2(0, -h), Vector2(w, -h * 0.5 + cos(t * 3.0 + float(i)) * 4.0)]), Color(0.1 + 0.15 * float(i), 0.8, 1.0, 0.18 + 0.1 * float(i)))
    for i in range(12):
        var a := t * 2.0 + float(i) * 0.5
        draw_rect(Rect2(sin(a) * 26.0 * k, -fmod(t * 50.0 + float(i) * 14.0, 150.0), 3, 3), Color(0.8, 1.0, 1.0, 0.8))
