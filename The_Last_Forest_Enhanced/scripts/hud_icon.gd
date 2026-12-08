extends Control
# Ikon HUD Koin / Potion dengan animasi "pop" ketika jumlahnya berubah.
const Art = preload("res://scripts/pickup_art.gd")
var kind := "coin"
var t := 0.0
var pop := 0.0


func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
    t += delta
    pop = maxf(0.0, pop - delta * 3.2)
    queue_redraw()


func bump() -> void:
    pop = 1.0


func _draw() -> void:
    var k := 1.0 + pop * 0.35
    var c := size * 0.5
    var r := minf(size.x, size.y) * 0.34 * k
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if kind == "coin":
        Art.draw_coin(self, c, r, t, true)
    else:
        Art.draw_potion(self, c + Vector2(0.0, r * 0.1), r * 1.25, t)
