extends CanvasLayer
# Popup hadiah setelah mengalahkan Radahn: banner "GREAT ENEMY FELLED" lalu kartu senjata Starscourge Greatsword.

const UI = preload("res://scripts/ue_ui.gd")
var root: Control
var banner: Label
var card: Control
var icon: Control
var t := 0.0


func _ready() -> void:
    layer = 60
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    var band := ColorRect.new()
    band.color = Color(0, 0, 0, 0.55)
    band.position = Vector2(0, 250)
    band.size = Vector2(1280, 130)
    band.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(band)
    banner = UI.label("GREAT ENEMY FELLED", 56, Color("#e8c46a"), 14)
    banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    banner.position = Vector2(0, 268)
    banner.size = Vector2(1280, 100)
    banner.modulate.a = 0.0
    root.add_child(banner)
    band.modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(band, "modulate:a", 1.0, 0.5)
    tw.parallel().tween_property(banner, "modulate:a", 1.0, 0.9)
    tw.tween_interval(2.4)
    tw.tween_property(band, "modulate:a", 0.0, 0.8)
    tw.parallel().tween_property(banner, "modulate:a", 0.0, 0.8)
    tw.tween_callback(_show_card)


func _show_card() -> void:
    card = Control.new()
    card.position = Vector2(390, 170)
    card.size = Vector2(500, 390)
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.modulate.a = 0.0
    root.add_child(card)
    var bg := ColorRect.new()
    bg.color = Color(0.04, 0.045, 0.06, 0.94)
    bg.size = Vector2(500, 390)
    card.add_child(bg)
    var top := ColorRect.new()
    top.color = Color("#e8a94a")
    top.size = Vector2(500, 3)
    card.add_child(top)
    var tag := UI.label("SENJATA LEGENDARIS DIDAPAT", 13, Color("#e8a94a"), 6)
    tag.position = Vector2(24, 16)
    card.add_child(tag)
    var name_l := UI.label("STARSCOURGE GREATSWORD", 26, UI.INK, 4)
    name_l.position = Vector2(24, 38)
    card.add_child(name_l)
    icon = Control.new()
    icon.position = Vector2(24, 82)
    icon.size = Vector2(452, 96)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.draw.connect(_draw_icon)
    card.add_child(icon)
    var lines := [
        "+150% damage  •  +60% serangan berat  •  +25% kecepatan serang",
        "+30% jangkauan  •  20% kritis  •  5% lifesteal  •  eksekusi +50%",
        "Serangan berat & tebasan penutup melepas GELOMBANG GRAVITASI",
        "Riposte setelah perfect parry 1.8x lebih mematikan",
        "Hanya aktif di NEW GAME +   •   [V] pakai / lepas",
        "40 skill BARU terbuka: GERHANA, SAMURAI, SHINOBI  [U]"
    ]
    var y := 196.0
    for ln in lines:
        var l := UI.label(String(ln), 13, UI.SOFT, 1)
        l.position = Vector2(24, y)
        card.add_child(l)
        y += 26.0
    var hint := UI.label("Disimpan otomatis. Lanjutkan ke gerbang.", 12, UI.DIM, 2)
    hint.position = Vector2(24, 362)
    card.add_child(hint)
    var tw := create_tween()
    tw.tween_property(card, "modulate:a", 1.0, 0.7)
    tw.tween_interval(6.5)
    tw.tween_property(card, "modulate:a", 0.0, 0.8)
    tw.tween_callback(queue_free)


func _process(delta: float) -> void:
    t += delta
    if icon and is_instance_valid(icon):
        icon.queue_redraw()


# Ikon: bilah melengkung ungu-emas dengan alur bara.
func _draw_icon() -> void:
    var n := 24
    var left := PackedVector2Array()
    var right := PackedVector2Array()
    var mid := PackedVector2Array()
    for i in range(n + 1):
        var k := float(i) / float(n)
        var x := 70.0 + k * 360.0
        var y := 52.0 - sin(PI * k * 0.9) * 16.0
        var w := 7.0 * (1.0 - 0.3 * k)
        if k > 0.9:
            w *= maxf(0.1, (1.0 - k) / 0.1)
        left.append(Vector2(x, y - w))
        right.append(Vector2(x, y + w))
        mid.append(Vector2(x, y))
    var poly := PackedVector2Array()
    poly.append_array(left)
    for j in range(right.size() - 1, -1, -1):
        poly.append(right[j])
    icon.draw_colored_polygon(poly, Color("#2f2838"))
    var edge := PackedVector2Array()
    edge.append_array(mid)
    for j in range(right.size() - 1, -1, -1):
        edge.append(right[j])
    icon.draw_colored_polygon(edge, Color("#a98fd0"))
    icon.draw_polyline(mid.slice(2, 20), Color(1.0, 0.48, 0.23, 0.8 + 0.2 * sin(t * 4.0)), 2.0)
    icon.draw_polyline(right, Color("#f0c75a"), 1.5)
    icon.draw_rect(Rect2(62.0, 36.0, 8.0, 32.0), Color("#d7aa55"))
    icon.draw_rect(Rect2(14.0, 46.0, 48.0, 12.0), Color("#7a1f24"))
    icon.draw_circle(Vector2(12.0, 52.0), 7.0, Color("#ff5a2a"))
