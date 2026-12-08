extends Node2D
# Berkas cahaya volumetrik (god rays) + debu melayang. Dipasang di CanvasLayer di belakang dunia.
var color := Color(1.0, 0.86, 0.55)
var t := 0.0
var motes: Array = []


func _ready() -> void:
    var m := CanvasItemMaterial.new()
    m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    material = m
    for i in range(46):
        motes.append(Vector2(randf(), randf()))


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    var sz := get_viewport_rect().size
    # beberapa berkas miring dari kanan-atas, tiap berkas berdenyut sendiri
    for i in range(7):
        var f := float(i) / 6.0
        var x0 := sz.x * (0.35 + f * 0.75) + sin(t * 0.25 + float(i)) * 30.0
        var w0 := 34.0 + 26.0 * sin(float(i) * 2.1)
        var lean := -sz.x * 0.38
        var a := (0.055 + 0.04 * sin(t * 0.6 + float(i) * 1.7)) * (0.7 + 0.3 * f)
        var top := Color(color.r, color.g, color.b, a)
        var bot := Color(color.r, color.g, color.b, 0.0)
        var pts := PackedVector2Array([Vector2(x0, -30.0), Vector2(x0 + w0, -30.0), Vector2(x0 + w0 * 2.6 + lean, sz.y + 20.0), Vector2(x0 + lean - w0 * 0.6, sz.y + 20.0)])
        draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
    # debu / spora yang berkilau di dalam berkas
    for i in range(motes.size()):
        var m: Vector2 = motes[i]
        var px := fposmod(m.x * sz.x + t * (6.0 + float(i % 5) * 3.0), sz.x)
        var py := fposmod(m.y * sz.y + sin(t * 0.7 + float(i)) * 14.0 - t * 4.0, sz.y)
        var tw := 0.35 + 0.65 * maxf(0.0, sin(t * 1.5 + float(i) * 2.3))
        draw_circle(Vector2(px, py), 1.2 + float(i % 3) * 0.6, Color(color.r, color.g, color.b, 0.28 * tw))
