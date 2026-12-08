extends Node2D
# PROLOG — DESA AKAR TUA
# Stage yang bisa dijelajahi: warga desa bisa diajak bicara dan ditanyai tentang apa yang terjadi di hutan.
# Setelah cukup bertanya, Gerbang Akar terbuka, Tree Sentinel muncul, lalu pertarungan prolog (stage_0) dimulai.

const UI = preload("res://scripts/ue_ui.gd")
const AD = preload("res://scripts/art_data.gd")
const Earth = preload("res://scripts/earth.gd")
const Gate = preload("res://scripts/gate.gd")
const Fireflies = preload("res://scripts/fireflies.gd")
const Props = preload("res://scripts/prolog_props.gd")
const NpcData = preload("res://scripts/prolog_npcs.gd")
const NpcNode = preload("res://scripts/prolog_npc.gd")
const Dialog = preload("res://scripts/prolog_dialog.gd")
const Cinematic = preload("res://scripts/cinematic.gd")

const GROUND_Y := 470.0
const WORLD_W := 3900.0
const GATE_X := 3200.0

var player: CharacterBody2D
var camera: Camera2D
var hud
var dialog: Dialog
var npcs: Array = []
var asked: Dictionary = {}     # id NPC -> daftar indeks pertanyaan yang sudah diajukan
var talked: Dictionary = {}    # id NPC -> true
var bg_layers: Array = []
var gate_art: Node2D
var gate_label: Label
var gate_open_announced := false
var current_npc: Node2D = null
var encounter := false
var boss_moving := false
var enc_t := 0.0
var shake_amp := 0.0
var boss_group: Node2D
var legs: Array = []
var fade: ColorRect
var flash: ColorRect


func _ready() -> void:
    GameState.current_stage = 0
    GameState.checkpoint_stage = 0
    UI.add_env(self)
    Cinematic.apply(self, "prolog", true)
    Music.play("prolog")
    _build_background()
    _build_world()
    _build_props()
    _build_npcs()
    _build_pickups()
    _build_gate()
    _spawn_player()
    _build_hud()
    _build_pause()
    _build_dialog()
    _build_overlay()
    _refresh_progress()
    hud.show_banner(0, "DESA AKAR TUA", "P R O L O G")
    show_message("PROLOG — Tanyai warga tentang apa yang terjadi di hutan. Bicara [{interact}]  •  Ramuan [{potion}]")


func show_message(message: String) -> void:
    if hud:
        hud.show_message(message)


# ------------------------------------------------------------------ dunia

func _disc(parent: Node, c: Vector2, r: float, col: Color) -> Polygon2D:
    var pg := Polygon2D.new()
    var pts := PackedVector2Array()
    for i in range(64):
        var a := TAU * float(i) / 64.0
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    pg.polygon = pts
    pg.color = col
    parent.add_child(pg)
    return pg


func _build_background() -> void:
    var layer := CanvasLayer.new()
    layer.layer = -10
    add_child(layer)
    var tex: Texture2D = load("res://assets/forest_background_clean.png")
    var sp := Sprite2D.new()
    sp.texture = tex
    sp.centered = false
    var h := 1000.0
    var sc := h / float(tex.get_height())
    sp.scale = Vector2(sc, sc)
    sp.position = Vector2(0.0, GROUND_Y - 0.5433 * h)
    sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sp.modulate = Color(0.74, 0.56, 0.7)
    layer.add_child(sp)
    bg_layers.append([sp, float(tex.get_width()) * sc - 1280.0])
    # gerhana merah di langit
    var sky := CanvasLayer.new()
    sky.layer = -9
    add_child(sky)
    _disc(sky, Vector2(1040.0, 150.0), 150.0, Color(0.72, 0.16, 0.12, 0.07))
    _disc(sky, Vector2(1040.0, 150.0), 118.0, Color(0.8, 0.2, 0.14, 0.14))
    var halo := _disc(sky, Vector2(1040.0, 150.0), 98.0, Color(1.0, 0.45, 0.2, 0.45))
    _disc(sky, Vector2(1040.0, 150.0), 86.0, Color("#150f20"))
    var tw := create_tween().set_loops()
    tw.tween_property(halo, "modulate:a", 0.45, 2.4)
    tw.tween_property(halo, "modulate:a", 1.0, 2.4)
    # vinyet
    var vlayer := CanvasLayer.new()
    vlayer.layer = 2
    add_child(vlayer)
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.45, 1.0])
    grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.03, 0.0, 0.04, 0.6)])
    var gtex := GradientTexture2D.new()
    gtex.gradient = grad
    gtex.fill = GradientTexture2D.FILL_RADIAL
    gtex.fill_from = Vector2(0.5, 0.5)
    gtex.fill_to = Vector2(1.0, 0.5)
    gtex.width = 256
    gtex.height = 256
    var vr := TextureRect.new()
    vr.texture = gtex
    vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vr.stretch_mode = TextureRect.STRETCH_SCALE
    vr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vlayer.add_child(vr)


func _earth(pos: Vector2, size: Vector2, seed_value: int, floating: bool) -> void:
    var e = Earth.new()
    e.position = pos
    e.size = size
    e.seed_value = seed_value
    e.floating = floating
    e.theme_name = "forest"
    e.modulate = Color(0.92, 0.86, 0.95)
    add_child(e)


func _wall(x: float) -> void:
    var body := StaticBody2D.new()
    body.position = Vector2(x, 360.0)
    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(60.0, 1600.0)
    shape.shape = rect
    body.add_child(shape)
    add_child(body)


func _build_world() -> void:
    var ff = Fireflies.new()
    ff.area = Rect2(0, 120, WORLD_W, 360)
    ff.count = 110
    ff.tint = Color(1.0, 0.78, 0.5)
    add_child(ff)
    _earth(Vector2(0.0, GROUND_Y), Vector2(WORLD_W, 720.0 - GROUND_Y + 60.0), 11, false)
    # panggung kecil untuk melompat & mengumpulkan koin
    for f in [[880.0, 385.0, 150.0], [1830.0, 372.0, 160.0], [2720.0, 380.0, 150.0]]:
        _earth(Vector2(float(f[0]), float(f[1])), Vector2(float(f[2]), 30.0), 31, true)
    _wall(-30.0)
    _wall(WORLD_W + 30.0)


func _prop(kind: String, x: float, z: int = -1, flip: float = 1.0) -> void:
    var p = Props.new()
    p.kind = kind
    p.flip = flip
    p.position = Vector2(x, GROUND_Y)
    p.z_index = z
    add_child(p)


func _build_props() -> void:
    _prop("dead_tree", 3560.0, -4)
    for hx in [460.0, 980.0, 1440.0, 2260.0, 2720.0]:
        _prop("hut", hx, -3, 1.0 if int(hx) % 40 == 0 else -1.0)
    _prop("sign", 300.0)
    _prop("stump", 790.0)
    _prop("forge", 1215.0)
    _prop("herb_table", 1650.0)
    _prop("rack", 2110.0)
    _prop("campfire", 2430.0)
    _prop("lantern", 2910.0)
    Cinematic.blob(self, Vector2(2430.0, GROUND_Y - 30.0), Color(1.0, 0.6, 0.25), 210.0, 0.55, 0.25)
    Cinematic.blob(self, Vector2(1200.0, GROUND_Y - 40.0), Color(1.0, 0.5, 0.2), 170.0, 0.45, 0.25)
    Cinematic.blob(self, Vector2(790.0, GROUND_Y - 62.0), Color(0.5, 0.95, 1.0), 150.0, 0.42, 0.0, 0.15)
    Cinematic.blob(self, Vector2(2936.0, GROUND_Y - 100.0), Color(1.0, 0.75, 0.35), 130.0, 0.4, 0.1)
    _prop("sign", 3020.0, -1, -1.0)


func _build_npcs() -> void:
    for d in NpcData.NPCS:
        var info: Dictionary = d
        var n := NpcNode.new()
        n.setup(info)
        n.position = Vector2(float(info["x"]), GROUND_Y)
        n.z_index = 1
        add_child(n)
        npcs.append(n)


func _pickup(kind: String, x: float, y: float) -> void:
    var p = Area2D.new()
    p.set_script(load("res://scripts/pickup.gd"))
    p.kind = kind
    p.position = Vector2(x, y)
    add_child(p)


func _build_pickups() -> void:
    var coins := [
        [340, 436], [385, 436], [430, 436], [570, 436], [615, 436], [1000, 436],
        [905, 349], [945, 343], [985, 343], [1020, 349],
        [1360, 436], [1405, 436], [1850, 336], [1895, 330], [1940, 336], [1975, 342],
        [2300, 436], [2345, 436], [2750, 344], [2790, 338], [2830, 344], [3060, 436],
    ]
    for c in coins:
        _pickup("coin", float(c[0]), float(c[1]))
    _pickup("potion", 955.0, 340.0)
    _pickup("potion", 3120.0, 432.0)


func _build_gate() -> void:
    gate_art = Gate.new()
    gate_art.position = Vector2(GATE_X, GROUND_Y)
    gate_art.dark = true
    gate_art.locked = true
    add_child(gate_art)
    Cinematic.blob(self, Vector2(GATE_X, GROUND_Y - 80.0), Color(0.45, 0.95, 1.0), 240.0, 0.4, 0.0, 0.18)
    var area := Area2D.new()
    area.position = Vector2(GATE_X, GROUND_Y - 70.0)
    var cs := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(60.0, 140.0)
    cs.shape = rect
    area.add_child(cs)
    area.body_entered.connect(_on_gate_entered)
    add_child(area)
    gate_label = Label.new()
    gate_label.position = Vector2(GATE_X - 120.0, GROUND_Y - 236.0)
    gate_label.add_theme_font_size_override("font_size", 18)
    gate_label.add_theme_font_override("font", UI.spaced(3))
    gate_label.add_theme_color_override("font_outline_color", Color("#0b2a2b"))
    gate_label.add_theme_constant_override("outline_size", 6)
    add_child(gate_label)


func _spawn_player() -> void:
    player = CharacterBody2D.new()
    player.set_script(load("res://scripts/player.gd"))
    player.position = Vector2(240.0, GROUND_Y - 32.0)
    var cs := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(26, 56)
    cs.shape = shape
    player.add_child(cs)
    add_child(player)
    Cinematic.player_light(player, "prolog")
    player.health_changed.connect(_on_health)
    player.coins_changed.connect(func(_v: int) -> void: hud.set_coins(GameState.coins))
    player.potion_changed.connect(func(_v: int) -> void: hud.set_potions(GameState.potions))


func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.set_script(load("res://scripts/ue_hud.gd"))
    add_child(hud)
    hud.setup(0, "DESA AKAR TUA", "PROLOG  •  BAB 0")
    hud.set_objective_caption("TANYAKAN WARGA TENTANG APA YANG TERJADI DI HUTAN")
    player.regen_changed.connect(hud.set_regen)
    camera = Camera2D.new()
    player.add_child(camera)
    camera.position = Vector2(0, -70)
    camera.limit_left = 0
    camera.limit_right = int(WORLD_W)
    camera.limit_top = 0
    camera.limit_bottom = 720
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 5
    _on_health(player.hp)
    hud.set_coins(GameState.coins)
    hud.set_potions(GameState.potions)


func _on_health(value: int) -> void:
    if hud:
        hud.max_hp = float(GameState.max_hp_total())
        hud.set_health(value)


func _build_pause() -> void:
    var pause := CanvasLayer.new()
    pause.set_script(load("res://scripts/pause.gd"))
    pause.layer = 20
    pause.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause)


func _build_dialog() -> void:
    dialog = Dialog.new()
    add_child(dialog)
    dialog.closed.connect(_on_dialog_closed)
    dialog.topic_asked.connect(_on_topic_asked)


func _build_overlay() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 30
    add_child(layer)
    flash = ColorRect.new()
    flash.color = Color(0.85, 0.08, 0.04, 0.0)
    flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(flash)
    fade = ColorRect.new()
    fade.color = Color(0, 0, 0, 1.0)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(fade)
    create_tween().tween_property(fade, "color:a", 0.0, 0.8)


# ------------------------------------------------------------------ interaksi NPC

func _nearest_npc() -> Node2D:
    var best: Node2D = null
    var best_d := 99999.0
    for n in npcs:
        if n.near:
            var d: float = absf(n.global_position.x - player.global_position.x)
            if d < best_d:
                best_d = d
                best = n
    return best


func _unhandled_input(event: InputEvent) -> void:
    if encounter or dialog.active or not is_instance_valid(player) or player.dead:
        return
    if event.is_action_pressed("interact"):
        var n := _nearest_npc()
        if n != null and player.is_on_floor():
            _talk(n)
            get_viewport().set_input_as_handled()


func _talk(n: Node2D) -> void:
    current_npc = n
    n.talking = true
    var dx: float = n.global_position.x - player.global_position.x
    player.facing = 1 if dx > 0.0 else -1
    player.velocity = Vector2.ZERO
    player.set_physics_process(false)
    var id := String(n.info["id"])
    dialog.open(n.info, asked.get(id, []))


func _on_topic_asked(id: String, index: int, gift: Dictionary) -> void:
    var list: Array = asked.get(id, [])
    if not list.has(index):
        list.append(index)
    asked[id] = list
    talked[id] = true
    if current_npc != null:
        current_npc.talked = true
    _refresh_progress()
    if not gift.is_empty() and current_npc != null:
        _spawn_gift(current_npc, gift)


func _spawn_gift(n: Node2D, gift: Dictionary) -> void:
    var x := n.position.x
    var np := int(gift.get("potion", 0))
    var nc := int(gift.get("coins", 0))
    for i in range(np):
        _pickup("potion", x + 70.0 + float(i) * 36.0, GROUND_Y - 38.0)
    for i in range(nc):
        _pickup("coin", x + 115.0 + float(i) * 24.0, GROUND_Y - 34.0 - absf(sin(float(i) * 0.7)) * 10.0)
    var who := String(n.info["name"]).capitalize()
    if np > 0:
        show_message("%s meletakkan ramuan dan koin di dekatmu — ambil dengan berjalan ke arahnya." % who)
    else:
        show_message("%s menunjuk koin-koin berkilau di dekatnya — ambil saja!" % who)


func _on_dialog_closed(id: String) -> void:
    if id == "narasi":
        return
    if current_npc != null:
        current_npc.talking = false
    current_npc = null
    if is_instance_valid(player) and not encounter:
        player.set_physics_process(true)


func _refresh_progress() -> void:
    var n := talked.size()
    var total := NpcData.NPCS.size()
    var need: int = NpcData.NEED
    var done := n >= need
    var txt := "MENUJU GERBANG AKAR  ▸" if done else "WARGA DITANYAI   %d / %d   (MIN. %d)" % [n, total, need]
    hud.set_objective_text(txt, float(n) / float(need), done)
    if gate_art != null:
        gate_art.locked = not done
    if gate_label != null:
        if done:
            gate_label.text = "GERBANG AKAR  [TERBUKA]"
            gate_label.add_theme_color_override("font_color", Color("#8affc1"))
        else:
            gate_label.text = "GERBANG AKAR  [TANYAI %d WARGA: %d/%d]" % [need, n, need]
            gate_label.add_theme_color_override("font_color", Color("#ff8a8a"))
    if done and not gate_open_announced:
        gate_open_announced = true
        show_message("Kau sudah cukup tahu. Gerbang Akar di timur kini terbuka — tapi sesuatu menunggumu di sana...")


# ------------------------------------------------------------------ Tree Sentinel

func _on_gate_entered(body: Node2D) -> void:
    if not body.is_in_group("player") or encounter:
        return
    if talked.size() < NpcData.NEED:
        show_message("Gerbang Akar terkunci. Tanyai setidaknya %d warga dulu (%d / %d)." % [NpcData.NEED, talked.size(), NpcData.NEED])
        return
    _start_encounter()


func _spr(part: String, pos: Vector2, pivot: Vector2, rot: float, s: float) -> Sprite2D:
    var sp := Sprite2D.new()
    sp.texture = load("res://assets/bosses/%s.png" % part)
    sp.centered = false
    sp.offset = -pivot * 2.0
    sp.position = pos * 0.8
    sp.rotation = rot
    sp.scale = Vector2(s, s)
    boss_group.add_child(sp)
    return sp


func _build_sentinel() -> void:
    var T: Dictionary = AD.BOSS2["ts"]
    var S := 0.4
    boss_group = Node2D.new()
    boss_group.position = Vector2(GATE_X + 780.0, GROUND_Y)
    boss_group.scale = Vector2(-1, 1)
    boss_group.z_index = 3
    add_child(boss_group)
    var origin := Vector2(-210.0, -306.0)
    var saddle: Vector2 = origin + Vector2(T["saddle"])
    var anchor := Vector2(T["leg_anchor"])
    var lb := _spr("ts_leg_b", origin + Vector2(T["leg_b"]), anchor, 0.1, S)
    _spr("ts_horse", origin, Vector2.ZERO, 0.0, S)
    var lf := _spr("ts_leg_f", origin + Vector2(T["leg_f"]), anchor, -0.1, S)
    legs = [[lb, 0.1, 0.0], [lf, -0.1, PI]]
    _spr("ts_knight", saddle, Vector2(T["knight_pivot"]), 0.0, S)
    _spr("ts_shield", saddle + Vector2(40, -112), Vector2(T["shield_pivot"]), -0.05, S)
    var sh: Vector2 = saddle + Vector2(T["sh_f"]) - Vector2(T["knight_pivot"])
    var hand: Vector2 = sh + Vector2(T["hand"]) - Vector2(T["arm_pivot"])
    _spr("ts_arm", sh, Vector2(T["arm_pivot"]), 0.3, S)
    _spr("ts_halberd", hand + Vector2(18, -4), Vector2(T["halberd_pivot"]), 0.3, S)


func _start_encounter() -> void:
    encounter = true
    if current_npc != null:
        current_npc.talking = false
    player.velocity = Vector2.ZERO
    player.set_physics_process(false)
    _build_sentinel()
    boss_moving = true
    shake_amp = 3.0
    show_message("Tanah bergetar... derap kuda emas mendekat dari timur!")
    var tw := create_tween()
    tw.tween_property(boss_group, "position:x", GATE_X + 330.0, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    await tw.finished
    boss_moving = false
    shake_amp = 16.0
    flash.color.a = 0.7
    create_tween().tween_property(flash, "color:a", 0.0, 0.9)
    await get_tree().create_timer(0.7).timeout
    dialog.play("NARASI", "", "", [
        "Dari kabut gerhana, seorang kesatria berhalberd dan berperisai besar muncul — TREE SENTINEL, penjaga Erdtree yang kehilangan akal.",
        "SUARA OREN (dari kejauhan): \"Raka! Baca gerakannya. Tebasan halberd-nya lambat tetapi mematikan — tangkis [{parry}] saat ia mengangkat senjata, atau dash [{dash}] menembusnya!\"",
    ])
    await dialog.closed
    var out := create_tween()
    out.tween_property(fade, "color:a", 1.0, 0.8)
    await out.finished
    GameState.current_stage = 0
    GameState.checkpoint_stage = 0
    GameState.player_hp = GameState.max_hp_total()
    get_tree().change_scene_to_file("res://scenes/stage_0.tscn")


func _process(delta: float) -> void:
    if is_instance_valid(player):
        var cx := clampf(player.global_position.x, 640.0, WORLD_W - 640.0)
        var prog := (cx - 640.0) / (WORLD_W - 1280.0)
        for l in bg_layers:
            (l[0] as Sprite2D).position.x = -prog * float(l[1])
        if hud:
            hud.set_rage(player.rage_kills, player.rage_active, player.rage_time, player.rage_need())
    if boss_moving and is_instance_valid(boss_group):
        enc_t += delta
        boss_group.position.y = GROUND_Y + sin(enc_t * 11.0) * 5.0
        for l in legs:
            (l[0] as Sprite2D).rotation = float(l[1]) + sin(enc_t * 11.0 + float(l[2])) * 0.3
    elif is_instance_valid(boss_group):
        boss_group.position.y = GROUND_Y
    if camera != null:
        if shake_amp > 0.01:
            camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amp
            if not boss_moving:
                shake_amp = move_toward(shake_amp, 0.0, delta * 22.0)
        else:
            camera.offset = Vector2.ZERO
