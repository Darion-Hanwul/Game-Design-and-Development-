extends Node2D
# Cahaya lembut aditif (pengganti Light2D yang murah): kolam cahaya berwarna dengan kedip/denyut.
# Dengan HDR 2D + glow, cahaya ini ikut "mekar" (bloom) seperti pencahayaan sinematik.
static var _tex: Texture2D = null

var color := Color(1.0, 0.8, 0.5)
var radius := 120.0
var energy := 0.5
var flicker := 0.0      # kedip acak (api / obor)
var pulse := 0.0        # denyut halus
var t := 0.0


func _ready() -> void:
    var m := CanvasItemMaterial.new()
    m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    material = m
    z_index = 4
    t = randf() * 10.0
    if _tex == null:
        var g := Gradient.new()
        g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
        g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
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
    var e := energy
    if flicker > 0.0:
        e *= 1.0 + flicker * (sin(t * 23.0) * 0.5 + sin(t * 37.0 + 1.3) * 0.5)
    if pulse > 0.0:
        e *= 1.0 + pulse * sin(t * 3.0)
    var r := radius
    draw_texture_rect(_tex, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(color.r * e, color.g * e, color.b * e, 1.0))
