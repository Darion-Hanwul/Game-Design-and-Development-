extends Control
# Bilah HP boss di tengah atas layar.

var title := ""
var sub := ""
var ratio := 1.0
var shown := 1.0
var fill := 1.0
var color := Color("#ff5a6a")
var shield_ratio := 0.0
var shield_val := 0
var phase_no := 0


func _ready() -> void:
    modulate.a = Settings.ui_opacity()
    Settings.changed.connect(func() -> void: modulate.a = Settings.ui_opacity())


func update_state(t: String, s: String, r: float, c: Color) -> void:
    title = t
    sub = s
    ratio = r
    color = c


func set_shield(r: float, v: int, ph: int) -> void:
    shield_ratio = r
    shield_val = v
    phase_no = ph


func _process(delta: float) -> void:
    shown = move_toward(shown, ratio, delta * 0.5) if shown > ratio else move_toward(shown, ratio, delta * 1.1)
    fill = move_toward(fill, ratio, delta * 1.1) if fill < ratio else ratio
    queue_redraw()


# Teks dengan jarak antar-huruf (gaya judul Kena).
func _spaced(f: Font, pos: Vector2, text: String, fs: int, col: Color, sp: float, center_x: float = -1.0) -> void:
    var total_w := 0.0
    for ch in text:
        total_w += f.get_string_size(String(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sp
    var x := pos.x if center_x < 0.0 else center_x - (total_w - sp) * 0.5
    for ch in text:
        var cs := String(ch)
        draw_string(f, Vector2(x, pos.y), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
        x += f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sp


# Bilah boss gaya Kena: garis merah tipis di tengah atas, nama samar di atasnya.
func _draw() -> void:
    var w := minf(size.x * 0.46, 560.0)
    var x := (size.x - w) * 0.5
    var y := 52.0
    var f := ThemeDB.fallback_font
    var tcol := Color(1.0, 0.92, 0.92, 0.72)
    _spaced(f, Vector2(0.0, y - 12.0), title.to_upper(), 15, Color(0, 0, 0, 0.6), 4.0, size.x * 0.5 + 1.0)
    _spaced(f, Vector2(0.0, y - 13.0), title.to_upper(), 15, tcol, 4.0, size.x * 0.5)
    # lintasan gelap + cahaya tipis
    draw_rect(Rect2(x - 1.0, y - 1.0, w + 2.0, 6.0), Color(0, 0, 0, 0.55))
    var fr := clampf(fill, 0.0, 1.0)
    var sh := clampf(shown, 0.0, 1.0)
    draw_rect(Rect2(x, y, w, 4.0), Color(0.08, 0.02, 0.03, 0.9))
    # jejak damage (merah muda pucat) lalu isi merah
    draw_rect(Rect2(x, y, w * sh, 4.0), Color(1.0, 0.75, 0.72, 0.85))
    draw_rect(Rect2(x, y - 3.0, w * fr, 10.0), Color(color.r, color.g, color.b, 0.12))
    draw_rect(Rect2(x, y, w * fr, 4.0), Color("#c8352f").lerp(color, 0.35))
    draw_rect(Rect2(x, y, w * fr, 1.0), Color(1, 1, 1, 0.3))
    if fr > 0.01:
        draw_rect(Rect2(x + w * fr - 1.0, y - 2.0, 2.0, 8.0), Color(1, 0.9, 0.88, 0.9))
    # perisai (Hollow King): garis cyan tipis di bawah
    if shield_ratio > 0.0:
        var sr := clampf(shield_ratio, 0.0, 1.0)
        draw_rect(Rect2(x, y + 8.0, w, 3.0), Color(0.03, 0.1, 0.12, 0.8))
        draw_rect(Rect2(x, y + 8.0, w * sr, 3.0), Color("#6ff2ff"))
        draw_rect(Rect2(x, y + 8.0, w * sr, 1.0), Color(1, 1, 1, 0.5))
        _spaced(f, Vector2(x + w - 90.0, y + 25.0), "PERISAI  %d" % shield_val, 11, Color("#8ff7ff"), 2.0)
    if phase_no > 0:
        _spaced(f, Vector2(x, y + 25.0), "FASE %d" % phase_no, 11, Color("#ffd35a"), 3.0)
    if sub != "":
        _spaced(f, Vector2(0.0, y + 25.0), sub, 11, Color(0.8, 0.85, 0.95, 0.6), 2.0, size.x * 0.5)
