extends Control
# Layar PILIH STAGE: muncul setelah game tamat, untuk mengulang stage tertentu
# tanpa memulai dari awal (koin, skill, dan dash tetap dibawa).

const UI = preload("res://scripts/ue_ui.gd")
const SkillData = preload("res://scripts/skill_data.gd")

const STAGES := [
    {"n": 1, "name": "GREENWOOD FOREST", "desc": "Hutan hijau tempat petualangan dimulai.", "col": Color("#6bf0b0")},
    {"n": 2, "name": "DARKWOOD", "desc": "Hutan gelap: serigala, goblin, dan golem akar.", "col": Color("#7fa8ff")},
    {"n": 3, "name": "CRYSTAL CAVERN", "desc": "Gua kristal penuh stalaktit dan uap panas.", "col": Color("#6fd8ff")},
    {"n": 4, "name": "CORRUPTED SWAMP", "desc": "Rawa tercemar dengan jebakan dan air racun.", "col": Color("#c58bff")},
    {"n": 5, "name": "THE LAST SANCTUARY", "desc": "Arena terakhir. Boss: The Pale Warden.", "col": Color("#ffd35a")},
    {"n": 6, "name": "THE ABYSS", "desc": "Hidden boss: The Hollow King. Setelah menang kamu kembali ke Stage 5.", "col": Color("#ff7a88")}
]

var fade: ColorRect
var starting := false
var first_btn: Button


func _ready() -> void:
    Music.play("menu", 1.5)
    GameState.load_game()
    UI.add_env(self)
    preload("res://scripts/cinematic.gd").apply(self, "menu", false)
    var bg := Sprite2D.new()
    var tex: Texture2D = load("res://assets/forest_background_clean.png")
    bg.texture = tex
    bg.centered = false
    var sc := 900.0 / float(tex.get_height())
    bg.scale = Vector2(sc, sc)
    bg.position = Vector2(-300.0, -60.0)
    bg.modulate = Color(0.35, 0.45, 0.55)
    add_child(bg)

    var tag := UI.label("PILIH STAGE", 15, Color("#fff1a6"), 5)
    tag.position = Vector2(80, 36)
    add_child(tag)
    var title := UI.label("ULANGI PERJALANAN", 42, UI.INK, 4)
    title.position = Vector2(78, 60)
    add_child(title)
    # ringkasan progres: tiga label terpisah dengan jarak lega
    var owned := GameState.owned_nodes.size()
    var stats := HBoxContainer.new()
    stats.position = Vector2(80, 132)
    stats.add_theme_constant_override("separation", 48)
    add_child(stats)
    stats.add_child(UI.label("KOIN   %d" % GameState.coins, 14, UI.GOLD, 2))
    stats.add_child(UI.label("NODE SKILL   %d / %d" % [owned, SkillData.get_nodes().size()], 14, UI.GOLD, 2))
    stats.add_child(UI.label("DASH   %s" % ("AKTIF" if GameState.dash_unlocked else "-"), 14, UI.GOLD, 2))
    var rule := ColorRect.new()
    rule.color = Color(1, 1, 1, 0.12)
    rule.position = Vector2(80, 166)
    rule.size = Vector2(1120, 1)
    add_child(rule)

    for i in range(STAGES.size()):
        var col := i % 3
        var row := i / 3
        _card(STAGES[i], Vector2(80.0 + float(col) * 380.0, 190.0 + float(row) * 224.0))

    var back := UI.menu_button("KEMBALI KE MENU", 360.0)
    back.position = Vector2(76, 644)
    back.pressed.connect(func(): _go("res://scenes/main_menu.tscn"))
    add_child(back)

    var bar := UI.prompt_bar([[["nav"], "NAVIGASI"], [["ui_accept"], "MAIN"], [["ui_cancel"], "KEMBALI"]], [], 11)
    bar.anchor_left = 1.0
    bar.anchor_right = 1.0
    bar.offset_left = -80.0
    bar.offset_right = -80.0
    bar.offset_top = 644.0
    bar.offset_bottom = 670.0
    bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    add_child(bar)

    fade = ColorRect.new()
    fade.color = Color(0, 0, 0, 1)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fade)
    create_tween().tween_property(fade, "color:a", 0.0, 0.6)
    if first_btn:
        first_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        _go("res://scenes/main_menu.tscn")
        get_viewport().set_input_as_handled()


func _card(d: Dictionary, pos: Vector2) -> void:
    var n: int = d["n"]
    var locked := n == 6 and not GameState.hidden_unlocked
    var col: Color = d["col"]
    var panel := PanelContainer.new()
    panel.position = pos
    panel.custom_minimum_size = Vector2(356, 208)
    var sb := UI.box(Color(0.04, 0.05, 0.07, 0.9), col if not locked else UI.DIM, 2, 6)
    sb.content_margin_left = 22.0
    sb.content_margin_right = 22.0
    sb.content_margin_top = 18.0
    sb.content_margin_bottom = 18.0
    panel.add_theme_stylebox_override("panel", sb)
    add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 10)
    panel.add_child(v)
    v.add_child(UI.label("STAGE  0%d" % n, 12, col, 4))
    v.add_child(UI.label(d["name"] if not locked else "???", 21, UI.INK if not locked else UI.DIM, 2))
    var desc := UI.label(d["desc"] if not locked else "Terbuka jika kamu kalah dari The Pale Warden di Stage 5.", 14, UI.SOFT, 0)
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.custom_minimum_size = Vector2(310, 54)
    desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    v.add_child(desc)
    var btn := UI.menu_button("TERKUNCI" if locked else "MAIN", 310.0)
    btn.custom_minimum_size = Vector2(310, 42)
    btn.add_theme_font_size_override("font_size", 17)
    btn.disabled = locked
    if not locked:
        btn.pressed.connect(func(): _play(n))
        if first_btn == null:
            first_btn = btn
    v.add_child(btn)


func _play(stage: int) -> void:
    GameState.player_hp = GameState.max_hp_total()
    GameState.potions = maxi(GameState.potions, 2)
    GameState.dash_unlocked = true
    GameState.bonus_stage = -1
    _go("res://scenes/stage_%d.tscn" % stage)


func _go(path: String) -> void:
    if starting:
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.4)
    await tw.finished
    get_tree().change_scene_to_file(path)
