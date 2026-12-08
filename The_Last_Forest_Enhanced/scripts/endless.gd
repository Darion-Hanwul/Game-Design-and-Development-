extends Node2D
# CHALLENGE: ENDLESS BATTLE — mini game di luar cerita utama.
# Bertahan dari gelombang musuh tanpa akhir. Makin tinggi gelombang, musuh makin banyak, kuat, dan beragam.
# Skor naik dari kill & combo. Progres cerita (koin, skill, potion, save) TIDAK berubah: semuanya disimpan lalu dipulihkan.

const UI = preload("res://scripts/ue_ui.gd")
const Earth = preload("res://scripts/earth.gd")
const Fireflies = preload("res://scripts/fireflies.gd")
const PauseCtl = preload("res://scripts/endless_pause.gd")

const ARENA_W := 2200.0
const GROUND_Y := 470.0
const RECORD_PATH := "user://endless.cfg"
const BASE_SCORE := {"goblin": 10, "wolf": 12, "mask_imp": 15, "archer": 18, "mage": 22, "root_golem": 30}

var player: CharacterBody2D
var camera: Camera2D
var hud
var pause_ctl
var snap: Dictionary = {}
var bg_layers: Array = []
var wave := 0
var score := 0
var kills := 0
var combo := 0
var combo_t := 0.0
var best_score := 0
var best_wave := 0
var state := "break"      # "break" | "fight" | "over"
var break_t := 3.0
var to_spawn := 0
var spawn_t := 0.0
var elite_pending := false
var tracked: Array = []
var score_label: Label
var best_label: Label
var combo_label: Label
var wave_label: Label
var over_ui: CanvasLayer = null
var new_record := false


func _ready() -> void:
    _load_record()
    _snapshot()
    tree_exiting.connect(_restore)
    UI.add_env(self)
    _build_background()
    _build_world()
    _spawn_player()
    _build_hud()
    pause_ctl = PauseCtl.new()
    add_child(pause_ctl)
    pause_ctl.retry.connect(func() -> void: get_tree().reload_current_scene())
    pause_ctl.menu.connect(_to_menu)
    var fade := ColorRect.new()
    var fl := CanvasLayer.new()
    fl.layer = 30
    add_child(fl)
    fade.color = Color.BLACK
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fl.add_child(fade)
    create_tween().tween_property(fade, "color:a", 0.0, 0.7)
    Music.play("stage_5")
    hud.show_banner(0, "ENDLESS BATTLE", "M I N I   G A M E")
    show_message("Bertahan dari gelombang tanpa akhir! Cerita utama tidak terpengaruh. Jeda: [{pause}]")


func show_message(message: String) -> void:
    if hud:
        hud.show_message(message)


# ------------------------------------------------------------------ simpan / pulihkan data cerita

func _snapshot() -> void:
    snap = {
        "coins": GameState.coins, "potions": GameState.potions, "hp": GameState.player_hp,
        "dash": GameState.dash_unlocked, "stage": GameState.current_stage, "ckpt": GameState.checkpoint_stage,
        "bonus": GameState.bonus_stage, "nodes": GameState.owned_nodes.duplicate(),
    }
    GameState.sandbox = true
    GameState.coins = 0
    GameState.potions = 3
    GameState.dash_unlocked = true
    GameState.current_stage = 5
    GameState.bonus_stage = 5
    GameState.recalc_perks()
    GameState.player_hp = GameState.max_hp_total()


func _restore() -> void:
    if snap.is_empty():
        return
    GameState.coins = int(snap["coins"])
    GameState.potions = int(snap["potions"])
    GameState.player_hp = int(snap["hp"])
    GameState.dash_unlocked = bool(snap["dash"])
    GameState.current_stage = int(snap["stage"])
    GameState.checkpoint_stage = int(snap["ckpt"])
    GameState.bonus_stage = int(snap["bonus"])
    GameState.owned_nodes = snap["nodes"]
    GameState.recalc_perks()
    GameState.sandbox = false
    snap = {}


func _load_record() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(RECORD_PATH) == OK:
        best_score = int(cfg.get_value("endless", "best_score", 0))
        best_wave = int(cfg.get_value("endless", "best_wave", 0))


func _save_record() -> void:
    var cfg := ConfigFile.new()
    cfg.load(RECORD_PATH)
    if score > best_score:
        best_score = score
        new_record = true
    if wave > best_wave:
        best_wave = wave
    cfg.set_value("endless", "best_score", best_score)
    cfg.set_value("endless", "best_wave", best_wave)
    cfg.save(RECORD_PATH)


# ------------------------------------------------------------------ dunia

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
    sp.modulate = Color(0.6, 0.66, 0.9)
    layer.add_child(sp)
    bg_layers.append([sp, float(tex.get_width()) * sc - 1280.0])


func _earth(pos: Vector2, size: Vector2, seed_value: int, floating: bool) -> void:
    var e = Earth.new()
    e.position = pos
    e.size = size
    e.seed_value = seed_value
    e.floating = floating
    e.theme_name = "forest"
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
    ff.area = Rect2(0, 120, ARENA_W, 360)
    ff.count = 90
    add_child(ff)
    _earth(Vector2(0.0, GROUND_Y), Vector2(ARENA_W, 720.0 - GROUND_Y + 60.0), 77, false)
    for f in [[380.0, 385.0, 170.0], [1015.0, 335.0, 170.0], [1650.0, 385.0, 170.0]]:
        _earth(Vector2(float(f[0]), float(f[1])), Vector2(float(f[2]), 30.0), 41, true)
    _wall(-30.0)
    _wall(ARENA_W + 30.0)


func _pickup(kind: String, x: float, y: float) -> void:
    var p = Area2D.new()
    p.set_script(load("res://scripts/pickup.gd"))
    p.kind = kind
    p.position = Vector2(x, y)
    add_child(p)


func _spawn_player() -> void:
    player = CharacterBody2D.new()
    player.set_script(load("res://scripts/player.gd"))
    player.position = Vector2(ARENA_W * 0.5, GROUND_Y - 32.0)
    var cs := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(26, 56)
    cs.shape = shape
    player.add_child(cs)
    add_child(player)
    player.health_changed.connect(_on_health)
    player.coins_changed.connect(func(_v: int) -> void: hud.set_coins(GameState.coins))
    player.potion_changed.connect(func(_v: int) -> void: hud.set_potions(GameState.potions))
    player.died.connect(_on_died)


func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.set_script(load("res://scripts/ue_hud.gd"))
    add_child(hud)
    hud.setup(0, "ENDLESS BATTLE", "MINI GAME  •  CHALLENGE")
    hud.set_objective_caption("BERTAHAN HIDUP SEBANYAK MUNGKIN")
    player.regen_changed.connect(hud.set_regen)
    camera = Camera2D.new()
    player.add_child(camera)
    camera.position = Vector2(0, -70)
    camera.limit_left = 0
    camera.limit_right = int(ARENA_W)
    camera.limit_top = 0
    camera.limit_bottom = 720
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 5
    _on_health(player.hp)
    hud.set_coins(GameState.coins)
    hud.set_potions(GameState.potions)
    var sl := CanvasLayer.new()
    sl.layer = 6
    add_child(sl)
    score_label = UI.label("SKOR  0", 26, UI.GOLD, 3)
    score_label.position = Vector2(900, 44)
    score_label.size = Vector2(340, 34)
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    sl.add_child(score_label)
    best_label = UI.label("", 11, Color(1, 1, 1, 0.55), 3)
    best_label.position = Vector2(900, 80)
    best_label.size = Vector2(340, 16)
    best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    sl.add_child(best_label)
    combo_label = UI.label("", 18, Color("#ffb45c"), 3)
    combo_label.position = Vector2(900, 98)
    combo_label.size = Vector2(340, 24)
    combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    sl.add_child(combo_label)
    wave_label = UI.label("", 56, UI.INK, 12)
    wave_label.position = Vector2(0, 170)
    wave_label.size = Vector2(1280, 80)
    wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    wave_label.modulate.a = 0.0
    sl.add_child(wave_label)
    _upd_labels()
    Settings.changed.connect(_apply_ui_opacity)
    _apply_ui_opacity()


func _apply_ui_opacity() -> void:
    for l in [score_label, best_label, combo_label]:
        (l as Label).modulate.a = Settings.ui_opacity()


func _on_health(value: int) -> void:
    if hud:
        hud.max_hp = float(GameState.max_hp_total())
        hud.set_health(value)


func _upd_labels() -> void:
    score_label.text = "SKOR  %d" % score
    best_label.text = "REKOR  %d  •  GELOMBANG %d" % [best_score, best_wave]
    combo_label.text = "COMBO  x%d" % combo if combo >= 2 else ""


# ------------------------------------------------------------------ alur gelombang

func _alive() -> int:
    return tracked.size()


func _cap() -> int:
    return mini(5 + wave / 2, 11)


func _variant() -> String:
    return ["forest", "crystal", "corrupt"][((wave - 1) / 4) % 3]


func _pick_kind() -> String:
    var pool := ["goblin", "wolf"]
    if wave >= 3:
        pool.append("mask_imp")
    if wave >= 4:
        pool.append("archer")
    if wave >= 5:
        pool.append("mage")
    if wave >= 6:
        pool.append("root_golem")
    return String(pool[randi() % pool.size()])


func _spawn_one(kind: String, elite: bool) -> void:
    var e = CharacterBody2D.new()
    e.set_script(load("res://scripts/enemy.gd"))
    e.enemy_kind = kind
    e.variant = _variant()
    e.elite = elite
    var left := randf() < 0.5
    var ex := randf_range(90.0, 230.0) if left else ARENA_W - randf_range(90.0, 230.0)
    e.position = Vector2(ex, GROUND_Y - 45.0)
    add_child(e)
    # tingkat kesulitan naik tiap gelombang
    e.max_hp = int(round(float(e.max_hp) * (1.0 + 0.1 * float(wave - 1))))
    e.hp = e.max_hp
    e.damage = int(round(float(e.damage) * (1.0 + 0.04 * float(wave - 1))))
    e.detect_range = 2600.0
    tracked.append({"n": e, "k": kind, "elite": elite})
    var puff = load("res://scripts/fx_puff.gd").new()
    puff.position = e.position + Vector2(0.0, 30.0)
    puff.set("color", Color("#6a4a9a"))
    add_child(puff)


func _start_wave() -> void:
    wave += 1
    state = "fight"
    to_spawn = mini(4 + wave * 2, 34)
    elite_pending = wave % 5 == 0
    spawn_t = 0.4
    _announce("GELOMBANG  %d" % wave)
    if elite_pending:
        show_message("PERINGATAN — Gelombang elit! Golem raksasa muncul.")


func _end_wave() -> void:
    state = "break"
    break_t = 5.0
    var bonus := 50 * wave
    score += bonus
    var heal := int(float(GameState.max_hp_total()) * 0.3)
    player.hp = mini(player.hp + heal, GameState.max_hp_total())
    player.health_changed.emit(player.hp)
    # perbekalan antar gelombang
    for i in range(5):
        _pickup("coin", ARENA_W * 0.5 - 100.0 + float(i) * 50.0, GROUND_Y - 36.0)
    if wave % 2 == 0:
        _pickup("potion", ARENA_W * 0.5, GROUND_Y - 40.0)
    show_message("GELOMBANG %d SELESAI!  +%d poin  •  HP pulih sebagian" % [wave, bonus])
    _save_record()
    _upd_labels()


func _announce(text: String) -> void:
    wave_label.text = text
    wave_label.modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(wave_label, "modulate:a", 1.0, 0.35)
    tw.tween_interval(1.1)
    tw.tween_property(wave_label, "modulate:a", 0.0, 0.6)


func _track_kills() -> void:
    for i in range(tracked.size() - 1, -1, -1):
        var d: Dictionary = tracked[i]
        var n = d["n"]
        if is_instance_valid(n) and not bool(n.get("dead")):
            continue
        tracked.remove_at(i)
        kills += 1
        combo += 1
        combo_t = 4.0
        var base: int = int(BASE_SCORE.get(String(d["k"]), 10))
        if bool(d["elite"]):
            base = 120
        score += int(round(float(base) * (1.0 + 0.25 * float(mini(combo - 1, 8)))))
        _upd_labels()


func _process(delta: float) -> void:
    if is_instance_valid(player):
        var cx := clampf(player.global_position.x, 640.0, ARENA_W - 640.0)
        var prog := (cx - 640.0) / (ARENA_W - 1280.0)
        for l in bg_layers:
            (l[0] as Sprite2D).position.x = -prog * float(l[1])
        if hud:
            hud.set_rage(player.rage_kills, player.rage_active, player.rage_time, player.rage_need())
    if state == "over" or get_tree().paused:
        return
    if combo > 0:
        combo_t -= delta
        if combo_t <= 0.0:
            combo = 0
            _upd_labels()
    _track_kills()
    if state == "break":
        break_t -= delta
        hud.set_objective_text("GELOMBANG BERIKUTNYA  %d" % maxi(int(ceil(break_t)), 0), 1.0 - break_t / 5.0, true)
        if break_t <= 0.0:
            _start_wave()
    elif state == "fight":
        var left_total := to_spawn + tracked.size()
        hud.set_objective_text("GELOMBANG %d   •   MUSUH %d" % [wave, left_total], 0.0, false)
        spawn_t -= delta
        if spawn_t <= 0.0 and (to_spawn > 0 or elite_pending) and _alive() < _cap():
            if elite_pending:
                elite_pending = false
                _spawn_one("root_golem", true)
            else:
                _spawn_one(_pick_kind(), false)
                to_spawn -= 1
            spawn_t = maxf(0.35, 1.1 - float(wave) * 0.04)
        if to_spawn <= 0 and not elite_pending and tracked.is_empty():
            _end_wave()


# ------------------------------------------------------------------ kalah / keluar

func _on_died() -> void:
    if state == "over":
        return
    state = "over"
    pause_ctl.enabled = false
    _save_record()
    _upd_labels()
    await get_tree().create_timer(1.8).timeout
    _show_over()


func _show_over() -> void:
    over_ui = CanvasLayer.new()
    over_ui.layer = 25
    add_child(over_ui)
    var dim := ColorRect.new()
    dim.color = Color(0.02, 0.0, 0.05, 0.0)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    over_ui.add_child(dim)
    create_tween().tween_property(dim, "color:a", 0.78, 0.6)
    var tag := UI.label("ENDLESS BATTLE", 12, UI.ACCENT, 5)
    tag.position = Vector2(470, 150)
    over_ui.add_child(tag)
    var title := UI.label("KAMU GUGUR", 46, Color("#ff9e8a"), 10)
    title.position = Vector2(466, 168)
    over_ui.add_child(title)
    var lines := [
        "GELOMBANG DICAPAI     %d" % wave,
        "MUSUH DIKALAHKAN      %d" % kills,
        "SKOR AKHIR            %d" % score,
        ("REKOR BARU!" if new_record else "REKOR TERTINGGI      %d" % best_score),
    ]
    for i in range(lines.size()):
        var l := UI.label(String(lines[i]), 18, UI.GOLD if i >= 2 else UI.SOFT, 3)
        l.position = Vector2(470, 250 + 32 * i)
        over_ui.add_child(l)
    var box := VBoxContainer.new()
    box.position = Vector2(466, 400)
    box.add_theme_constant_override("separation", 2)
    over_ui.add_child(box)
    var again := UI.menu_button("MAIN LAGI", 340.0)
    again.pressed.connect(func() -> void: get_tree().reload_current_scene())
    box.add_child(again)
    var quit := UI.menu_button("KEMBALI KE MENU", 340.0)
    quit.pressed.connect(_to_menu)
    box.add_child(quit)
    again.grab_focus()


func _to_menu() -> void:
    get_tree().paused = false
    _restore()
    get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
