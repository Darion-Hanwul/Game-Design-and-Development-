extends Node2D

@export var stage := 1
@export var stage_title := "GREENWOOD FOREST"
@export var dark := false
@export var next_scene := "res://scenes/stage_2.tscn"

const GROUND_Y := 470.0   # permukaan tanah
const LevelData = preload("res://scripts/level_data.gd")
const Mover = preload("res://scripts/mover.gd")
const Crumble = preload("res://scripts/crumble.gd")
const Hazard = preload("res://scripts/hazard.gd")
const ArenaDeco = preload("res://scripts/arena_deco.gd")
const Rift = preload("res://scripts/rift.gd")
var WORLD_W := 5600.0
var data: Dictionary = {}
var theme_name := "forest"
var bg_layers: Array = []
var boss_dead := false
var secret_open := false
var rift_node: Node2D
const Earth = preload("res://scripts/earth.gd")
const Fireflies = preload("res://scripts/fireflies.gd")
const Gate = preload("res://scripts/gate.gd")
const VoidZone = preload("res://scripts/void_zone.gd")
const UI = preload("res://scripts/ue_ui.gd")
const VOID_DEATH_Y := 640.0
const ArenaGen = preload("res://scripts/arena_gen.gd")
const Cinematic = preload("res://scripts/cinematic.gd")
const SWAMP_ARENA_X0 := 5750.0   # awal arena boss Tree Sentinel di ujung stage 4
const SWAMP_ARENA_X1 := 7500.0

var player: CharacterBody2D
var hud
var hp_fill: ColorRect
var gate_art: Node2D
var gate_label: Label
var stage_complete := false
var gate_unlocked_announced := false
var dying := false
var total_enemies := 0
var boss_spawned := false
var miniboss_spawned := false


func _ready() -> void:
    data = LevelData.get_data(stage)
    WORLD_W = float(data["world_w"])
    theme_name = String(data["theme"])
    dark = bool(data.get("dark", false))
    GameState.current_stage = stage
    GameState.checkpoint_stage = stage
    UI.add_env(self)
    Cinematic.apply(self, "prolog" if stage == 0 else theme_name, true)
    Music.play("boss_sentinel" if stage == 0 else "stage_%d" % stage)
    _build_world()
    _spawn_player()
    total_enemies = _remaining_enemies()
    if _has_boss() and get_tree().get_nodes_in_group("final_boss").size() > 0:
        total_enemies += 1
    _build_hud()
    _build_pause()
    hud.show_banner(stage, stage_title + (("  •  NG+%d" % GameState.ng_plus) if GameState.ng_plus > 0 else ""))
    if stage == 0:
        show_message("PROLOG — Tree Sentinel mengamuk! Serang [{attack}], berat [{heavy_attack}], dash [{dash}], parry [{parry}] saat ia menebas.")
    elif stage == 5 and GameState.from_abyss:
        GameState.from_abyss = false
        show_message("Kamu kembali dari jurang... Hadapi Starscourge Radahn dalam empat phase!")
    elif stage == 5:
        show_message("STARSCOURGE RADAHN: 4 PHASE — HP KEMBALI PENUH tiap fase. Dua phase pertama bersama Maliketh, lalu duel pedang tanpa tunggangan! Parry: {parry} • Dash: {dash} • Heavy: {heavy_attack}.")
    elif stage == 6:
        show_message("Perisai The Hollow King kebal skill biasa — hancurkan dengan jalur PEMECAH di pohon skill [{skill_tree}]!")
    else:
        show_message(String(data.get("objective", "Kalahkan semua musuh dan capai gerbang!")))


func _process(_delta: float) -> void:
    # latar bergeser pelan (parallax) mengikuti pemain
    if is_instance_valid(player):
        var cx := clampf(player.global_position.x, 640.0, WORLD_W - 640.0)
        var prog := (cx - 640.0) / (WORLD_W - 1280.0)
        for l in bg_layers:
            (l[0] as Sprite2D).position.x = -prog * float(l[1])

    # Pemain jatuh ke VOID = mati
    if is_instance_valid(player) and not player.dead and player.global_position.y > VOID_DEATH_Y and not stage_complete:
        player.die("void")

    # Update status gerbang EXIT berdasarkan sisa musuh
    var remaining := _remaining_enemies()
    if _has_boss() and get_tree().get_nodes_in_group("final_boss").size() > 0:
        remaining += 1
    if hud:
        hud.set_objective(remaining, total_enemies)
        if is_instance_valid(player) and hud.has_method("set_rage"):
            hud.set_rage(player.rage_kills, player.rage_active, player.rage_time, player.rage_need())
    if gate_art:
        gate_art.locked = remaining > 0
    if gate_label:
        gate_label.text = ("EXIT [TERKUNCI: " + str(remaining) + "]") if remaining > 0 else "EXIT [TERBUKA]"
        gate_label.add_theme_color_override("font_color", Color("#ff8a8a") if remaining > 0 else Color("#8affc1"))
    if remaining == 0 and not gate_unlocked_announced:
        gate_unlocked_announced = true
        show_message("Semua musuh dikalahkan! Gerbang EXIT telah terbuka!")


func _has_boss() -> bool:
    return stage == 0 or stage == 4 or stage >= 5


func _remaining_enemies() -> int:
    var count := 0
    for e in get_tree().get_nodes_in_group("enemies"):
        if is_instance_valid(e) and not e.get("dead"):
            count += 1
    return count


# ------------------------------------------------------------------ dunia

func _build_background() -> void:
    var layer := CanvasLayer.new()
    layer.layer = -10
    add_child(layer)
    if stage >= 3:
        var nm: String = "abyss" if stage == 5 else ["cave", "swamp", "ruins", "abyss"][stage - 3]
        for part in ["far", "mid"]:
            var sp := Sprite2D.new()
            var tx: Texture2D = load("res://assets/bg_%s_%s.png" % [nm, part])
            sp.texture = tx
            sp.centered = false
            if stage == 5:
                sp.modulate = Color(1.0, 0.48, 0.48, 1.0) if part == "far" else Color(0.72, 0.42, 0.55, 1.0)
            layer.add_child(sp)
            bg_layers.append([sp, float(tx.get_width()) - 1280.0])
        _build_vignette(0.0)
        return
    var bg_sprite := Sprite2D.new()
    var tex: Texture2D = load("res://assets/forest_background_clean.png")
    bg_sprite.texture = tex
    bg_sprite.centered = false
    var h := 1000.0
    var sc := h / float(tex.get_height())
    bg_sprite.scale = Vector2(sc, sc)
    bg_sprite.position = Vector2(0.0, GROUND_Y - 0.5433 * h)
    bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    if dark:
        bg_sprite.modulate = Color(0.5, 0.62, 0.85)
    layer.add_child(bg_sprite)
    bg_layers.append([bg_sprite, float(tex.get_width()) * sc - 1280.0])
    _build_vignette(0.28 if dark else 0.0)


func _build_vignette(shade_a: float) -> void:

    # vinyet gelap di tepi layar
    var vlayer := CanvasLayer.new()
    vlayer.layer = 2
    add_child(vlayer)
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.45, 1.0])
    grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.0, 0.03, 0.04, 0.62)])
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
    if shade_a > 0.0:
        var shade := ColorRect.new()
        shade.color = Color(0.02, 0.04, 0.09, shade_a)
        shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vlayer.add_child(shade)


func _build_world() -> void:
    _build_background()
    if stage >= 5 or stage == 0:
        _build_boss_arena()
        return

    var ff = Fireflies.new()
    ff.area = Rect2(0, 120, WORLD_W, 360)
    ff.count = 130
    match theme_name:
        "cave":
            ff.tint = Color(0.6, 0.95, 1.0)
        "swamp":
            ff.tint = Color(1.0, 0.6, 0.75)
    add_child(ff)

    # ---- tanah utama (segmen dengan ketinggian berbeda-beda)
    var ground: Array = data["ground"]
    for i in range(ground.size()):
        var g: Array = ground[i]
        var top := float(g[2])
        _earth(Vector2(float(g[0]), top), Vector2(float(g[1]), 720.0 - top + 60.0), 11 + i, false)
        if i < ground.size() - 1:
            var nx := float(ground[i + 1][0])
            var gx := float(g[0]) + float(g[1])
            if nx > gx + 1.0:
                var vz = VoidZone.new()
                vz.position = Vector2(gx, minf(top, float(ground[i + 1][2])))
                vz.size = Vector2(nx - gx, 360.0)
                add_child(vz)
    _wall(-30.0)
    _wall(WORLD_W + 30.0)

    var n := 0
    for b in data["blocks"]:
        _earth(Vector2(float(b[0]), float(b[1])), Vector2(float(b[2]), 720.0 - float(b[1])), 21 + n, false)
        n += 1
    for f in data["floats"]:
        _earth(Vector2(float(f[0]), float(f[1])), Vector2(float(f[2]), 30.0), 31 + n, true)
        n += 1
    for m in data["movers"]:
        var mv = Mover.new()
        mv.position = Vector2(float(m[0]), float(m[1]))
        mv.size = Vector2(float(m[2]), 28.0)
        mv.travel = Vector2(float(m[3]), float(m[4]))
        mv.period = float(m[5])
        mv.phase = float(m[6])
        mv.theme_name = theme_name
        add_child(mv)
    for c in data["crumbles"]:
        var cr = Crumble.new()
        cr.position = Vector2(float(c[0]), float(c[1]))
        cr.size = Vector2(float(c[2]), 26.0)
        cr.theme_name = theme_name
        add_child(cr)
    for p in data["pools"]:
        _hazard("pool", float(p[0]), float(p[2]), float(p[2]), 0.0, float(p[1]))
    for sp in data["spikes"]:
        _spikes(float(sp[0]), float(sp[1]))
    for st in data["stalactites"]:
        _hazard("stalactite", float(st[0]), 0.0, float(st[2]), float(st[1]), 0.0)
    for v in data["vents"]:
        _hazard("vent", float(v[0]), float(v[1]), float(v[1]), 0.0, 0.0)

    for e in data["enemies"]:
        _enemy(String(e[0]), float(e[1]), float(e[2]))
    for pk in data["pickups"]:
        _pickup(String(pk[0]), float(pk[1]), float(pk[2]))
    for c2 in data["coins"]:
        _pickup("coin", float(c2[0]), float(c2[1]))

    if stage == 4:
        _build_swamp_boss()

    _build_gate(float(data["gate_x"]), "EXIT [TERKUNCI]")


# Stage 4: arena luas di ujung dibuat prosedural (PCG), lalu Tree Sentinel menunggu di sana.
func _build_swamp_boss() -> void:
    var gen: Dictionary = ArenaGen.generate(SWAMP_ARENA_X0, SWAMP_ARENA_X1, randi())
    var n := 0
    for f in gen["floats"]:
        _earth(Vector2(float(f[0]), float(f[1])), Vector2(float(f[2]), 30.0), 700 + n, true)
        n += 1
    for c in gen["coins"]:
        _pickup("coin", float(c[0]), float(c[1]))
    for pt in gen["potions"]:
        _pickup("potion", float(pt[0]), float(pt[1]))
    var boss := Node2D.new()
    boss.set_script(load("res://scripts/tree_sentinel_boss.gd"))
    boss.arena_min = SWAMP_ARENA_X0 + 50.0
    boss.arena_max = SWAMP_ARENA_X1
    boss.position = Vector2(6700.0, GROUND_Y)
    boss.set("hp_total", 3800)
    boss.set("dormant", true)
    boss.set("wake_x", SWAMP_ARENA_X0 + 150.0)
    add_child(boss)
    boss.defeated.connect(_on_boss_defeated)
    boss_spawned = true


func _hazard(kind: String, x: float, y: float, surf: float, length: float, width: float) -> void:
    var h = Hazard.new()
    h.kind = kind
    h.theme_name = theme_name
    h.position = Vector2(x, y)
    h.surf_y = surf
    h.length = length
    h.width = width
    add_child(h)


func _build_gate(gate_x: float, label: String) -> void:
    gate_art = Gate.new()
    gate_art.position = Vector2(gate_x, GROUND_Y)
    gate_art.dark = dark
    gate_art.locked = true
    add_child(gate_art)
    Cinematic.blob(self, Vector2(gate_x, GROUND_Y - 80.0), Color(0.45, 0.95, 1.0), 240.0, 0.4, 0.0, 0.18)
    var gate := Area2D.new()
    gate.name = "ExitGate"
    gate.position = Vector2(gate_x, GROUND_Y - 70.0)
    var cs := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(60, 140)
    cs.shape = rect
    gate.add_child(cs)
    gate.body_entered.connect(_on_gate_entered)
    add_child(gate)
    gate_label = Label.new()
    gate_label.text = label
    gate_label.position = Vector2(gate_x - 68.0, GROUND_Y - 230.0)
    gate_label.add_theme_font_size_override("font_size", 19)
    gate_label.add_theme_color_override("font_color", Color("#ff8a8a"))
    gate_label.add_theme_color_override("font_outline_color", Color("#0b2a2b"))
    gate_label.add_theme_constant_override("outline_size", 6)
    add_child(gate_label)


func _build_boss_arena() -> void:
    # Arena kosong: hanya lantai, dekorasi, pemain dan boss.
    _earth(Vector2(0.0, GROUND_Y), Vector2(WORLD_W, 720.0 - GROUND_Y + 80.0), 505, false)
    _wall(-30.0)
    _wall(WORLD_W + 30.0)
    if stage != 0:
        var deco = ArenaDeco.new()
        deco.kind = "eclipse" if stage == 5 else "abyss"
        deco.center_x = 2750.0 if stage == 5 else WORLD_W * 0.5
        add_child(deco)
    var boss := Node2D.new()
    if stage == 0:
        boss.set_script(load("res://scripts/tree_sentinel_boss.gd"))
        boss.arena_min = 800.0
        boss.arena_max = 3250.0
        boss.position = Vector2(2200.0, GROUND_Y)
        boss.set("flee_at", 0.5)
        for pk in data["pickups"]:
            _pickup(String(pk[0]), float(pk[1]), float(pk[2]))
    elif stage == 5:
        # Gelombang musuh Elden Ring-inspired harus dikalahkan sebelum duel boss.
        for e in data["enemies"]:
            _enemy(String(e[0]), float(e[1]), float(e[2]))
        for pk in data["pickups"]:
            _pickup(String(pk[0]), float(pk[1]), float(pk[2]))
        for c in data["coins"]:
            _pickup("coin", float(c[0]), float(c[1]))
        boss.set_script(load("res://scripts/radahn_maliketh_boss.gd"))
        boss.arena_min = 2450.0
        boss.arena_max = 3050.0
        boss.position = Vector2(2750.0, GROUND_Y)
    else:
        boss.set_script(load("res://scripts/hidden_boss.gd"))
        boss.arena_min = 600.0
        boss.arena_max = 1700.0
        boss.position = Vector2(1500.0, GROUND_Y)
    add_child(boss)
    boss.defeated.connect(_on_boss_defeated)
    boss_spawned = true
    _build_gate(float(data["gate_x"]), "EXIT [BOSS]")


func _on_boss_defeated() -> void:
    boss_dead = true
    if stage == 0:
        show_message("TREE SENTINEL kabur! Kau belum bisa membunuhnya... Gerbang terbuka — Greenwood menantimu.")
    elif stage == 4:
        Music.play("stage_4")
        show_message("TREE SENTINEL TUMBANG! Gerbang menuju The Last Sanctuary terbuka.")
    elif stage == 5:
        GameState.finished = true
        GameState.run_active = false   # petualangan tamat; lanjutkan lewat NEW GAME +
        var first_time := GameState.unlock_armor()
        var first_weapon := GameState.unlock_weapon()
        GameState.save_game()
        if first_weapon:
            var pop := CanvasLayer.new()
            pop.set_script(preload("res://scripts/reward_popup.gd"))
            add_child(pop)
        if first_time:
            show_message("STARSCOURGE RADAHN TUMBANG! DIDAPAT: Starscourge Radahn Set [C] + STARSCOURGE GREATSWORD [V] — dipakai di NEW GAME +.")
        else:
            show_message("STARSCOURGE RADAHN TUMBANG — GERBANG TERBUKA!")
    else:
        show_message("THE HOLLOW KING TUMBANG — GERBANG TERBUKA!")


func _on_heavy_slash(_pos: Vector2, _dir: int) -> void:
    pass


func _earth(pos: Vector2, size: Vector2, seed_value: int, floating: bool) -> void:
    var e = Earth.new()
    e.position = pos
    e.size = size
    e.seed_value = seed_value
    e.floating = floating
    e.theme_name = theme_name
    if dark and theme_name == "forest":
        e.modulate = Color(0.78, 0.84, 0.95)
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


func _spikes(x: float, sy: float = 470.0) -> void:
    var trap := Area2D.new()
    trap.set_script(load("res://scripts/spike_trap.gd"))
    trap.set("theme_name", theme_name)
    trap.set("dark", dark)
    trap.position = Vector2(x, sy - 14.0)
    add_child(trap)


func _enemy(kind: String, x: float, surf: float) -> void:
    var e = CharacterBody2D.new()
    e.set_script(load("res://scripts/enemy.gd"))
    e.enemy_kind = kind
    e.variant = String(data["variant"])
    if kind == "root_golem" and stage >= 2 and stage <= 4 and not miniboss_spawned:
        e.elite = true
        miniboss_spawned = true
    e.position = Vector2(x, surf - 45.0)
    add_child(e)


func _pickup(kind: String, x: float, y: float) -> void:
    var p = Area2D.new()
    p.set_script(load("res://scripts/pickup.gd"))
    p.kind = kind
    p.position = Vector2(x, y)
    add_child(p)


func _spawn_player() -> void:
    player = CharacterBody2D.new()
    player.set_script(load("res://scripts/player.gd"))
    # mulai berdiri di atas tanah, di sisi kiri
    player.position = Vector2(float(data["start_x"]), GROUND_Y - 32.0)
    var cs := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(26, 56)
    cs.shape = shape
    player.add_child(cs)
    add_child(player)
    Cinematic.player_light(player, "prolog" if stage == 0 else theme_name)
    player.health_changed.connect(_on_health)
    player.coins_changed.connect(_on_coins)
    player.potion_changed.connect(_on_potions)
    player.died.connect(_on_player_died)
    player.heavy_slash.connect(_on_heavy_slash)


# ------------------------------------------------------------------ HUD

func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.set_script(load("res://scripts/ue_hud.gd"))
    add_child(hud)
    hud.setup(stage, stage_title)
    hud.set_objective_caption(String(data.get("objective", "KALAHKAN MUSUH DAN CAPAI GERBANG")))
    player.regen_changed.connect(hud.set_regen)
    var camera := Camera2D.new()
    player.add_child(camera)
    camera.position = Vector2(0, -70)
    camera.limit_left = 0
    camera.limit_right = int(WORLD_W)
    camera.limit_top = 0
    camera.limit_bottom = 720
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 5
    _on_health(player.hp)
    _update_info()


func _build_pause() -> void:
    var pause := CanvasLayer.new()
    pause.set_script(load("res://scripts/pause.gd"))
    pause.layer = 20
    pause.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause)


func _on_health(value: int) -> void:
    if hud:
        hud.max_hp = float(GameState.max_hp_total())
        hud.set_health(value)


func _on_coins(_value: int) -> void:
    _update_info()


func _on_potions(_value: int) -> void:
    _update_info()


func _update_info() -> void:
    if hud:
        hud.set_coins(GameState.coins)
        hud.set_potions(GameState.potions)


func show_message(message: String) -> void:
    if hud:
        hud.show_message(message)


func _on_gate_entered(body: Node2D) -> void:
    if not body.is_in_group("player") or stage_complete:
        return
    var rem := _remaining_enemies()
    if _has_boss() and get_tree().get_nodes_in_group("final_boss").size() > 0:
        rem += 1
    if rem > 0:
        show_message("Gerbang EXIT terkunci! Kalahkan " + str(rem) + " musuh tersisa terlebih dahulu!")
        return
    stage_complete = true
    if stage < 5:
        GameState.player_hp = player.hp
        if stage == 1: GameState.dash_unlocked = true
        GameState.save_run(stage + 1, player.hp)   # autosave: lanjut dari stage berikutnya
        var next := "res://scenes/stage_%d.tscn" % (stage+1)
        get_tree().change_scene_to_file(next)
    elif stage == 6:
        _return_from_abyss()
    else:
        _show_complete()


func _show_complete() -> void:
    GameState.finished = true
    GameState.dash_unlocked = true
    GameState.run_active = false
    GameState.unlock_armor()
    GameState.unlock_weapon()
    GameState.save_game()
    var overlay := ColorRect.new()
    overlay.color = Color(0.01, 0.025, 0.02, 0.9)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(overlay)
    var label := Label.new()
    if GameState.hidden_cleared:
        label.text = "TRUE ENDING\n\nRaka menaklukkan The Hollow King dan menutup jurang selamanya.\nHutan terakhir benar-benar aman."
    else:
        label.text = "THE LAST FOREST SAVED\n\nRaka mengalahkan The Pale Warden dan memulihkan keseimbangan hutan!\nTerima kasih telah memainkan The Last Forest."
    label.text += "\n\nDIDAPAT: STARSCOURGE RADAHN SET + STARSCOURGE GREATSWORD\nDipakai di NEW GAME + (zirah [C], senjata OP [V])."
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.add_theme_font_size_override("font_size", 30)
    label.add_theme_color_override("font_color", Color("#e8edcf"))
    overlay.add_child(label)
    var btn := Button.new()
    btn.text = "MAIN MENU"
    btn.position = Vector2(310, 540)
    btn.size = Vector2(200, 52)
    overlay.add_child(btn)
    btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
    var btn2 := Button.new()
    btn2.text = "PILIH STAGE"
    btn2.position = Vector2(540, 540)
    btn2.size = Vector2(200, 52)
    overlay.add_child(btn2)
    btn2.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/stage_select.tscn"))
    var btn3 := Button.new()
    btn3.text = "NEW GAME +"
    btn3.position = Vector2(770, 540)
    btn3.size = Vector2(200, 52)
    overlay.add_child(btn3)
    btn3.pressed.connect(func():
        GameState.start_new_game_plus()
        get_tree().change_scene_to_file("res://scenes/stage_1.tscn"))
    btn3.grab_focus()


func _on_player_died() -> void:
    if dying:
        return
    dying = true
    var void_death: bool = player.death_cause == "void"
    if stage == 5 and not void_death and not boss_dead:
        _banish_to_abyss()
        return
    var overlay := ColorRect.new()
    overlay.color = Color(0.03, 0.0, 0.07, 0.0)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    var label := Label.new()
    label.text = "JATUH KE VOID...\nKamu mati!" if void_death else "KAMU KALAH...\nMemulai ulang stage"
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.add_theme_font_size_override("font_size", 44)
    label.add_theme_font_override("font", UI.spaced(10))
    label.add_theme_color_override("font_color", Color("#d9b8ff") if void_death else Color("#ff9e8a"))
    label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    label.add_theme_constant_override("outline_size", 10)
    label.modulate.a = 0.0
    overlay.add_child(label)
    var tw := create_tween()
    tw.tween_property(overlay, "color:a", 0.88, 0.9)
    tw.parallel().tween_property(label, "modulate:a", 1.0, 0.9)
    await get_tree().create_timer(1.8).timeout
    GameState.player_hp = 100
    get_tree().reload_current_scene()


func _banish_to_abyss() -> void:
    # Kalah dari The Pale Warden: terhempas ke jurang tempat hidden boss berada.
    var overlay := ColorRect.new()
    overlay.color = Color(0.25, 0.1, 0.45, 0.0)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    var label := Label.new()
    label.text = "TERHEMPAS KE JURANG...\nSesuatu menunggu di bawah."
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.add_theme_font_size_override("font_size", 40)
    label.add_theme_font_override("font", UI.spaced(8))
    label.add_theme_color_override("font_color", Color("#e0c8ff"))
    label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    label.add_theme_constant_override("outline_size", 10)
    label.modulate.a = 0.0
    overlay.add_child(label)
    var tw := create_tween()
    tw.tween_property(overlay, "color", Color(0.02, 0.0, 0.06, 0.95), 1.2)
    tw.parallel().tween_property(label, "modulate:a", 1.0, 1.2)
    await get_tree().create_timer(2.6).timeout
    GameState.player_hp = GameState.max_hp_total()
    GameState.hidden_unlocked = true
    # Kekuatan jurang membangunkan skill awal jalur PEMECAH (agar perisai bisa mulai dihancurkan)
    GameState.grant_nodes(["G0", "G1", "G2"])
    get_tree().change_scene_to_file("res://scenes/stage_6.tscn")


func _return_from_abyss() -> void:
    # Hidden boss kalah: kembali ke arena last boss dengan HP penuh.
    GameState.player_hp = GameState.max_hp_total()
    GameState.hidden_cleared = true
    GameState.from_abyss = true
    GameState.save_game()
    get_tree().change_scene_to_file("res://scenes/stage_5.tscn")
