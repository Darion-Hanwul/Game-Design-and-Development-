extends Node2D
# Kunang-kunang yang melayang pelan sebagai suasana hutan.

@export var area := Rect2(0, 100, 1280, 500)
@export var count := 28
@export var tint := Color(0.9, 1.0, 0.6)
var flies: Array = []
var t := 0.0


func _ready() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    for i in range(count):
        flies.append({
            "p": Vector2(area.position.x + rng.randf() * area.size.x, area.position.y + rng.randf() * area.size.y),
            "ph": rng.randf() * TAU,
            "sp": rng.randf_range(0.4, 1.1)
        })


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    for f in flies:
        var p: Vector2 = f["p"]
        var ph: float = f["ph"]
        var sp: float = f["sp"]
        var pos := p + Vector2(sin(t * sp + ph) * 26.0, cos(t * sp * 0.8 + ph * 1.3) * 18.0)
        var a := 0.35 + 0.65 * maxf(0.0, sin(t * 1.6 * sp + ph))
        draw_circle(pos, 6.0, Color(tint.r, tint.g, tint.b, 0.10 * a))
        draw_rect(Rect2(pos - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(tint.r, tint.g, tint.b, a))
