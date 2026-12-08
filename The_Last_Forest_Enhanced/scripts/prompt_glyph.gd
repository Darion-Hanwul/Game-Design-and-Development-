extends Control
# Ikon tombol untuk satu aksi. Otomatis berganti antara keycap (keyboard) dan
# tombol gamepad (Xbox / PlayStation / Switch) mengikuti perangkat terakhir yang dipakai.

const H := 26.0
const GAP := 4.0
const FS := 13
const ST_XBOX := 0
const ST_PS := 1

const C_BODY := Color(0.09, 0.1, 0.12, 0.95)
const C_EDGE := Color(0.42, 0.47, 0.54, 1.0)
const C_INK := Color("#eef2f6")
const C_SOFT := Color("#aab4c0")
const C_TRIG := Color("#8fd3ff")

var action := ""
var tokens: Array = []
var widths: Array = []

var _cap: StyleBoxFlat
var _pill: StyleBoxFlat
var _trig: StyleBoxFlat


func _init() -> void:
    _cap = _make_box(C_EDGE, 3, 5)
    _pill = _make_box(C_EDGE, 2, 13)
    _trig = _make_box(C_TRIG, 2, 13)
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _make_box(edge: Color, bottom: int, radius: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = C_BODY
    s.border_color = edge
    s.set_border_width_all(1)
    s.border_width_bottom = bottom
    s.set_corner_radius_all(radius)
    return s


func _ready() -> void:
    if not Prompts.mode_changed.is_connected(_on_mode):
        Prompts.mode_changed.connect(_on_mode)
    _rebuild()


func setup(a: String) -> void:
    action = a
    _rebuild()


func _on_mode(_is_pad: bool) -> void:
    _rebuild()


func _rebuild() -> void:
    tokens = Prompts.tokens_for(action)
    widths.clear()
    var total := 0.0
    for i in range(tokens.size()):
        var w := _token_width(String(tokens[i]))
        widths.append(w)
        total += w
        if i > 0:
            total += GAP
    custom_minimum_size = Vector2(total, H)
    queue_redraw()


func _text_w(txt: String, fs: int = FS) -> float:
    return ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _token_width(tok: String) -> float:
    match tok:
        "FACE_S", "FACE_E", "FACE_W", "FACE_N", "L3", "R3", "LS", "RS", "DPAD", "UP", "DOWN", "LEFT", "RIGHT":
            return H
        "LB", "RB", "LT", "RT", "START", "BACK":
            return maxf(H + 14.0, _text_w(Prompts.token_text(tok), 12) + 24.0)
    return maxf(H + 2.0, _text_w(Prompts.token_text(tok)) + 18.0)


func _draw() -> void:
    var x := 0.0
    for i in range(tokens.size()):
        var w: float = widths[i]
        _draw_token(String(tokens[i]), Rect2(x, 0.0, w, H))
        x += w + GAP


func _draw_token(tok: String, r: Rect2) -> void:
    var c := r.get_center()
    match tok:
        "FACE_S", "FACE_E", "FACE_W", "FACE_N":
            _draw_face(tok, c)
        "L3", "R3":
            _draw_stick(c, tok)
        "LS":
            _draw_stick(c, "L")
        "RS":
            _draw_stick(c, "R")
        "DPAD":
            _draw_dpad(c)
        "LB", "RB", "START", "BACK":
            draw_style_box(_pill, r)
            _text(Prompts.token_text(tok), c + Vector2(0, -1), C_INK, 12)
        "LT", "RT":
            draw_style_box(_trig, r)
            _text(Prompts.token_text(tok), c + Vector2(0, -1), C_INK, 12)
        "UP", "DOWN", "LEFT", "RIGHT":
            draw_style_box(_cap, r)
            _arrow(tok, c + Vector2(0, -1))
        _:
            draw_style_box(_cap, r)
            _text(Prompts.token_text(tok), c + Vector2(0, -1), C_INK, FS)


func _text(txt: String, c: Vector2, col: Color, fs: int) -> void:
    var font := ThemeDB.fallback_font
    var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
    var y := c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
    draw_string(font, Vector2(c.x - sz.x * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_face(tok: String, c: Vector2) -> void:
    var r := H * 0.5 - 1.0
    draw_circle(c, r, C_BODY)
    var st: int = Prompts.style
    if st == ST_PS:
        draw_arc(c, r, 0.0, TAU, 28, C_EDGE, 1.5)
        var s := 5.0
        match tok:
            "FACE_S":
                var col := Color("#7aa7ff")
                draw_line(c + Vector2(-s, -s), c + Vector2(s, s), col, 2.0)
                draw_line(c + Vector2(s, -s), c + Vector2(-s, s), col, 2.0)
            "FACE_E":
                draw_arc(c, s + 0.5, 0.0, TAU, 20, Color("#ff6b6b"), 2.0)
            "FACE_W":
                draw_rect(Rect2(c - Vector2(s, s), Vector2(s * 2.0, s * 2.0)), Color("#ff8ad0"), false, 2.0)
            "FACE_N":
                var tri := PackedVector2Array([c + Vector2(0, -s - 1.0), c + Vector2(s + 1.0, s), c + Vector2(-s - 1.0, s), c + Vector2(0, -s - 1.0)])
                draw_polyline(tri, Color("#58d6a0"), 2.0)
    else:
        var col := C_INK
        if st == ST_XBOX:
            match tok:
                "FACE_S":
                    col = Color("#6bd36f")
                "FACE_E":
                    col = Color("#ff5a4a")
                "FACE_W":
                    col = Color("#4aa3ff")
                "FACE_N":
                    col = Color("#ffd35a")
        draw_arc(c, r, 0.0, TAU, 28, col if st == ST_XBOX else C_EDGE, 2.0)
        _text(Prompts.token_text(tok), c, col, 14)


func _draw_stick(c: Vector2, txt: String) -> void:
    var r := H * 0.5 - 1.0
    draw_circle(c, r, C_BODY)
    draw_arc(c, r, 0.0, TAU, 28, C_EDGE, 2.0)
    draw_arc(c, r - 4.0, 0.0, TAU, 24, Color(1, 1, 1, 0.12), 1.0)
    _text(txt, c, C_INK, 11)


func _draw_dpad(c: Vector2) -> void:
    var r := H * 0.5 - 1.0
    draw_circle(c, r, C_BODY)
    draw_arc(c, r, 0.0, TAU, 28, C_EDGE, 1.5)
    draw_rect(Rect2(c + Vector2(-8.0, -2.5), Vector2(16.0, 5.0)), C_SOFT)
    draw_rect(Rect2(c + Vector2(-2.5, -8.0), Vector2(5.0, 16.0)), C_SOFT)


func _arrow(tok: String, c: Vector2) -> void:
    var s := 5.0
    var pts := PackedVector2Array()
    match tok:
        "UP":
            pts = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, s * 0.7), c + Vector2(-s, s * 0.7)])
        "DOWN":
            pts = PackedVector2Array([c + Vector2(0, s), c + Vector2(-s, -s * 0.7), c + Vector2(s, -s * 0.7)])
        "LEFT":
            pts = PackedVector2Array([c + Vector2(-s, 0), c + Vector2(s * 0.7, s), c + Vector2(s * 0.7, -s)])
        "RIGHT":
            pts = PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.7, -s), c + Vector2(-s * 0.7, s)])
    draw_colored_polygon(pts, C_INK)
