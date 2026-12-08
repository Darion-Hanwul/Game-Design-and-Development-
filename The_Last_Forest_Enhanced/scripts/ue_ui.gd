extends RefCounted
# Pustaka gaya UI sinematik: panel gelap, aksen biru, tipografi lebar, keycap.

const ACCENT := Color("#2fa8ff")
const ACCENT_L := Color("#8fd3ff")
const INK := Color("#eef2f6")
const SOFT := Color("#aab4c0")
const DIM := Color("#79828d")
const GOLD := Color("#ffd35a")
const BAD := Color("#ff5a4a")
const GOOD := Color("#6bf0b0")
const PANEL := Color(0.045, 0.05, 0.06, 0.86)
const Glyph = preload("res://scripts/prompt_glyph.gd")
const Bar = preload("res://scripts/prompt_bar.gd")


static func spaced(sp: int) -> FontVariation:
    var f := FontVariation.new()
    f.base_font = ThemeDB.fallback_font
    f.spacing_glyph = sp
    return f


static func label(text: String, size: int, color: Color = INK, spacing: int = 0) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    if spacing != 0:
        l.add_theme_font_override("font", spaced(spacing))
    return l


static func box(fill: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = fill
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_corner_radius_all(radius)
    return s


static func keycap(text: String) -> PanelContainer:
    var pc := PanelContainer.new()
    var s := box(Color(0.09, 0.1, 0.12, 0.95), Color(0.42, 0.47, 0.54, 1.0), 1, 4)
    s.border_width_bottom = 3
    s.content_margin_left = 9.0
    s.content_margin_right = 9.0
    s.content_margin_top = 2.0
    s.content_margin_bottom = 2.0
    pc.add_theme_stylebox_override("panel", s)
    pc.custom_minimum_size = Vector2(28.0, 0.0)
    var l := label(text, 13, INK)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pc.add_child(l)
    pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return pc


# Ikon tombol adaptif (keyboard <-> gamepad) untuk sebuah aksi.
static func glyph(action: String) -> Control:
    var g := Glyph.new()
    g.setup(action)
    return g


# Baris petunjuk tombol adaptif. Item: [[aksi, ...], "TEKS"]; daftar gamepad opsional.
static func prompt_bar(kb: Array, pad: Array = [], fs: int = 12) -> HBoxContainer:
    var b := Bar.new()
    b.setup(kb, pad, fs)
    return b


# Tombol menu gaya UE: teks rata kiri, garis aksen biru di kiri saat hover/fokus.
static func menu_button(text: String, w: float = 400.0) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(w, 54.0)
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    b.focus_mode = Control.FOCUS_ALL
    b.add_theme_font_size_override("font_size", 20)
    b.add_theme_font_override("font", spaced(5))
    b.add_theme_color_override("font_color", SOFT)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_focus_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", ACCENT_L)
    b.add_theme_color_override("font_disabled_color", DIM)
    var normal := box(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), 0, 0)
    normal.border_width_left = 3
    normal.content_margin_left = 24.0
    var hover := box(Color(1, 1, 1, 0.07), ACCENT, 0, 0)
    hover.border_width_left = 3
    hover.content_margin_left = 30.0
    var pressed := box(Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.25), ACCENT, 0, 0)
    pressed.border_width_left = 3
    pressed.content_margin_left = 30.0
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("focus", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("disabled", normal)
    return b


static func radial_texture(inner: Color, outer: Color, start: float = 0.0, stop: float = 1.0) -> GradientTexture2D:
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([start, stop])
    grad.colors = PackedColorArray([inner, outer])
    var gt := GradientTexture2D.new()
    gt.gradient = grad
    gt.fill = GradientTexture2D.FILL_RADIAL
    gt.fill_from = Vector2(0.5, 0.5)
    gt.fill_to = Vector2(1.0, 0.5)
    gt.width = 256
    gt.height = 256
    return gt


static func additive() -> CanvasItemMaterial:
    var m := CanvasItemMaterial.new()
    m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    return m


# Pasca-proses: bloom (glow) + sedikit kontras/saturasi untuk kesan sinematik.
static func add_env(parent: Node) -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_CANVAS
    env.glow_enabled = true
    env.glow_intensity = 0.85
    env.glow_strength = 1.1
    env.glow_bloom = 0.06
    env.glow_hdr_threshold = 0.8
    env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.07
    env.adjustment_saturation = 1.08
    var we := WorldEnvironment.new()
    we.environment = env
    parent.add_child(we)
