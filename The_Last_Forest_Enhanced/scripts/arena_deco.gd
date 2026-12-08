extends Node2D
# Dekorasi arena: lingkaran rune di lantai (Stage 5) / cincin jurang (Stage 6).

@export var kind := "ruins"
@export var center_x := 1200.0
var t := 0.0


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    var gy := 470.0 - 4.0
    var pulse := 0.5 + 0.5 * sin(t * 1.4)
    draw_set_transform(Vector2(center_x, gy), 0.0, Vector2(1.0, 0.075))
    if kind == "eclipse":
        # Blood-red eclipse, broken orbital rings and star sigils.
        draw_circle(Vector2(0, -1450), 260.0, Color(0.62, 0.025, 0.055, 0.16 + 0.05 * pulse))
        draw_circle(Vector2(0, -1450), 190.0, Color(0.9, 0.08, 0.1, 0.22))
        draw_arc(Vector2(0, -1450), 300.0, 0.0, TAU, 96, Color(1.0, 0.18, 0.2, 0.72), 10.0)
        draw_arc(Vector2(0, -1450), 340.0, t * 0.08, t * 0.08 + TAU * 0.82, 96, Color(0.75, 0.42, 1.0, 0.55), 5.0)
        for i in range(18):
            var a := float(i) / 18.0 * TAU + t * 0.035
            var r := 365.0 + sin(t * 1.7 + float(i)) * 16.0
            draw_circle(Vector2(cos(a) * r, -1450.0 + sin(a) * r), 4.0 + pulse * 2.0, Color("#ffb0a0"))
        draw_circle(Vector2.ZERO, 390.0, Color(0.6, 0.02, 0.06, 0.10))
        draw_arc(Vector2.ZERO, 370.0, 0.0, TAU, 96, Color("#8f2838"), 12.0)
        draw_arc(Vector2.ZERO, 325.0, t * 0.12, t * 0.12 + TAU * 0.92, 96, Color("#d86b79"), 5.0)
        for i in range(16):
            var a2 := float(i) / 16.0 * TAU
            draw_line(Vector2(cos(a2) * 120.0, sin(a2) * 120.0), Vector2(cos(a2) * 365.0, sin(a2) * 365.0), Color(0.85, 0.16, 0.24, 0.22 + 0.12 * pulse), 3.0)
    elif kind == "ruins":
        draw_circle(Vector2.ZERO, 380.0, Color(0.9, 0.7, 0.45, 0.08))
        draw_arc(Vector2.ZERO, 360.0, 0.0, TAU, 96, Color(0.82, 0.76, 0.62, 0.9), 14.0)
        draw_arc(Vector2.ZERO, 330.0, 0.0, TAU, 96, Color(0.55, 0.5, 0.42, 0.9), 5.0)
        for i in range(12):
            var a := float(i) / 12.0 * TAU
            draw_arc(Vector2.ZERO, 300.0, a, a + 0.28, 10, Color(0.85, 0.18 + 0.1 * pulse, 0.2, 0.7 + 0.3 * pulse), 12.0)
        draw_arc(Vector2.ZERO, 215.0, 0.0, TAU, 80, Color(0.85, 0.2, 0.22, 0.45 + 0.4 * pulse), 8.0)
        draw_arc(Vector2.ZERO, 130.0, 0.0, TAU, 64, Color(0.85, 0.2, 0.22, 0.35 + 0.4 * pulse), 6.0)
        for i in range(6):
            var a2 := float(i) / 6.0 * TAU + t * 0.1
            draw_line(Vector2(cos(a2) * 130.0, sin(a2) * 130.0), Vector2(cos(a2 + 2.1) * 215.0, sin(a2 + 2.1) * 215.0), Color(0.9, 0.25, 0.25, 0.35 + 0.3 * pulse), 4.0)
    else:
        draw_circle(Vector2.ZERO, 300.0, Color(0.3, 1.0, 0.95, 0.06 + 0.04 * pulse))
        draw_arc(Vector2.ZERO, 280.0, 0.0, TAU, 80, Color(0.32, 1.0, 0.95, 0.5 + 0.4 * pulse), 8.0)
        draw_arc(Vector2.ZERO, 180.0, t * 0.4, t * 0.4 + TAU * 0.8, 64, Color(0.7, 0.5, 1.0, 0.7), 6.0)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
