extends Node2D
# Jurang VOID: kegelapan ungu yang menelan siapa pun yang jatuh ke dalamnya.
# Titik asal = pojok kiri-atas jurang (permukaan tanah).

@export var size := Vector2(170.0, 300.0)
var t := 0.0
var motes: Array = []


func _ready() -> void:
    z_index = -1   # di belakang tebing tanah
    var rng := RandomNumberGenerator.new()
    rng.seed = int(position.x)
    for i in range(18):
        motes.append({
            "x": rng.randf_range(8.0, size.x - 8.0),
            "s": rng.randf_range(14.0, 40.0),
            "o": rng.randf_range(0.0, 10.0),
            "r": rng.randf_range(1.5, 3.5)
        })


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    var rows := 24
    for i in range(rows):
        var k := float(i) / float(rows - 1)
        var h := size.y / float(rows) + 1.0
        var col := Color(0.30, 0.10, 0.55, 0.0).lerp(Color(0.015, 0.0, 0.04, 1.0), clampf(k * 1.6, 0.0, 1.0))
        draw_rect(Rect2(0.0, k * size.y, size.x, h), col)
    # kabut ungu berdenyut di dasar
    var pulse := 0.5 + 0.5 * sin(t * 2.0)
    draw_rect(Rect2(0.0, size.y * 0.55, size.x, size.y * 0.45), Color(0.55, 0.2, 1.0, 0.10 + 0.08 * pulse))
    # partikel yang naik dari kegelapan
    for m in motes:
        var s: float = m["s"]
        var y := fposmod(size.y - (t + float(m["o"])) * s, size.y)
        var a := clampf(1.0 - y / size.y, 0.0, 1.0) * 0.8
        var r: float = m["r"]
        draw_rect(Rect2(float(m["x"]) - r, y, r * 2.0, r * 2.0), Color(0.72, 0.5, 1.0, a))
    # garis peringatan di tepi atas jurang
    draw_rect(Rect2(0.0, 0.0, size.x, 3.0), Color(0.7, 0.35, 1.0, 0.35 + 0.3 * pulse))
