extends Node2D
# Angka damage melayang ala game AAA.

var text := ""
var color := Color.WHITE
var life := 0.0
const MAX_LIFE := 0.85


func _ready() -> void:
    z_index = 20


func _process(delta: float) -> void:
    life += delta
    position.y -= 52.0 * delta
    if life >= MAX_LIFE:
        queue_free()
        return
    queue_redraw()


func _draw() -> void:
    var a := 1.0 - clampf((life - 0.45) / 0.4, 0.0, 1.0)
    var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - life * 9.0)
    var f := ThemeDB.fallback_font
    var fs := int(20.0 * pop)
    var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
    var pos := Vector2(-w * 0.5, 0.0)
    draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, a * 0.9))
    draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color.r, color.g, color.b, a))
