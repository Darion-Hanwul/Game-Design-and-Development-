extends Node2D
# Efek letupan partikel kecil (musuh mati / hantaman gada).

var color := Color("#1a1722")
var life := 0.0
var max_life := 0.55
var parts: Array = []


func _ready() -> void:
    z_index = 5
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    for i in range(16):
        parts.append({
            "a": rng.randf() * TAU,
            "s": rng.randf_range(40.0, 150.0),
            "r": rng.randf_range(2.0, 5.0)
        })


func _process(delta: float) -> void:
    life += delta
    if life >= max_life:
        queue_free()
        return
    queue_redraw()


func _draw() -> void:
    var k := life / max_life
    for p in parts:
        var a: float = p["a"]
        var s: float = p["s"]
        var r: float = p["r"] * (1.0 - k)
        var pos := Vector2(cos(a), sin(a)) * s * k + Vector2(0.0, -30.0 * k)
        draw_rect(Rect2(pos - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color(color.r, color.g, color.b, 1.0 - k))
