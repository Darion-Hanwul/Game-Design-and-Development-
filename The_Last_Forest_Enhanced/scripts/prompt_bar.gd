extends HBoxContainer
# Baris petunjuk tombol: [ikon] TEKS  [ikon] TEKS ...
# Item berbentuk [[aksi, ...], "TEKS"]. Daftar boleh berbeda untuk keyboard dan gamepad;
# ikonnya sendiri berganti otomatis.

const Glyph = preload("res://scripts/prompt_glyph.gd")

var items_kb: Array = []
var items_pad: Array = []
var font_size := 12
var text_color := Color("#aab4c0")


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_theme_constant_override("separation", 6)
    if not Prompts.mode_changed.is_connected(_on_mode):
        Prompts.mode_changed.connect(_on_mode)


func setup(kb: Array, pad: Array = [], fs: int = 12) -> void:
    items_kb = kb
    items_pad = pad if not pad.is_empty() else kb
    font_size = fs
    _rebuild()


func _on_mode(_is_pad: bool) -> void:
    if items_kb != items_pad:
        _rebuild()


func _rebuild() -> void:
    for c in get_children():
        remove_child(c)
        c.queue_free()
    var items: Array = items_pad if Prompts.pad_mode else items_kb
    for i in range(items.size()):
        var it: Array = items[i]
        for a in it[0]:
            var g := Glyph.new()
            g.setup(String(a))
            g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            add_child(g)
        var l := Label.new()
        l.text = String(it[1])
        l.add_theme_font_size_override("font_size", font_size)
        l.add_theme_color_override("font_color", text_color)
        var fv := FontVariation.new()
        fv.base_font = ThemeDB.fallback_font
        fv.spacing_glyph = 2
        l.add_theme_font_override("font", fv)
        l.mouse_filter = Control.MOUSE_FILTER_IGNORE
        l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        add_child(l)
        if i < items.size() - 1:
            var gap := Control.new()
            gap.custom_minimum_size = Vector2(12, 1)
            gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
            add_child(gap)
