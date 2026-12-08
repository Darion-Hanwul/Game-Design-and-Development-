extends Node2D
# Kabut tanah tipis yang bergeser pelan di depan dunia (kedalaman atmosferik).
var color := Color(0.75, 0.9, 0.85)
var t := 0.0
static var _tex: Texture2D = null


func _ready() -> void:
    if _tex == null:
        var g := Gradient.new()
        g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
        g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
        var gt := GradientTexture2D.new()
        gt.gradient = g
        gt.fill = GradientTexture2D.FILL_RADIAL
        gt.fill_from = Vector2(0.5, 0.5)
        gt.fill_to = Vector2(1.0, 0.5)
        gt.width = 128
        gt.height = 128
        _tex = gt


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    var sz := get_viewport_rect().size
    for i in range(9):
        var spd := 7.0 + float(i % 4) * 4.0
        var w := 640.0 + float(i % 3) * 180.0
        var h := 120.0 + float(i % 2) * 50.0
        var x := fposmod(float(i) * 190.0 + t * spd, sz.x + w) - w * 0.5
        var y := sz.y * (0.62 + 0.3 * fposmod(float(i) * 0.37, 1.0)) + sin(t * 0.3 + float(i)) * 8.0
        var a := 0.07 + 0.03 * sin(t * 0.5 + float(i) * 1.3)
        draw_texture_rect(_tex, Rect2(x - w * 0.5, y - h * 0.5, w, h), false, Color(color.r, color.g, color.b, a))
