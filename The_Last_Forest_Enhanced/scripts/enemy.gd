extends CharacterBody2D
# Musuh dengan AI SANGAT AGRESIF:
# Jarak deteksi luas, kecepatan kejar tinggi, jeda antar serangan sangat singkat,
# tidak ragu mengeroyok (hingga 5 musuh menyerang bersamaan), melompati rintangan.

# FSM states; navigation steering uses raycasts for ground continuity and wall/jump handling.
enum S { PATROL, ALERT, CHASE, WINDUP, ATTACK, RECOVER, RETREAT, HURT, SEARCH }

const EnemyArt = preload("res://scripts/enemy_art.gd")
const PuffFx = preload("res://scripts/fx_puff.gd")
const FxShader = preload("res://scripts/fx_shader.gd")
const GRAVITY := 1400.0
const MOVE_ACCEL := 1250.0
const MOVE_BRAKE := 1650.0

@export var enemy_kind := "slime"
@export var variant := "forest"
@export var elite := false
var mat: ShaderMaterial
var bar_extra := 0.0

var max_hp := 60
var hp := 60
var damage := 12
var move_speed := 95.0
var chase_speed := 175.0
var detect_range := 560.0
var attack_range := 105.0
var windup_time := 0.24
var recover_time := 0.32
var attack_cd_time := 0.45
var alert_time := 0.12
var dodge_chance := 0.45
var hurt_time := 0.14
var box := Vector2(36.0, 34.0)
var foot := 17.0
var bar_y := -37.0

var state: int = S.PATROL
var state_time := 0.0
var t := 0.0
var dead := false
var direction := -1
var facing := -1
var patrol_left := 0.0
var patrol_right := 0.0
var last_seen_x := 0.0
var player = null
var hit_flash := 0.0
var attack_cd := 0.0
var dodge_cd := 0.0
var jump_cd := 0.0
var guard_time := 0.0
var guard_cd := 0.0
var idle_time := 0.0
var search_time := 0.0
var look_timer := 0.0
var lost_time := 0.0
var strafe_dir := 1
var strafe_timer := 0.0
var retreat_time := 0.35
var retreat_burst := false
var saw_attack := false
var feint := false
var hit_player := false
var smash_done := false
var head_body: StaticBody2D = null
var volley_done := false   # archer/mage: tembakan kedua pada kesulitan tinggi
var fled := false
var seed_id := 0
var procedural_bias := 0.0
var last_decision := ""


func _ready() -> void:
    add_to_group("enemies")
    collision_layer = 2   # musuh tidak saling mendorong dengan pemain
    collision_mask = 1    # hanya bertabrakan dengan tanah
    match enemy_kind:
        "mask_imp":
            # Makhluk hutan bertopeng kayu + kapak batu (lincah, ganas, menebas cepat)
            max_hp = 85
            damage = 20
            move_speed = 115.0
            chase_speed = 215.0
            detect_range = 600.0
            attack_range = 92.0
            windup_time = 0.22
            recover_time = 0.28
            attack_cd_time = 0.40
            alert_time = 0.10
            dodge_chance = 0.55
            hurt_time = 0.12
            box = Vector2(38.0, 48.0)
        "root_golem":
            # Golem akar putih + kristal kuning (tank berat, hantaman gempa luas, sulit digoyahkan)
            max_hp = 165
            damage = 28
            move_speed = 85.0
            chase_speed = 148.0
            detect_range = 580.0
            attack_range = 110.0
            windup_time = 0.36
            recover_time = 0.42
            attack_cd_time = 0.65
            alert_time = 0.15
            dodge_chance = 0.10
            hurt_time = 0.08
            box = Vector2(52.0, 64.0)
        "wolf":
            max_hp = 95
            damage = 20
            move_speed = 130.0
            chase_speed = 240.0
            detect_range = 640.0
            attack_range = 175.0
            windup_time = 0.20
            recover_time = 0.28
            attack_cd_time = 0.42
            alert_time = 0.10
            dodge_chance = 0.60
            box = Vector2(56.0, 34.0)
        "goblin":
            max_hp = 130
            damage = 24
            move_speed = 95.0
            chase_speed = 155.0
            detect_range = 550.0
            attack_range = 88.0
            windup_time = 0.34
            recover_time = 0.40
            attack_cd_time = 0.55
            alert_time = 0.14
            hurt_time = 0.10
            box = Vector2(40.0, 52.0)
        "archer":
            # Pemanah berkerudung: menjaga jarak, menembak panah lurus (bisa di-parry dan dipantulkan)
            max_hp = 70
            damage = 17
            move_speed = 90.0
            chase_speed = 160.0
            detect_range = 760.0
            attack_range = 540.0
            windup_time = 0.55
            recover_time = 0.45
            attack_cd_time = 1.5
            alert_time = 0.15
            dodge_chance = 0.35
            hurt_time = 0.12
            box = Vector2(34.0, 52.0)
        "mage":
            # Penyihir: bola sihir lambat yang sedikit mengejar, lebih lincah menjauh, rapuh
            max_hp = 60
            damage = 22
            move_speed = 85.0
            chase_speed = 150.0
            detect_range = 720.0
            attack_range = 480.0
            windup_time = 0.75
            recover_time = 0.6
            attack_cd_time = 2.2
            alert_time = 0.2
            dodge_chance = 0.5
            hurt_time = 0.14
            box = Vector2(36.0, 58.0)
        _:
            max_hp = 70
            damage = 15
            move_speed = 100.0
            chase_speed = 175.0
            detect_range = 540.0
            attack_range = 105.0
            windup_time = 0.24
            recover_time = 0.32
            attack_cd_time = 0.48
            box = Vector2(36.0, 34.0)
    if elite:
        max_hp = int(float(max_hp) * 3.2)
        damage = int(float(damage) * 1.55)
        chase_speed *= 1.12
        attack_cd_time *= 0.78
        scale = Vector2(1.28, 1.28)
    # New Game+: musuh lebih tangguh
    max_hp = int(round(float(max_hp) * GameState.ng_hp_mult()))
    # Kesulitan: AI musuh makin cerdas (deteksi lebih jauh, kejar lebih cepat, serangan beruntun, lebih sering menghindar)
    var ai := GameState.ai_skill()
    detect_range *= 1.0 + 0.45 * ai
    chase_speed *= 1.0 + 0.22 * ai
    attack_cd_time *= 1.0 - 0.38 * ai
    windup_time *= 1.0 - 0.18 * ai
    recover_time *= 1.0 - 0.25 * ai
    alert_time *= 1.0 - 0.6 * ai
    dodge_chance = clampf(dodge_chance + 0.35 * ai, 0.05, 0.95)
    hp = max_hp
    foot = box.y * 0.5
    match enemy_kind:
        "root_golem":
            bar_extra = 30.0
        "goblin":
            bar_extra = 14.0
        "mask_imp":
            bar_extra = 8.0
        "wolf":
            bar_extra = 6.0
        "archer":
            bar_extra = 4.0
        "mage":
            bar_extra = 12.0
    bar_y = -foot - 20.0 - bar_extra
    mat = FxShader.make()
    material = mat
    if get_child_count() == 0:
        var cs := CollisionShape2D.new()
        var shape := RectangleShape2D.new()
        shape.size = box
        cs.shape = shape
        add_child(cs)
    _make_head()
    patrol_left = global_position.x - 140.0
    patrol_right = global_position.x + 140.0
    direction = -1 if randf() < 0.5 else 1
    facing = direction
    seed_id = randi() % 50
    procedural_bias = randf_range(-0.12, 0.12) # PCG: per-instance behavior variation
    strafe_dir = direction


func _physics_process(delta: float) -> void:
    if dead:
        return
    t += delta
    state_time += delta
    hit_flash = maxf(0.0, hit_flash - delta)
    attack_cd = maxf(0.0, attack_cd - delta)
    dodge_cd = maxf(0.0, dodge_cd - delta)
    jump_cd = maxf(0.0, jump_cd - delta)
    guard_time = maxf(0.0, guard_time - delta)
    guard_cd = maxf(0.0, guard_cd - delta)
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")

    if is_on_floor():
        if velocity.y > 0.0:
            velocity.y = 0.0
    else:
        velocity.y += GRAVITY * delta

    match state:
        S.PATROL:
            _do_patrol(delta)
        S.ALERT:
            _do_alert(delta)
        S.CHASE:
            _do_chase(delta)
        S.WINDUP:
            _do_windup(delta)
        S.ATTACK:
            _do_attack(delta)
        S.RECOVER:
            _do_recover(delta)
        S.RETREAT:
            _do_retreat(delta)
        S.HURT:
            _do_hurt(delta)
        S.SEARCH:
            _do_search(delta)

    move_and_slide()
    var level_node := get_parent()
    var max_w := 5600.0
    if level_node and "WORLD_W" in level_node:
        max_w = float(level_node.WORLD_W) - 30.0
    global_position.x = clampf(global_position.x, 30.0, max_w)
    # jatuh ke VOID = langsung mati (tanpa drop koin)
    if global_position.y > 640.0:
        _void_die()
        return
    mat.set_shader_parameter("flash", 1.0 if hit_flash > 0.0 else 0.0)
    queue_redraw()


# ---------------------------------------------------------------- utilitas

func _set_state(s: int) -> void:
    state = s
    state_time = 0.0
    retreat_burst = false
    if s == S.ATTACK:
        hit_player = false
        smash_done = false
        volley_done = false


func _player_ok() -> bool:
    return player != null and is_instance_valid(player)


func _dir_to_player() -> int:
    if not _player_ok():
        return facing
    return 1 if player.global_position.x >= global_position.x else -1


func _ground_ahead(dir: int) -> bool:
    var space := get_world_2d().direct_space_state
    var from := global_position + Vector2(float(dir) * (box.x * 0.5 + 8.0), 0.0)
    var to := from + Vector2(0.0, foot + 56.0)
    var q := PhysicsRayQueryParameters2D.create(from, to, 1)
    q.exclude = [get_rid()]
    var res := space.intersect_ray(q)
    return not res.is_empty()


func _walk(dir: int, speed: float, safe: bool = true) -> void:
    if dir == 0:
        velocity.x = move_toward(velocity.x, 0.0, MOVE_BRAKE * get_physics_process_delta_time())
        return
    if safe and is_on_floor() and not _ground_ahead(dir):
        # Saat mengejar agresif, coba lompati celah daripada berhenti!
        if state == S.CHASE and jump_cd <= 0.0:
            _try_jump(540.0)
            velocity.x = move_toward(velocity.x, float(dir) * speed, MOVE_ACCEL * get_physics_process_delta_time())
            return
        velocity.x = move_toward(velocity.x, 0.0, MOVE_BRAKE * get_physics_process_delta_time())
        return
    velocity.x = move_toward(velocity.x, float(dir) * speed, MOVE_ACCEL * get_physics_process_delta_time())


func _try_jump(power: float = 530.0) -> void:
    if is_on_floor() and jump_cd <= 0.0:
        velocity.y = -power
        jump_cd = 0.55


func _sees_player() -> bool:
    if not _player_ok():
        return false
    var dx: float = player.global_position.x - global_position.x
    var dy: float = player.global_position.y - global_position.y
    if absf(dy) > 240.0:
        return false
    var d := absf(dx)
    # Musuh memiliki bidang pandang; pemain yang bersembunyi di semak tidak terdeteksi
    if d < 105.0 and int(signf(dx)) == facing:
        return true
    if state == S.PATROL or state == S.SEARCH:
        return d < detect_range and int(signf(dx)) == facing
    return d < detect_range * 1.6


func _slot_free() -> bool:
    # Agresif: hingga 5 musuh bisa menyerang bersamaan tanpa antri lama
    var n := 0
    for e in get_tree().get_nodes_in_group("enemies"):
        if e != self and is_instance_valid(e):
            var st = e.get("state")
            if st == S.WINDUP or st == S.ATTACK:
                n += 1
    return n < 5


func _alert_others() -> void:
    for e in get_tree().get_nodes_in_group("enemies"):
        if e != self and is_instance_valid(e) and e.has_method("on_alerted"):
            if absf(e.global_position.x - global_position.x) < 680.0:
                e.on_alerted(last_seen_x)


func on_alerted(x: float) -> void:
    if dead:
        return
    if state == S.PATROL or state == S.SEARCH:
        last_seen_x = x
        search_time = 4.5
        _set_state(S.CHASE)


func _spot_player() -> void:
    last_seen_x = player.global_position.x
    facing = _dir_to_player()
    _set_state(S.ALERT)
    _alert_others()


# ---------------------------------------------------------------- state

func _do_patrol(delta: float) -> void:
    if _sees_player():
        _spot_player()
        return
    if idle_time > 0.0:
        idle_time -= delta
        velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
        if idle_time <= 0.0:
            direction = -direction
        return
    if global_position.x < patrol_left:
        direction = 1
    elif global_position.x > patrol_right:
        direction = -1
    if is_on_wall() or (is_on_floor() and not _ground_ahead(direction)):
        direction = -direction
    facing = direction
    velocity.x = move_toward(velocity.x, float(direction) * move_speed, MOVE_ACCEL * delta)
    if randf() < 0.002:
        idle_time = randf_range(0.4, 0.9)


func _do_alert(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
    facing = _dir_to_player()
    if state_time >= alert_time:
        _set_state(S.CHASE)


func _do_search(delta: float) -> void:
    if _sees_player():
        _spot_player()
        return
    search_time -= delta
    var dx := last_seen_x - global_position.x
    if absf(dx) > 36.0 and search_time > 1.0:
        var dir := 1 if dx > 0.0 else -1
        facing = dir
        _walk(dir, chase_speed * 0.9)
        if is_on_wall():
            _try_jump()
    else:
        velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
        look_timer -= delta
        if look_timer <= 0.0:
            facing = -facing
            look_timer = 0.45
    if search_time <= 0.0:
        patrol_left = global_position.x - 140.0
        patrol_right = global_position.x + 140.0
        _set_state(S.PATROL)


func _do_chase(delta: float) -> void:
    if not _player_ok():
        _set_state(S.PATROL)
        return
    var dx: float = player.global_position.x - global_position.x
    var dy: float = player.global_position.y - global_position.y
    var dist := absf(dx)
    var dir := 1 if dx >= 0.0 else -1

    if _sees_player():
        last_seen_x = player.global_position.x
        lost_time = 0.0
    else:
        lost_time += delta
        if lost_time > 2.5:
            search_time = 4.0
            _set_state(S.SEARCH)
            return
    facing = dir

    if _is_ranged():
        _do_ranged(delta, dist, dy, dir)
        return

    # Behavior-tree condition: jika serangan pemain terdeteksi dan jarak dekat,
    # jalankan decision tree guard/dodge/hold berdasarkan fuzzy threat score.
    var p_att: bool = player.attack_flash > 0.0
    if p_att and not saw_attack:
        saw_attack = true
        if dist < 150.0 and absf(dy) < 100.0:
            var threat := _fuzzy_threat(dist, dy, p_att)
            var defensive_action := _choose_defense(threat)
            last_decision = defensive_action
            if defensive_action == "guard" and guard_cd <= 0.0:
                guard_time = 0.48
                guard_cd = 1.05
            elif defensive_action == "dodge" and dodge_cd <= 0.0:
                _dodge(dir)
                return
    elif not p_att:
        saw_attack = false

    # menyerang agresif begitu masuk jangkauan
    var ready_to_fight := attack_cd <= 0.0 and _slot_free()
    if ready_to_fight and dist <= attack_range and absf(dy) < 90.0:
        feint = (enemy_kind == "wolf" or enemy_kind == "mask_imp") and randf() < (0.18 + absf(procedural_bias))
        _set_state(S.WINDUP)
        return

    # Selalu menekan pemain (tidak mundur pasif saat cooldown, tetap merangsek!)
    if dist > attack_range * 0.75:
        _walk(dir, chase_speed)
    else:
        strafe_timer -= delta
        if strafe_timer <= 0.0:
            strafe_dir = -strafe_dir
            strafe_timer = randf_range(0.35, 0.7)
        _walk(dir if ready_to_fight else strafe_dir, chase_speed * 0.65)

    # melompat agresif bila terhalang atau pemain berada di platform lebih tinggi
    if is_on_floor() and jump_cd <= 0.0:
        if is_on_wall() and dist > 15.0:
            _try_jump(550.0)
        elif dy < -45.0 and dist < 240.0:
            _try_jump(560.0)


# Pijakan di atas kepala: pemain bisa mendarat di kepala musuh tanpa tenggelam
# (satu arah: tetap bisa melompat menembus dari bawah). Layer 4 hanya dibaca pemain.
func _make_head() -> void:
    head_body = StaticBody2D.new()
    head_body.collision_layer = 4
    head_body.collision_mask = 0
    head_body.add_to_group("enemy_head")
    var hs := CollisionShape2D.new()
    var hr := RectangleShape2D.new()
    hr.size = Vector2(box.x * 0.92, 6.0)
    hs.shape = hr
    hs.one_way_collision = true
    head_body.position = Vector2(0.0, -box.y * 0.5 + 3.0)
    head_body.add_child(hs)
    add_child(head_body)


func _is_ranged() -> bool:
    return enemy_kind == "archer" or enemy_kind == "mage"


# Penembak: menjaga jarak (kiting), mundur bila didekati, menembak bila ada garis pandang dan cooldown siap.
func _do_ranged(delta: float, dist: float, dy: float, dir: int) -> void:
    var ai := GameState.ai_skill()
    var keep_min := 230.0 + 60.0 * ai
    var keep_max := attack_range * 0.9
    var can_back := is_on_floor() and _ground_ahead(-dir)
    if dist < keep_min and can_back:
        _walk(-dir, chase_speed * (1.0 + 0.2 * ai))
        # mage lincah: bila sangat dekat, blink menjauh
        if enemy_kind == "mage" and dist < 130.0 and dodge_cd <= 0.0:
            _dodge(dir)
            return
    elif dist > keep_max:
        _walk(dir, chase_speed)
    else:
        strafe_timer -= delta
        if strafe_timer <= 0.0:
            strafe_dir = -strafe_dir
            strafe_timer = randf_range(0.8, 1.6)
        _walk(strafe_dir, move_speed * 0.45)
    if is_on_floor() and jump_cd <= 0.0 and is_on_wall():
        _try_jump(540.0)
    if attack_cd <= 0.0 and dist <= attack_range and dist > 90.0 and absf(dy) < 150.0 and _sees_player():
        _set_state(S.WINDUP)


func _shoot(spread: float) -> void:
    if not _player_ok():
        return
    var origin := global_position + Vector2(float(facing) * 24.0, -foot * 0.3)
    var target: Vector2 = player.global_position + Vector2(0.0, -26.0)
    var dir_v := (target - origin).normalized().rotated(spread)
    var proj := Node2D.new()
    proj.set_script(load("res://scripts/enemy_projectile.gd"))
    proj.set("kind", "arrow" if enemy_kind == "archer" else "orb")
    proj.set("damage", damage)
    proj.set("homing", 0.0 if enemy_kind == "archer" else 1.1 + 0.8 * maxf(GameState.ai_skill(), 0.0))
    proj.set("velocity", dir_v * (640.0 if enemy_kind == "archer" else 270.0))
    proj.position = origin
    get_parent().add_child(proj)
    _spawn_fx(origin, Color("#8fe9ff") if enemy_kind == "mage" else Color("#d9c9a0"))


# Fuzzy logic: threat rises as distance closes and player attack animation begins.
func _fuzzy_threat(dist: float, dy: float, player_attacking: bool) -> float:
    var proximity := 1.0 - clampf(dist / 190.0, 0.0, 1.0)
    var alignment := 1.0 - clampf(absf(dy) / 120.0, 0.0, 1.0)
    var attack_signal := 0.85 if player_attacking else 0.15
    return clampf(proximity * 0.48 + alignment * 0.17 + attack_signal * 0.35 + procedural_bias, 0.0, 1.0)

# Small decision tree / rule-based layer. Heavy units prefer guarding; agile units evade.
func _choose_defense(threat: float) -> String:
    # Behavior Tree selector: evaluate higher-priority branches first.
    return _bt_defense_selector(threat)

func _bt_defense_selector(threat: float) -> String:
    # Sequence 1: threat is actionable?
    if threat < 0.35:
        return "hold"
    # Sequence 2: armored archetypes block if their guard is ready.
    if enemy_kind in ["root_golem", "goblin"] and guard_cd <= 0.0 and threat > 0.43:
        return "guard"
    # Sequence 3: agile archetypes evade based on fuzzy threat membership.
    if enemy_kind in ["wolf", "mask_imp"] and dodge_cd <= 0.0:
        if threat > (0.48 - dodge_chance * 0.18):
            return "dodge"
    # Fallback rule-based response.
    return "dodge" if threat > 0.78 and dodge_cd <= 0.0 else "hold"

func _dodge(dir: int) -> void:
    dodge_cd = 1.2
    attack_cd = 0.05   # langsung serangan balik!
    _set_state(S.RETREAT)
    retreat_burst = true
    retreat_time = 0.25
    velocity.x = -float(dir) * 320.0
    velocity.y = -240.0


func _do_windup(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
    var progress := state_time / windup_time
    if progress < 0.7 and _player_ok():
        facing = _dir_to_player()
    if feint and progress > 0.6:
        feint = false
        attack_cd = 0.18
        _set_state(S.RETREAT)
        retreat_time = 0.28
        return
    if state_time >= windup_time:
        _start_attack()


func _start_attack() -> void:
    _set_state(S.ATTACK)
    var dist := 130.0
    if _player_ok():
        dist = absf(player.global_position.x - global_position.x)
    match enemy_kind:
        "wolf":
            velocity.x = float(facing) * clampf(dist * 3.6, 440.0, 680.0)
            velocity.y = -250.0
        "mask_imp":
            # Lompatan tebasan kapak batu yang cepat
            velocity.x = float(facing) * clampf(dist * 3.2, 260.0, 420.0)
            velocity.y = -210.0
        "root_golem":
            # Hentakan maju berat
            velocity.x = float(facing) * 160.0
        "goblin":
            velocity.x = float(facing) * 140.0
        "archer", "mage":
            velocity.x = 0.0
        _:
            velocity.x = float(facing) * clampf(dist * 3.2, 260.0, 420.0)
            velocity.y = -340.0


func _do_attack(delta: float) -> void:
    if _is_ranged():
        velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
        if not smash_done and state_time >= 0.06:
            smash_done = true
            _shoot(0.0)
        # kesulitan tinggi: tembakan kedua (archer: susulan, mage: orb tambahan menyebar)
        if not volley_done and GameState.ai_skill() >= (0.6 if enemy_kind == "archer" else 0.5) and state_time >= 0.24:
            volley_done = true
            _shoot(0.0 if enemy_kind == "archer" else 0.22)
        if state_time >= 0.42:
            _end_attack()
        return
    if enemy_kind == "goblin" or enemy_kind == "root_golem":
        velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
        if not smash_done and state_time >= 0.10:
            smash_done = true
            _smash()
        if state_time >= 0.28:
            _end_attack()
        return
    if enemy_kind == "mask_imp":
        if not smash_done and state_time >= 0.08:
            smash_done = true
            _axe_slash()
        if (is_on_floor() and state_time > 0.14) or state_time > 0.45:
            _end_attack()
        return
    if _player_ok() and not hit_player:
        var dx: float = player.global_position.x - global_position.x
        var dy: float = player.global_position.y - global_position.y
        if absf(dx) < 42.0 and absf(dy) < 48.0:
            hit_player = true
            player.take_damage(damage, global_position.x, self)
    if (is_on_floor() and state_time > 0.14) or state_time > 0.8:
        _end_attack()


func _axe_slash() -> void:
    if _player_ok():
        var dx: float = (player.global_position.x - global_position.x) * float(facing)
        var dy: float = absf(player.global_position.y - global_position.y)
        if dx > -12.0 and dx < 84.0 and dy < 54.0:
            player.take_damage(damage, global_position.x, self)
    _spawn_fx(global_position + Vector2(float(facing) * 38.0, 0.0), Color("#c96548"))


func _smash() -> void:
    var reach := 108.0 if enemy_kind == "root_golem" else 92.0
    var fx_col := Color("#ffe033") if enemy_kind == "root_golem" else Color("#8a7a5a")
    if _player_ok():
        var dx: float = (player.global_position.x - global_position.x) * float(facing)
        var dy: float = absf(player.global_position.y - global_position.y)
        if dx > -14.0 and dx < reach and dy < 66.0:
            player.take_damage(damage, global_position.x, self)
    _spawn_fx(global_position + Vector2(float(facing) * 54.0, foot - 4.0), fx_col)


func _end_attack() -> void:
    velocity.x *= 0.25
    _set_state(S.RECOVER)


func _do_recover(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
    if state_time >= recover_time:
        attack_cd = attack_cd_time
        if enemy_kind == "wolf" and randf() < 0.45:
            _set_state(S.RETREAT)
            retreat_time = 0.42
        else:
            _set_state(S.CHASE)


func _do_retreat(delta: float) -> void:
    var away := -_dir_to_player()
    facing = -away
    if not retreat_burst:
        _walk(away, chase_speed * 0.9)
    else:
        velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
    if state_time >= retreat_time:
        _set_state(S.CHASE)


func _do_hurt(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
    if state_time >= hurt_time:
        attack_cd = minf(attack_cd, 0.12)   # langsung membalas dengan sangat agresif
        if not fled and enemy_kind == "slime" and hp < int(max_hp * 0.20):
            fled = true
            _set_state(S.RETREAT)
            retreat_time = 0.65
        else:
            _set_state(S.CHASE)


# ---------------------------------------------------------------- damage

func take_damage(amount: int, from_x: float = NAN) -> void:
    if dead:
        return
    var dmg := float(amount)
    var from_front := true
    if not is_nan(from_x):
        from_front = int(signf(from_x - global_position.x)) == facing
    var blocked := false
    if guard_time > 0.0 and from_front:
        dmg *= 0.35
        blocked = true
    elif state == S.RECOVER:
        dmg *= 1.25   # celah setelah menyerang
    hp -= int(roundf(dmg))
    hit_flash = 0.12
    _spawn_dmg(int(roundf(dmg)), blocked)
    if hp <= 0:
        if _player_ok():
            if player.has_method("on_enemy_killed"):
                player.on_enemy_killed()
            else:
                player.rage_kills += 1
        _die()
        return
    if _player_ok():
        last_seen_x = player.global_position.x
    _alert_others()
    # Tank (goblin & root_golem) tidak goyah saat sedang aba-aba/menyerang
    if (enemy_kind == "goblin" or enemy_kind == "root_golem") and (state == S.WINDUP or state == S.ATTACK):
        return
    var away := 1
    if not is_nan(from_x):
        away = 1 if global_position.x >= from_x else -1
    var kb := 70.0 if (blocked or enemy_kind == "root_golem") else 190.0
    velocity.x = float(away) * kb
    velocity.y = -130.0 if not blocked else -50.0
    _set_state(S.HURT)


# Dipanggil pemain saat PERFECT PARRY: musuh terpental, terguncang lebih lama, dan menerima serangan balik.
func on_parried(by: Node) -> void:
    if dead:
        return
    var px := global_position.x - float(facing) * 10.0
    if by != null and by is Node2D:
        px = (by as Node2D).global_position.x
    take_damage(45, px)
    if dead:
        return
    hit_flash = 0.22
    guard_time = 0.0
    velocity.x = -float(facing) * 260.0
    velocity.y = -150.0
    _set_state(S.HURT)
    state_time = -0.45   # stun lebih lama dari hurt biasa


func _die() -> void:
    dead = true
    if head_body != null and is_instance_valid(head_body):
        head_body.queue_free()
    var puff_col := Color("#dcd7d0") if enemy_kind == "root_golem" else (Color("#c96548") if enemy_kind == "mask_imp" else Color("#1a1722"))
    _spawn_fx(global_position + Vector2(0.0, foot - 10.0), puff_col)
    var always_coin := GameState.perk("coin_guarantee") > 0.0
    if always_coin or randf() < 0.85:
        var n_coins := 1
        if randf() < GameState.perk("coin_double"):
            n_coins = 2
        for i in range(n_coins):
            _drop("coin", Vector2(float(i) * 18.0 - float(n_coins - 1) * 9.0, 0.0))
    if randf() < GameState.perk("potion_drop"):
        _drop("potion", Vector2(0.0, -14.0))
    queue_free()


func _drop(kind: String, off: Vector2) -> void:
    var p = preload("res://scripts/pickup.gd").new()
    p.kind = kind
    p.position = position + off
    get_parent().add_child(p)


func _spawn_dmg(amount: int, blocked: bool) -> void:
    var n := Node2D.new()
    n.set_script(preload("res://scripts/damage_number.gd"))
    n.set("text", str(amount))
    var col := Color("#ffffff")
    if blocked:
        col = Color("#9aa7b4")
    elif amount >= 40:
        col = Color("#ffd35a")
    n.set("color", col)
    n.position = global_position + Vector2(randf_range(-10.0, 10.0), -foot - 26.0)
    get_parent().add_child(n)


func _void_die() -> void:
    if dead:
        return
    dead = true
    _spawn_fx(global_position, Color("#8a4dff"))
    queue_free()


func _spawn_fx(pos: Vector2, col: Color) -> void:
    var fx := Node2D.new()
    fx.set_script(PuffFx)
    fx.set("color", col)
    fx.position = pos
    get_parent().add_child(fx)


# ---------------------------------------------------------------- gambar

func _draw() -> void:
    var anim := "idle"
    var prog := -1.0
    match state:
        S.HURT:
            anim = "hurt"
        S.ALERT:
            anim = "windup"
            prog = 0.0
        S.WINDUP:
            anim = "windup"
            prog = clampf(state_time / windup_time, 0.0, 0.999)
        S.ATTACK:
            anim = "attack"
            prog = clampf(state_time / 0.30, 0.0, 0.999)
        _:
            if guard_time > 0.0 and (enemy_kind == "goblin" or enemy_kind == "root_golem"):
                anim = "guard"
            elif absf(velocity.x) > 25.0 or not is_on_floor():
                anim = "move"
    var charge := 0.0
    if state == S.WINDUP:
        charge = clampf(state_time / windup_time, 0.0, 1.0)
    if elite:
        var pulse := 0.5 + 0.5 * sin(t * 3.0)
        draw_circle(Vector2(0.0, -foot * 0.7), 48.0 + pulse * 5.0, Color(0.85, 0.22, 0.12, 0.12))
        draw_arc(Vector2(0.0, -foot * 0.7), 43.0 + pulse * 4.0, 0.0, TAU, 48, Color("#e7a35c"), 2.5)
    var sw := 36.0 if enemy_kind == "root_golem" else (30.0 if enemy_kind == "wolf" else 22.0)
    draw_set_transform(Vector2(0.0, foot), 0.0, Vector2(1.0, 0.2))
    draw_circle(Vector2.ZERO, sw, Color(0, 0, 0, 0.38 if is_on_floor() else 0.14))
    draw_circle(Vector2.ZERO, sw * 0.62, Color(0, 0, 0, 0.28 if is_on_floor() else 0.1))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    EnemyArt.draw_enemy(self, enemy_kind, variant, anim, t, facing, foot, prog)
    if state == S.WINDUP and _is_ranged() and _player_ok():
        var o := Vector2(float(facing) * 24.0, -foot * 0.3)
        var tv: Vector2 = (player.global_position + Vector2(0.0, -26.0)) - global_position - o
        var aim := tv.normalized() * minf(tv.length(), 260.0)
        var a := clampf(state_time / windup_time, 0.0, 1.0)
        draw_line(o, o + aim, Color(1.0, 0.3, 0.25, 0.12 + 0.4 * a), 1.5 + a)
    if elite:
        draw_string(ThemeDB.fallback_font, Vector2(-54.0, bar_y - 18.0), "ELITE  •  MINI BOSS", HORIZONTAL_ALIGNMENT_CENTER, 108.0, 11, Color("#ffca82"))
    if state == S.ALERT or (state == S.WINDUP and charge > 0.15):
        draw_string(ThemeDB.fallback_font, Vector2(-5.0, bar_y - 6.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#ff5a4a"))
    if hp < max_hp:
        var w := 46.0 if enemy_kind == "root_golem" else 40.0
        var ratio := float(hp) / float(max_hp)
        draw_rect(Rect2(-w * 0.5 - 1.0, bar_y - 1.0, w + 2.0, 6.0), Color(0.02, 0.02, 0.03, 0.85))
        draw_rect(Rect2(-w * 0.5, bar_y, w * ratio, 4.0), Color("#ff5a4a"))
        draw_rect(Rect2(-w * 0.5, bar_y, w * ratio, 1.0), Color(1, 1, 1, 0.35))
