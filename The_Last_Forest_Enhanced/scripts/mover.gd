extends AnimatableBody2D
# Platform bergerak (bolak-balik).
const Earth = preload("res://scripts/earth.gd")

@export var size := Vector2(100.0, 28.0)
@export var travel := Vector2(100.0, 0.0)
@export var period := 3.2
@export var phase := 0.0
@export var theme_name := "forest"
var origin := Vector2.ZERO
var t := 0.0


# Dekorasi: pelat logam di tepi, rune di atas, dan pendorong bercahaya di bawah.
class Deco extends Node2D:
    const PArt = preload("res://scripts/pickup_art.gd")
    var size := Vector2(100.0, 28.0)
    var t := 0.0
    var theme := "forest"

    func _process(delta: float) -> void:
        t += delta
        queue_redraw()

    func _draw() -> void:
        var col := Color(0.5, 0.95, 1.0) if theme != "swamp" else Color(1.0, 0.45, 0.7)
        var pulse := 0.6 + 0.4 * sin(t * 5.0)
        for sx in [14.0, size.x - 14.0]:
            PArt.glow(self, Vector2(sx, size.y + 6.0), 7.0, col, pulse)
            draw_colored_polygon(PackedVector2Array([Vector2(sx - 7.0, size.y - 2.0), Vector2(sx + 7.0, size.y - 2.0), Vector2(sx + 4.0, size.y + 7.0), Vector2(sx - 4.0, size.y + 7.0)]), Color("#2b3140"))
            draw_rect(Rect2(sx - 3.0, size.y + 6.0, 6.0, 2.0), Color(col.r, col.g, col.b, 0.5 + 0.5 * pulse))
            for i in range(3):
                var ph := fmod(t * 1.8 + float(i) * 0.33 + sx, 1.0)
                draw_circle(Vector2(sx + sin(t * 8.0 + float(i)) * 2.0, size.y + 8.0 + ph * 16.0), 1.6 * (1.0 - ph), Color(col.r, col.g, col.b, 0.8 * (1.0 - ph)))
        draw_rect(Rect2(0.0, 2.0, 6.0, size.y - 4.0), Color("#3b4254"))
        draw_rect(Rect2(size.x - 6.0, 2.0, 6.0, size.y - 4.0), Color("#3b4254"))
        draw_rect(Rect2(0.0, 2.0, 6.0, 2.0), Color("#8a94ad"))
        draw_rect(Rect2(size.x - 6.0, 2.0, 6.0, 2.0), Color("#8a94ad"))
        for k in range(int(size.x / 40.0)):
            var rx := 20.0 + float(k) * 40.0
            draw_line(Vector2(rx, -4.0), Vector2(rx + 12.0, -4.0), Color(col.r, col.g, col.b, 0.3 + 0.4 * pulse), 2.0)


func _ready() -> void:
    collision_layer = 1
    collision_mask = 0
    sync_to_physics = true
    origin = position
    var cs := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = size
    cs.shape = rect
    cs.position = size * 0.5
    add_child(cs)
    var vis = Earth.new()
    vis.size = size
    vis.floating = true
    vis.with_collision = false
    vis.theme_name = theme_name
    vis.seed_value = int(origin.x) % 997
    add_child(vis)
    var deco := Deco.new()
    deco.size = size
    deco.theme = theme_name
    add_child(deco)
    t = phase * period


func _physics_process(delta: float) -> void:
    t += delta
    var k := 0.5 - 0.5 * cos(TAU * t / period)
    position = origin + travel * k
