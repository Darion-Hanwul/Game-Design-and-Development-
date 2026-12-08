extends Node2D
# Gerbang keluar: lengkung batu berlumut dengan portal bercahaya.
# Terkunci (merah) selama musuh penjaga masih hidup, terbuka (biru/cyan) setelah semua musuh dikalahkan.

@export var dark := false
var locked := true
var t := 0.0


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    var pc := Color("#ff4a4a") if locked else (Color("#7fe8ff") if not dark else Color("#9ec4ff"))
    var stone := Color("#4b5a5e")
    var stone_l := Color("#6b7f82")
    var stone_d := Color("#2f3b3e")
    var moss := Color("#3f8f4f")
    # cahaya sekitar
    draw_circle(Vector2(0.0, -80.0), 115.0, Color(pc.r, pc.g, pc.b, 0.09))
    draw_circle(Vector2(0.0, -80.0), 75.0, Color(pc.r, pc.g, pc.b, 0.11))
    # portal
    draw_rect(Rect2(-30.0, -152.0, 60.0, 152.0), Color(pc.r, pc.g, pc.b, 0.34))
    for i in range(7):
        var y := fmod(t * 50.0 + float(i) * 24.0, 150.0)
        draw_rect(Rect2(-30.0, -y - 2.0, 60.0, 3.0), Color(1, 1, 1, 0.28 * (1.0 - y / 150.0)))
    for i in range(10):
        var px := sin(t * 1.6 + float(i) * 0.9) * 22.0
        var py := -fmod(t * 30.0 + float(i) * 15.0, 150.0)
        draw_rect(Rect2(px - 1.0, py, 3.0, 3.0), Color(1, 1, 1, 0.7))
    # jeruji segel jika terkunci
    if locked:
        for bx in [-18.0, 0.0, 18.0]:
            draw_rect(Rect2(bx - 2.0, -152.0, 4.0, 152.0), Color("#2a1215"))
            draw_rect(Rect2(bx - 1.0, -152.0, 2.0, 152.0), Color("#ff7a7a"))
    # pilar
    draw_rect(Rect2(-54.0, -162.0, 24.0, 162.0), stone)
    draw_rect(Rect2(30.0, -162.0, 24.0, 162.0), stone)
    draw_rect(Rect2(-54.0, -162.0, 5.0, 162.0), stone_l)
    draw_rect(Rect2(30.0, -162.0, 5.0, 162.0), stone_l)
    draw_rect(Rect2(-33.0, -162.0, 3.0, 162.0), stone_d)
    draw_rect(Rect2(51.0, -162.0, 3.0, 162.0), stone_d)
    for i in range(7):
        var by := -float(i) * 24.0 - 24.0
        draw_rect(Rect2(-54.0, by, 24.0, 2.0), stone_d)
        draw_rect(Rect2(30.0, by, 24.0, 2.0), stone_d)
    # lengkung atas
    draw_rect(Rect2(-60.0, -190.0, 120.0, 30.0), stone)
    draw_rect(Rect2(-60.0, -190.0, 120.0, 5.0), stone_l)
    draw_rect(Rect2(-60.0, -164.0, 120.0, 4.0), stone_d)
    draw_rect(Rect2(-12.0, -198.0, 24.0, 12.0), stone_l)
    # lumut
    for m in [[-54.0, -120.0, 14.0, 8.0], [38.0, -60.0, 16.0, 8.0], [-60.0, -190.0, 30.0, 6.0], [20.0, -190.0, 30.0, 6.0], [-54.0, -30.0, 18.0, 10.0]]:
        draw_rect(Rect2(m[0], m[1], m[2], m[3]), moss)
    # rune bercahaya
    var glow := 0.5 + 0.5 * sin(t * 2.5)
    for ry in [-140.0, -100.0, -60.0]:
        draw_rect(Rect2(-44.0, ry, 4.0, 8.0), Color(pc.r, pc.g, pc.b, 0.4 + 0.5 * glow))
        draw_rect(Rect2(40.0, ry + 10.0, 4.0, 8.0), Color(pc.r, pc.g, pc.b, 0.4 + 0.5 * (1.0 - glow)))
