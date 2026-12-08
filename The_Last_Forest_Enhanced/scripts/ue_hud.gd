extends CanvasLayer
# HUD gaya Spider-Man: nyawa di kiri-atas, jumlah potion & koin di kanan-atas,
# petunjuk tombol berbaris di kiri-bawah, subtitle/pesan di tengah-bawah. Bilah boss ada di tengah-atas (boss_bar.gd).

const UI = preload("res://scripts/ue_ui.gd")
const PArt = preload("res://scripts/pickup_art.gd")
const BAR_W := 340.0
const WHITE := Color("#eef4ff")
const SPIRIT := Color("#5fd8ff")


# Penghitung kanan-atas: ikon + angka besar yang jelas terbaca (potion / koin).
class Counter extends Control:
    const PA = preload("res://scripts/pickup_art.gd")
    var kind := "coin"
    var value := 0
    var digits := 3
    var pop := 0.0
    var t := 0.0
    var empty := false

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func bump() -> void:
        pop = 1.0

    func _process(delta: float) -> void:
        t += delta
        pop = maxf(0.0, pop - delta * 3.0)
        queue_redraw()

    func _draw() -> void:
        var sk := 10.0
        var pts := PackedVector2Array([Vector2(sk, 0.0), Vector2(size.x, 0.0), Vector2(size.x - sk, size.y), Vector2(0.0, size.y)])
        draw_colored_polygon(pts, Color(0.02, 0.03, 0.05, 0.72))
        var edge := Color(1.0, 0.82, 0.3, 0.8)
        if kind == "potion":
            edge = Color(1.0, 0.25, 0.2, 0.9) if empty else Color(1.0, 0.4, 0.5, 0.8)
        draw_line(Vector2(sk, 0.0), Vector2(0.0, size.y), edge, 2.0)
        draw_line(Vector2(0.0, size.y), Vector2(size.x - sk, size.y), Color(edge.r, edge.g, edge.b, 0.5), 1.5)
        var k := 1.0 + pop * 0.25
        var ic := Vector2(30.0, size.y * 0.5)
        if kind == "coin":
            PA.draw_coin(self, ic, 12.0 * k, t, true)
        else:
            PA.draw_potion(self, ic + Vector2(0.0, 1.0), 16.0 * k, t)
        var f := ThemeDB.fallback_font
        var txt := ("x%d" % value) if kind == "potion" else str(value).pad_zeros(digits)
        var fs := 30
        var col := Color(1, 1, 1, 1)
        if kind == "coin":
            col = Color("#ffe9a8")
        elif empty:
            col = Color("#ff7a6a")
        var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        var pos := Vector2(size.x - 16.0 - w, size.y * 0.5 + 10.0)
        draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.85))
        draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# Meter RAGE bersegmen di bawah bilah HP.
class RageBar extends Control:
    var need := 5
    var kills := 0
    var active := false
    var is_ready := false
    var t := 0.0

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _process(delta: float) -> void:
        t += delta
        queue_redraw()

    func _draw() -> void:
        var n := maxi(need, 1)
        var gap := 4.0
        var sw := (size.x - gap * float(n - 1)) / float(n)
        var pulse := 0.5 + 0.5 * sin(t * (10.0 if active else 5.0))
        for i in range(n):
            var x := float(i) * (sw + gap)
            var on := active or is_ready or i < kills
            var col := Color("#5fd8ff")
            if active:
                col = Color("#ffb45c")
            elif is_ready:
                col = Color("#ffe27a")
            draw_rect(Rect2(x, 0.0, sw, size.y), Color(0, 0, 0, 0.55))
            if on:
                var a := 0.95
                if active or is_ready:
                    a = 0.75 + 0.25 * pulse
                draw_rect(Rect2(x, 0.0, sw, size.y), Color(col.r, col.g, col.b, a))
                draw_rect(Rect2(x, 0.0, sw, 2.0), Color(1, 1, 1, 0.4))
            else:
                draw_rect(Rect2(x, 0.0, sw, size.y), Color(col.r, col.g, col.b, 0.12))


var hp := 100.0
var max_hp := 100.0
var trail := 100.0
var initialized := false
var t := 0.0
var hint_t := 0.0

var fill: ColorRect
var trail_bar: ColorRect
var fill_glow: ColorRect
var fill_cap: ColorRect
var hp_label: Label
var regen_label: Label
var regen_on := false
var coin_icon: Counter
var potion_icon: Counter
var rage_bar: RageBar
var rage_label: Label
var hint_panel: Control
var ui_root: Control   # semua elemen HUD (kecuali kilatan damage) — dipakai untuk pengaturan opasitas
var obj_box: VBoxContainer
var obj_label: Label
var obj_fill: ColorRect
var fps_label: Label
var flash_rect: TextureRect
var toast: Control = null
var total := 1
var objective_caption: Label
var _rage_args: Array = [0, false, 0.0, 5]


func _ready() -> void:
    layer = 5
    _build_flash()
    _build_top_left()
    _build_top_right()
    _build_hints()
    # bungkus semua elemen HUD agar opasitasnya bisa diatur (Option / tombol F10)
    ui_root = Control.new()
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ui_root)
    for c in get_children():
        if c != ui_root and c != flash_rect:
            remove_child(c)
            ui_root.add_child(c)
    _apply_opacity()
    Settings.changed.connect(_apply_opacity)
    Prompts.mode_changed.connect(func(_p: bool) -> void:
        hint_t = 0.0
        set_rage(_rage_args[0], _rage_args[1], _rage_args[2], _rage_args[3])
    )


func _apply_opacity() -> void:
    if ui_root:
        ui_root.modulate.a = Settings.ui_opacity()


func setup(stage: int, title: String, tag_text: String = "") -> void:
    var tag := UI.label(tag_text if tag_text != "" else "STAGE  0" + str(stage), 11, Color(SPIRIT.r, SPIRIT.g, SPIRIT.b, 0.85), 5)
    tag.position = Vector2(40, 78)
    (ui_root if ui_root else self).add_child(tag)
    var name_l := UI.label(title, 17, Color(1, 1, 1, 0.9), 4)
    name_l.position = Vector2(40, 92)
    (ui_root if ui_root else self).add_child(name_l)


# KIRI-ATAS: bilah nyawa + meter rage
func _build_top_left() -> void:
    hp_label = UI.label("100 / 100", 14, WHITE, 2)
    hp_label.position = Vector2(40, 16)
    add_child(hp_label)
    regen_label = UI.label("+ AUTO HEAL", 11, UI.GOOD, 3)
    regen_label.position = Vector2(40 + BAR_W - 130, 19)
    regen_label.size = Vector2(130, 16)
    regen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    regen_label.modulate.a = 0.0
    add_child(regen_label)
    var frame := ColorRect.new()
    frame.position = Vector2(38, 39)
    frame.size = Vector2(BAR_W + 4.0, 12)
    frame.color = Color(0, 0, 0, 0.62)
    add_child(frame)
    trail_bar = ColorRect.new()
    trail_bar.position = Vector2(40, 41)
    trail_bar.size = Vector2(BAR_W, 8)
    trail_bar.color = Color(1, 0.55, 0.45, 0.85)
    add_child(trail_bar)
    fill_glow = ColorRect.new()
    fill_glow.position = Vector2(40, 37)
    fill_glow.size = Vector2(BAR_W, 16)
    fill_glow.color = Color(1, 1, 1, 0.08)
    add_child(fill_glow)
    fill = ColorRect.new()
    fill.position = Vector2(40, 41)
    fill.size = Vector2(BAR_W, 8)
    fill.color = WHITE
    add_child(fill)
    for i in range(1, 10):
        var tick := ColorRect.new()
        tick.position = Vector2(40.0 + BAR_W * float(i) / 10.0 - 1.0, 41)
        tick.size = Vector2(2, 8)
        tick.color = Color(0.02, 0.03, 0.04, 0.85)
        add_child(tick)
    fill_cap = ColorRect.new()
    fill_cap.position = Vector2(40, 38)
    fill_cap.size = Vector2(3, 14)
    fill_cap.color = Color(1, 1, 1, 1)
    add_child(fill_cap)
    rage_bar = RageBar.new()
    rage_bar.position = Vector2(40, 58)
    rage_bar.size = Vector2(220, 7)
    add_child(rage_bar)
    rage_label = UI.label("", 11, Color("#ffcf72"), 3)
    rage_label.position = Vector2(270, 54)
    rage_label.modulate.a = 0.0
    add_child(rage_label)


# KANAN-ATAS: potion & koin (angka besar) + objektif
func _build_top_right() -> void:
    var kc := UI.glyph("potion")
    kc.position = Vector2(918, 33)
    add_child(kc)
    potion_icon = Counter.new()
    potion_icon.kind = "potion"
    potion_icon.value = 2
    potion_icon.position = Vector2(960, 20)
    potion_icon.size = Vector2(134, 48)
    add_child(potion_icon)
    coin_icon = Counter.new()
    coin_icon.kind = "coin"
    coin_icon.position = Vector2(1104, 20)
    coin_icon.size = Vector2(138, 48)
    add_child(coin_icon)
    # objektif: teks panjang dibungkus otomatis (maks. 2-3 baris) agar tidak terpotong di tepi layar
    obj_box = VBoxContainer.new()
    obj_box.position = Vector2(880, 80)
    obj_box.size = Vector2(362, 80)
    obj_box.add_theme_constant_override("separation", 3)
    obj_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(obj_box)
    objective_caption = UI.label("OBJECTIVE", 10, Color(SPIRIT.r, SPIRIT.g, SPIRIT.b, 0.9), 2)
    objective_caption.custom_minimum_size = Vector2(362, 0)
    objective_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    objective_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    obj_box.add_child(objective_caption)
    obj_label = UI.label("MUSUH TERSISA   0 / 0", 14, Color(1, 1, 1, 0.9), 2)
    obj_label.custom_minimum_size = Vector2(362, 0)
    obj_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    obj_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    obj_box.add_child(obj_label)
    var holder := Control.new()
    holder.custom_minimum_size = Vector2(362, 5)
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    obj_box.add_child(holder)
    var bg := ColorRect.new()
    bg.position = Vector2(182, 1)
    bg.size = Vector2(180, 3)
    bg.color = Color(1, 1, 1, 0.14)
    holder.add_child(bg)
    obj_fill = ColorRect.new()
    obj_fill.position = Vector2(182, 1)
    obj_fill.size = Vector2(0, 3)
    obj_fill.color = SPIRIT
    holder.add_child(obj_fill)
    fps_label = UI.label("FPS 60", 10, Color(1, 1, 1, 0.3), 2)
    fps_label.position = Vector2(40, 698)
    fps_label.size = Vector2(240, 16)
    fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    add_child(fps_label)


# KANAN: daftar tombol berbaris ke bawah (kanan-bawah), ikon otomatis mengikuti keyboard / gamepad.
func _build_hints() -> void:
    var panel := PanelContainer.new()
    var sb := UI.box(Color(0.02, 0.03, 0.04, 0.5), Color(1, 1, 1, 0.0), 0, 10)
    sb.content_margin_left = 14.0
    sb.content_margin_right = 18.0
    sb.content_margin_top = 8.0
    sb.content_margin_bottom = 8.0
    panel.add_theme_stylebox_override("panel", sb)
    panel.anchor_left = 1.0
    panel.anchor_right = 1.0
    panel.anchor_top = 1.0
    panel.anchor_bottom = 1.0
    panel.offset_left = -32.0
    panel.offset_top = -20.0
    panel.offset_right = -32.0
    panel.offset_bottom = -20.0
    panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.modulate.a = 0.9
    add_child(panel)
    hint_panel = panel
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 5)
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(col)
    var rows := [
        [["move"], "GERAK"], [["jump"], "LOMPAT"], [["attack"], "SERANG"], [["heavy_attack"], "SERANGAN BERAT"],
        [["dash"], "DASH"], [["parry"], "PARRY"], [["rage"], "RAGE"], [["skill_tree"], "POHON SKILL"],
    ]
    for it in rows:
        col.add_child(UI.prompt_bar([it], [], 11))


func _build_flash() -> void:
    flash_rect = TextureRect.new()
    flash_rect.texture = UI.radial_texture(Color(0.9, 0.05, 0.05, 0.0), Color(0.9, 0.05, 0.05, 0.75), 0.45, 1.0)
    flash_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    flash_rect.stretch_mode = TextureRect.STRETCH_SCALE
    flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    flash_rect.modulate.a = 0.0
    add_child(flash_rect)


# ------------------------------------------------------------------ API

func set_health(v: int) -> void:
    var nv := float(v)
    if initialized and nv < hp:
        flash_damage()
    hp = nv
    if not initialized:
        trail = nv
        initialized = true
    if nv > trail:
        trail = nv
    hp_label.text = str(v) + " / " + str(int(max_hp))


func flash_damage() -> void:
    var tw := create_tween()
    flash_rect.modulate.a = 1.0
    tw.tween_property(flash_rect, "modulate:a", 0.0, 0.45)


func set_coins(v: int) -> void:
    if coin_icon != null:
        if coin_icon.value != v:
            coin_icon.bump()
        coin_icon.value = v


func set_regen(active: bool) -> void:
    regen_on = active


func set_potions(v: int) -> void:
    if potion_icon != null:
        if potion_icon.value != v:
            potion_icon.bump()
        potion_icon.value = v
        potion_icon.empty = v <= 0


# Objektif bebas (dipakai prolog): teks, progres 0..1, dan tanda selesai.
func set_objective_text(text: String, frac: float, done: bool = false) -> void:
    obj_label.text = text
    obj_label.add_theme_color_override("font_color", UI.GOOD if done else Color(1, 1, 1, 0.9))
    obj_fill.color = UI.GOOD if done else SPIRIT
    obj_fill.size.x = 180.0 * clampf(frac, 0.0, 1.0)


func set_rage(kills: int, active: bool, seconds: float, need: int = 5) -> void:
    _rage_args = [kills, active, seconds, need]
    if rage_bar == null:
        return
    rage_bar.need = need
    rage_bar.kills = kills
    rage_bar.active = active
    rage_bar.is_ready = kills >= need and not active
    if active:
        rage_label.text = "RAGE  %.1fs" % seconds
        rage_label.add_theme_color_override("font_color", Color("#ffb45c"))
        rage_label.modulate.a = 1.0
    elif kills >= need:
        rage_label.text = "RAGE SIAP  [%s]" % Prompts.action_text("rage")
        rage_label.add_theme_color_override("font_color", Color("#ffcf72"))
        rage_label.modulate.a = 1.0
    else:
        rage_label.text = "RAGE  %d / %d" % [kills, need]
        rage_label.add_theme_color_override("font_color", Color(0.37, 0.85, 1.0, 0.8))
        rage_label.modulate.a = 0.8


func set_objective_caption(value: String) -> void:
    if objective_caption:
        objective_caption.text = value

func set_objective(remaining: int, total_enemies: int) -> void:
    total = maxi(total_enemies, 1)
    if remaining > 0:
        obj_label.text = "TARGET TERSISA   " + str(remaining) + " / " + str(total_enemies)
        obj_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
        obj_fill.color = SPIRIT
    else:
        obj_label.text = "MENUJU GERBANG EXIT  ▸"
        obj_label.add_theme_color_override("font_color", UI.GOOD)
        obj_fill.color = UI.GOOD
    var done := float(total_enemies - remaining) / float(total)
    obj_fill.size.x = 180.0 * clampf(done, 0.0, 1.0)


func show_message(message: String) -> void:
    message = Prompts.fmt(message)
    if toast and is_instance_valid(toast):
        toast.queue_free()
    var cc := CenterContainer.new()
    cc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    cc.offset_top = -128.0
    cc.offset_bottom = -78.0
    cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var pc := PanelContainer.new()
    var s := UI.box(Color(0.04, 0.045, 0.055, 0.88), UI.ACCENT, 0, 0)
    s.border_width_left = 3
    s.content_margin_left = 20.0
    s.content_margin_right = 24.0
    s.content_margin_top = 10.0
    s.content_margin_bottom = 10.0
    pc.add_theme_stylebox_override("panel", s)
    pc.add_child(UI.label(message, 17, UI.INK, 2))
    cc.add_child(pc)
    (ui_root if ui_root else self).add_child(cc)
    toast = cc
    cc.modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(cc, "modulate:a", 1.0, 0.25)
    tw.tween_interval(2.8)
    tw.tween_property(cc, "modulate:a", 0.0, 0.5)
    tw.tween_callback(cc.queue_free)


func show_banner(stage: int, title: String, tag_text: String = "") -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (ui_root if ui_root else self).add_child(root)
    var bar_t := ColorRect.new()
    bar_t.color = Color.BLACK
    bar_t.size = Vector2(1280, 70)
    bar_t.position = Vector2(0, -70)
    root.add_child(bar_t)
    var bar_b := ColorRect.new()
    bar_b.color = Color.BLACK
    bar_b.size = Vector2(1280, 70)
    bar_b.position = Vector2(0, 720)
    root.add_child(bar_b)
    var tag := UI.label(tag_text if tag_text != "" else "S T A G E   0" + str(stage), 15, UI.ACCENT, 8)
    tag.size = Vector2(1280, 24)
    tag.position = Vector2(0, 286)
    tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var name_l := UI.label(title, 58, UI.INK, 14)
    name_l.size = Vector2(1280, 80)
    name_l.position = Vector2(0, 308)
    name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var line := ColorRect.new()
    line.color = UI.ACCENT
    line.size = Vector2(0, 2)
    line.position = Vector2(640, 392)
    for n in [tag, name_l, line]:
        n.modulate.a = 0.0
        root.add_child(n)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bar_t, "position:y", 0.0, 0.7)
    tw.tween_property(bar_b, "position:y", 650.0, 0.7)
    tw.tween_property(tag, "modulate:a", 1.0, 0.8).set_delay(0.3)
    tw.tween_property(name_l, "modulate:a", 1.0, 0.9).set_delay(0.45)
    tw.tween_property(line, "modulate:a", 1.0, 0.4).set_delay(0.6)
    tw.tween_property(line, "size:x", 460.0, 0.9).set_delay(0.6)
    tw.tween_property(line, "position:x", 410.0, 0.9).set_delay(0.6)
    var out := create_tween()
    out.tween_interval(3.0)
    out.tween_property(root, "modulate:a", 0.0, 0.8)
    out.tween_callback(root.queue_free)


func _process(delta: float) -> void:
    t += delta
    hint_t += delta
    trail = move_toward(trail, hp, 38.0 * delta) if trail > hp else hp
    var k := clampf(hp / max_hp, 0.0, 1.0)
    fill.size.x = BAR_W * k
    fill_glow.size.x = BAR_W * k
    trail_bar.size.x = BAR_W * clampf(trail / max_hp, 0.0, 1.0)
    fill_cap.position.x = 40.0 + BAR_W * k - 2.0
    fill_cap.visible = k > 0.01
    if k < 0.3:
        var warm := WHITE.lerp(Color("#ff5a4a"), 0.6 + 0.4 * sin(t * 7.0))
        fill.color = warm
        fill_cap.color = warm
        fill_glow.color = Color(warm.r, warm.g, warm.b, 0.18)
    else:
        fill.color = WHITE
        fill_cap.color = Color(1, 1, 1, 1)
        fill_glow.color = Color(1, 1, 1, 0.08)
    if regen_label:
        var target := (0.6 + 0.4 * sin(t * 5.0)) if regen_on else 0.0
        regen_label.modulate.a = move_toward(regen_label.modulate.a, target, 4.0 * delta)
    if hint_panel:
        var want := 0.9 if hint_t < 8.0 else 0.3
        hint_panel.modulate.a = move_toward(hint_panel.modulate.a, want, 0.6 * delta)
    fps_label.text = "FPS " + str(Engine.get_frames_per_second())
