extends CharacterBody2D

signal health_changed(value: int)
signal coins_changed(value: int)
signal potion_changed(value: int)
signal heavy_slash(pos: Vector2, dir: int)
signal regen_changed(active: bool)
signal died

const HeroArt = preload("res://scripts/hero_art.gd")
const RadahnArmor = preload("res://scripts/radahn_armor.gd")
const HeroData = preload("res://scripts/hero_data.gd")
const GravityWave = preload("res://scripts/gravity_wave.gd")
const SPEED := 270.0
const JUMP_VELOCITY := -520.0
const GRAVITY := 1350.0
const ATTACK_RANGE := 78.0
const ATTACK_DAMAGE := 25
const HEAVY_RANGE := 135.0
const HEAVY_DAMAGE := 55
const DASH_SPEED := 720.0
const GROUND_ACCEL := 1900.0
const GROUND_BRAKE := 2400.0
const BASE_REGEN := 2.5   # HP per detik saat auto heal (di luar battle)

var hp := 100
var facing := 1
var attack_cooldown := 0.0
var dash_time := 0.0
var dash_cooldown := 0.0
var hurt_cooldown := 0.0
var invulnerable := false
var attack_flash := 0.0
var attack_dur := 0.16
var is_heavy_attack := false
var knock_time := 0.0
var anim_t := 0.0
var dead := false
var death_cause := ""
var out_of_battle_time := 0.0
var rage_kills := 0
var rage_active := false
var rage_time := 0.0
var rage_anim := 0.0
var regen_accum := 0.0
var skill_tree: CanvasLayer

# --- status battle / auto heal ---
var battle_timer := 0.0
var battle_check := 0.0
var in_battle := false
var regen_active := false
var regen_fx := 0.0
# --- kemampuan dari pohon skill ---
var air_jumps := 0
var dash_hit: Array = []
var shield_timer := 0.0
var revive_used := false
var lifesteal_accum := 0.0
var coin_accum := 0.0
# Parry gaya Sekiro: tekan = guard. Detik pertama = PERFECT PARRY (deflect), setelahnya block biasa.
const ParrySfx = preload("res://scripts/parry_sfx.gd")
const PERFECT_WINDOW := 0.20     # jendela perfect parry sejak tombol ditekan
const GUARD_MIN := 0.26          # guard minimal walau tombol dilepas cepat (tap)
const GUARD_COOLDOWN := 0.22
const GUARD_RAISE := 0.10        # animasi menaikkan pedang
const GUARD_OUT_LEN := 0.12      # animasi menurunkan pedang
const PARRY_ANIM_LEN := 0.36     # animasi tangkisan sempurna
const PARRY_GUARD_FRAME := 4     # frame "guard" pada sprite parry
const PARRY_FRAMES := 12
const BLOCK_TAKEN := 0.25        # damage yang tetap masuk saat block biasa
var guarding := false
var guard_t := 0.0
var guard_cd := 0.0
var parry_anim := 0.0
var guard_out := 0.0
var block_recoil := 0.0
var riposte_t := 0.0             # bonus damage setelah perfect parry
var parry_flash := 0.0
var flare_t := 0.0
var flare_pos := Vector2.ZERO
var cam_shake := 0.0
var sparks: Array = []
var _sfx: AudioStreamPlayer
var _sfx2: AudioStreamPlayer

# --- serangan: kombo katana 3 tebasan (Ghost of Tsushima), serangan berat (Elden Ring), riposte (Sekiro) ---
const RIPOSTE_DAMAGE := 60
const ATK_ANIMS := ["attack", "attack2", "attack3"]
# w = bobot durasi per frame (aba-aba lambat, tebasan cepat), hit = frame saat bilah mengenai, dur = detik total
const ATK_DEF := {
	"attack": {"w": [1.0, 0.9, 0.6, 0.6, 0.8, 1.1, 1.4], "hit": 3, "dur": 0.30, "dmg": 1.0, "reach": 1.0, "lunge": 130.0},
	"attack2": {"w": [0.8, 0.9, 0.7, 0.6, 0.7, 1.0, 1.3], "hit": 3, "dur": 0.30, "dmg": 1.1, "reach": 1.05, "lunge": 150.0},
	"attack3": {"w": [1.1, 1.0, 0.8, 0.6, 0.55, 0.8, 1.0, 1.1, 1.4], "hit": 4, "dur": 0.46, "dmg": 1.7, "reach": 1.35, "lunge": 280.0},
	"heavy": {"w": [1.0, 1.1, 1.4, 1.2, 0.5, 0.4, 0.5, 1.4, 1.0, 1.0], "hit": 6, "dur": 0.54, "dmg": 1.0, "reach": 1.0, "lunge": 340.0},
	"riposte": {"w": [0.9, 0.9, 0.5, 0.8, 0.6, 0.8, 1.0, 1.0], "hit": 2, "dur": 0.34, "dmg": 1.0, "reach": 1.25, "lunge": 300.0},
}
var atk_anim := ""
var atk_t := 0.0
var atk_len := 0.0
var atk_hit_t := 0.0
var atk_struck := false
var atk_heavy := false
var atk_buffer := 0.0
var combo_step := 0
var combo_timer := 0.0
var parry_variant := 0
var deflect_anim := "parry"
var shock_t := 0.0
var shock_pos := Vector2.ZERO
var dust: Array = []
var vow_t := 0.0           # Sumpah Emas: bonus damage setelah potion
var chain_t := 0.0         # Standoff: bonus damage setelah membunuh
var burning: Array = []    # Api Redmanes: musuh yang terbakar
var burn_tick := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_mask = 1 | 4   # tanah + pijakan kepala musuh
	GameState.perks_changed.connect(_on_perks_changed)
	hp = mini(GameState.player_hp, GameState.max_hp_total())
	if hp <= 0:
		hp = GameState.max_hp_total()
	_apply_stage_bonus()
	health_changed.emit(hp)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_sfx2 = AudioStreamPlayer.new()
	add_child(_sfx2)
	skill_tree = preload("res://scripts/skill_tree.gd").new()
	get_tree().current_scene.add_child(skill_tree)


func _unhandled_key_input(event: InputEvent) -> void:
	# C = pakai / lepas Starscourge Radahn Set (hanya New Game+)
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_V and not dead:
		var wmsg := GameState.toggle_weapon()
		_spawn_float(wmsg.substr(0, 28), Color("#ffb070"))
		var lv2 := get_tree().current_scene
		if lv2 and lv2.has_method("show_message"):
			lv2.show_message(wmsg)
		queue_redraw()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_C and not dead:
		var msg := GameState.toggle_armor()
		_spawn_float(msg.substr(0, 28), Color("#ffd98a"))
		var lv := get_tree().current_scene
		if lv and lv.has_method("show_message"):
			lv.show_message(msg)
		queue_redraw()


func _apply_stage_bonus() -> void:
	rage_kills = int(GameState.perk("rage_start"))
	revive_used = false
	var min_potions := 2 + int(GameState.perk("start_potion"))
	if GameState.potions < min_potions:
		GameState.potions = min_potions
	if GameState.bonus_stage != GameState.current_stage and GameState.perk("start_coins") > 0.0:
		GameState.coins += int(GameState.perk("start_coins"))
		GameState.bonus_stage = GameState.current_stage


func _on_perks_changed() -> void:
	hp = mini(hp, GameState.max_hp_total())
	GameState.player_hp = hp
	health_changed.emit(hp)


func rage_need() -> int:
	return maxi(2, 5 - int(GameState.perk("rage_need")))


func _speed() -> float:
	var m := 1.0 + GameState.perk("speed_pct")
	if rage_active:
		m += GameState.perk("rage_speed")
	return SPEED * m


func _physics_process(delta: float) -> void:
	anim_t += delta
	if dead:
		# animasi mati: jatuh perlahan (void) atau terpental lalu roboh (HP habis)
		velocity.y += GRAVITY * (0.35 if death_cause == "void" else 1.0) * delta
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
		move_and_slide()
		queue_redraw()
		return
	knock_time = maxf(0.0, knock_time - delta)
	shield_timer = maxf(0.0, shield_timer - delta)
	rage_time = maxf(0.0, rage_time - delta)
	if rage_active and rage_time <= 0.0:
		rage_active = false
		rage_anim = 0.45 # animasi melepas topeng
	if rage_anim > 0.0:
		rage_anim = maxf(0.0, rage_anim-delta)
	if Input.is_action_just_pressed("rage") and rage_kills >= rage_need() and not rage_active:
		rage_active = true
		rage_time = 10.0 + GameState.perk("rage_time")
		rage_kills = 0
		rage_anim = 0.8 # animasi memakai topeng

	_update_battle_and_regen(delta)

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	parry_flash = maxf(0.0, parry_flash - delta)
	_update_guard(delta)
	_update_attack(delta)
	# berkedip saat kebal sesaat setelah terkena serangan
	modulate.a = 0.45 if (hurt_cooldown > 0.0 and int(anim_t * 12.0) % 2 == 0) else 1.0
	if dash_time > 0.0:
		_cancel_attack()
		dash_time -= delta
		velocity.x = facing * DASH_SPEED
		velocity.y = 0
		if GameState.perk("dash_iframes") > 0.0:
			hurt_cooldown = maxf(hurt_cooldown, 0.12)
		if GameState.perk("dash_damage") > 0.0:
			_dash_strike()
		move_and_slide()
		queue_redraw()
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		air_jumps = int(GameState.perk("double_jump"))
		if velocity.y > 0:
			velocity.y = 0

	var direction := Input.get_axis("move_left", "move_right")
	if atk_anim != "":
		direction = 0.0   # saat menebas, pahlawan komit pada arahnya
	var spd := _speed() * (0.4 if guarding else 1.0)
	if knock_time > 0.0:
		velocity.x = move_toward(velocity.x, 0, spd * 3.0 * delta)
	elif direction != 0:
		facing = int(sign(direction))
		var target_speed: float = direction * spd
		velocity.x = move_toward(velocity.x, target_speed, GROUND_ACCEL * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_BRAKE * (0.3 if atk_anim != "" else 1.0) * delta)

	if Input.is_action_just_pressed("jump"):
		var jv := JUMP_VELOCITY * (1.0 + GameState.perk("jump_pct"))
		if is_on_floor():
			velocity.y = jv
		elif air_jumps > 0:
			air_jumps -= 1
			velocity.y = jv * 0.92
	if Input.is_action_just_pressed("parry"):
		start_parry()
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("dash") and GameState.dash_unlocked and dash_cooldown <= 0:
		_end_guard(false)
		parry_anim = 0.0
		dash_time = 0.18 * (1.0 + GameState.perk("dash_len"))
		dash_cooldown = maxf(0.3, 1.0 * (1.0 - clampf(GameState.perk("dash_cd"), 0.0, 0.7)))
		dash_hit.clear()
	if Input.is_action_just_pressed("potion"):
		use_potion()
	if Input.is_action_just_pressed("heavy_attack"):
		heavy_attack()
	if Input.is_action_just_pressed("heal") and GameState.current_stage >= 3:
		heal_nature()

	var vy_before := velocity.y
	move_and_slide()
	# menginjak kepala musuh: tidak tenggelam, memantul kecil, lalu tergelincir turun
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var cobj = col.get_collider()
		if cobj is Node and (cobj as Node).is_in_group("enemy_head") and col.get_normal().y < -0.5:
			var en := (cobj as Node).get_parent() as Node2D
			if en != null:
				var side := signf(global_position.x - en.global_position.x)
				if side == 0.0:
					side = float(facing)
				if vy_before > 380.0:
					velocity.y = -300.0
				else:
					global_position.x += side * 150.0 * delta
			break
	queue_redraw()


# ------------------------------------------------------------------ battle & auto heal

func _detect_battle() -> bool:
	if battle_timer > 0.0:
		return true
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var dd = e.get("dead")
		if dd != null and dd:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < 360.0:
			return true
		var st = e.get("state")
		if st != null and int(st) != 0 and d < 900.0:
			return true   # musuh yang sudah waspada / mengejar
	for b in get_tree().get_nodes_in_group("final_boss"):
		if is_instance_valid(b):
			var bd = b.get("dead")
			if (bd == null or not bd) and global_position.distance_to(b.global_position) < 1100.0:
				return true
	return false


func _update_battle_and_regen(delta: float) -> void:
	battle_timer = maxf(0.0, battle_timer - delta)
	battle_check -= delta
	if battle_check <= 0.0:
		battle_check = 0.2
		in_battle = _detect_battle()
	if in_battle:
		out_of_battle_time = 0.0
	else:
		out_of_battle_time += delta
	var max_total := GameState.max_hp_total()
	var healing_now := false
	if hp < max_total:
		var base := (BASE_REGEN + GameState.perk("regen_flat")) * (1.0 + GameState.perk("regen_mult"))
		var rate := 0.0
		if not in_battle and out_of_battle_time >= maxf(0.6, 2.5 - GameState.perk("regen_delay")):
			rate = base
			healing_now = true
		elif in_battle and GameState.perk("combat_regen") > 0.0:
			rate = base * GameState.perk("combat_regen")
		if rate > 0.0:
			regen_accum += delta * rate
			if regen_accum >= 1.0:
				var whole := int(regen_accum)
				regen_accum -= float(whole)
				hp = mini(max_total, hp + whole)
				GameState.player_hp = hp
				health_changed.emit(hp)
	if healing_now != regen_active:
		regen_active = healing_now
		regen_changed.emit(regen_active)
	regen_fx = move_toward(regen_fx, 1.0 if regen_active else 0.0, delta * 3.0)


# ------------------------------------------------------------------ serangan

func _calc_damage(base: int, heavy: bool, target: Node) -> int:
	var m := 1.0 + GameState.perk("dmg_pct")
	m += GameState.perk("heavy_dmg") if heavy else GameState.perk("normal_dmg")
	if rage_active:
		m *= 2.0 + GameState.perk("rage_dmg")
	if riposte_t > 0.0:
		m *= 1.5
	if vow_t > 0.0:
		m += GameState.perk("vow_dmg")
	if chain_t > 0.0:
		m += GameState.perk("chain_dmg")
	if atk_anim == "riposte":
		m *= 1.0 + GameState.perk("riposte_mult")
		if GameState.perk("deathblow") > 0.0 and target != null and target.is_in_group("enemies"):
			m *= 1.0 + GameState.perk("deathblow")   # Deathblow Shinobi: musuh biasa langsung ambruk
	if GameState.perk("execute") > 0.0 and target != null:
		var th = target.get("hp")
		var mh = target.get("max_hp")
		if th != null and mh != null and float(mh) > 0.0 and float(th) / float(mh) < 0.3:
			m += GameState.perk("execute")
	var dmg := float(base) * m
	if randf() < GameState.perk("crit_chance"):
		dmg *= 1.5 + GameState.perk("crit_dmg")
	return int(dmg)


func _on_dealt(dmg: int) -> void:
	battle_timer = 4.0
	var ls := GameState.perk("lifesteal")
	if rage_active:
		ls += GameState.perk("rage_lifesteal")
	if ls > 0.0:
		lifesteal_accum += float(dmg) * ls
		if lifesteal_accum >= 1.0:
			var whole := int(lifesteal_accum)
			lifesteal_accum -= float(whole)
			heal(whole, false)


func _strike(reach: float, base: int, heavy: bool) -> int:
	var hits := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var dist := global_position.distance_to(enemy.global_position)
		var dx: float = (enemy.global_position.x - global_position.x) * float(facing)
		if dist < reach and dx > (-25.0 if heavy else 0.0):
			var dmg := _calc_damage(base, heavy, enemy)
			enemy.take_damage(dmg, global_position.x)
			_on_dealt(dmg)
			hits += 1
			if heavy and GameState.perk("burn") > 0.0:
				_ignite(enemy)
	for boss in get_tree().get_nodes_in_group("final_boss"):
		if is_instance_valid(boss) and boss.has_method("hit_test") and boss.hit_test(global_position, facing, reach):
			if boss.has_method("is_skill_immune") and boss.is_skill_immune():
				# Boss kebal skill: damage HP = damage dasar; damage perisai hanya dari skill PEMECAH
				var sb := GameState.perk("shield_break") + (GameState.perk("shield_break_heavy") if heavy else 0.0)
				var sdmg := int(float(base) * sb)
				if sdmg > 0 and randf() < GameState.perk("shield_crit"):
					sdmg *= 2
				boss.hit_special(base, sdmg, global_position.x)
				battle_timer = 4.0
				hits += 1
				continue
			var bdmg := _calc_damage(base, heavy, boss)
			boss.take_damage(bdmg, global_position.x)
			_on_dealt(bdmg)
			hits += 1
			if heavy and GameState.perk("burn") > 0.0:
				_ignite(boss)
	return hits


func _dash_strike() -> void:
	var dmg := int(GameState.perk("dash_damage") * (1.0 + GameState.perk("dmg_pct")))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var eid := enemy.get_instance_id()
		if dash_hit.has(eid):
			continue
		if global_position.distance_to(enemy.global_position) < 58.0:
			dash_hit.append(eid)
			enemy.take_damage(dmg, global_position.x)
			_on_dealt(dmg)


func attack() -> void:
	if dead or dash_time > 0.0:
		return
	if atk_anim != "":
		atk_buffer = 0.28   # simpan input untuk menyambung kombo
		return
	_cancel_parry_pose()
	if riposte_t > 0.0 and _target_ahead(210.0):
		_start_attack("riposte")   # balasan setelah perfect parry (deathblow ala Sekiro)
		return
	var step := combo_step if combo_timer > 0.0 else 0
	_start_attack(ATK_ANIMS[step])
	combo_step = (step + 1) % 3


func heavy_attack() -> void:
	if dead or dash_time > 0.0:
		return
	if atk_anim != "":
		var ct := atk_hit_t + (atk_len - atk_hit_t) * 0.45
		if atk_t < ct or atk_anim == "heavy":
			return
	_cancel_parry_pose()
	combo_step = 0
	_start_attack("heavy")


func _target_ahead(r: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var ep: Vector2 = (e as Node2D).global_position
			var dx := (ep.x - global_position.x) * float(facing)
			if dx > -20.0 and dx < r and absf(ep.y - global_position.y) < 140.0:
				return true
	for b in get_tree().get_nodes_in_group("final_boss"):
		if is_instance_valid(b) and b.has_method("hit_test") and b.hit_test(global_position, facing, r):
			return true
	return false


func _start_attack(anim: String) -> void:
	var d: Dictionary = ATK_DEF[anim]
	var w: Array = d["w"]
	var total := 0.0
	for x in w:
		total += float(x)
	var before := 0.0
	for i in range(int(d["hit"])):
		before += float(w[i])
	var dur := float(d["dur"]) * (1.0 - clampf(GameState.perk("atk_speed"), 0.0, 0.5))
	if anim == "heavy":
		dur *= clampf(1.0 + GameState.perk("heavy_cd"), 0.5, 1.6)
	atk_anim = anim
	atk_t = 0.0
	atk_len = dur
	atk_hit_t = dur * before / total
	atk_struck = false
	atk_heavy = anim == "heavy"
	is_heavy_attack = atk_heavy
	attack_dur = dur
	attack_flash = dur
	atk_buffer = 0.0
	var dirx := Input.get_axis("move_left", "move_right")
	if dirx != 0.0:
		facing = int(sign(dirx))


func _end_attack() -> void:
	atk_anim = ""
	attack_flash = 0.0
	is_heavy_attack = false
	atk_heavy = false
	combo_timer = 0.5
	if atk_buffer > 0.0:
		atk_buffer = 0.0
		var step := combo_step if combo_timer > 0.0 else 0
		_start_attack(ATK_ANIMS[step])
		combo_step = (step + 1) % 3


func _cancel_attack() -> void:
	if atk_anim == "":
		return
	atk_anim = ""
	attack_flash = 0.0
	is_heavy_attack = false
	atk_heavy = false
	atk_buffer = 0.0
	combo_timer = 0.0
	combo_step = 0


func _update_attack(delta: float) -> void:
	combo_timer = maxf(0.0, combo_timer - delta)
	atk_buffer = maxf(0.0, atk_buffer - delta)
	shock_t = maxf(0.0, shock_t - delta)
	vow_t = maxf(0.0, vow_t - delta)
	chain_t = maxf(0.0, chain_t - delta)
	_update_burn(delta)
	_update_dust(delta)
	if atk_anim == "":
		attack_flash = 0.0
		return
	atk_t += delta
	if not atk_struck and atk_t >= atk_hit_t:
		atk_struck = true
		_do_hit()
	attack_flash = maxf(0.001, atk_len - atk_t)
	var cancel_t := atk_hit_t + (atk_len - atk_hit_t) * 0.45
	if atk_buffer > 0.0 and atk_t >= cancel_t and atk_anim != "heavy" and atk_anim != "riposte":
		atk_buffer = 0.0
		var step := combo_step
		_start_attack(ATK_ANIMS[step])
		combo_step = (step + 1) % 3
		return
	if atk_t >= atk_len:
		_end_attack()


# Frame (pecahan) sprite untuk animasi serangan, memakai bobot durasi tiap frame.
func _atk_frame_f() -> float:
	var d: Dictionary = ATK_DEF[atk_anim]
	var w: Array = d["w"]
	var total := 0.0
	for x in w:
		total += float(x)
	var p := clampf(atk_t / maxf(atk_len, 0.001), 0.0, 0.9999) * total
	var acc := 0.0
	for i in range(w.size()):
		var span := float(w[i])
		if p < acc + span:
			return float(i) + (p - acc) / span
		acc += span
	return float(w.size() - 1)


# Momen bilah mengenai sasaran.
func _do_hit() -> void:
	var d: Dictionary = ATK_DEF[atk_anim]
	var reach := (HEAVY_RANGE if atk_heavy else ATTACK_RANGE) * float(d["reach"]) * (1.0 + GameState.perk("range_pct"))
	var base := 0
	if atk_anim == "riposte":
		base = RIPOSTE_DAMAGE
		if GameState.weapon_active():
			base = int(float(base) * 1.8)
	else:
		base = int(round(float(HEAVY_DAMAGE if atk_heavy else ATTACK_DAMAGE) * float(d["dmg"])))
	velocity.x = float(facing) * float(d["lunge"])
	var hits := _strike(reach, base, atk_heavy)
	if atk_anim == "riposte":
		riposte_t = 0.0
	var big := atk_heavy or atk_anim == "attack3" or atk_anim == "riposte"
	_play_sfx2(ParrySfx.swing(1 if big else 0), -9.0)
	if atk_heavy:
		heavy_slash.emit(global_position, facing)
		_ground_slam()
	if hits > 0:
		GameState.hit_stop(0.09 if big else 0.045, 0.05)
		cam_shake = maxf(cam_shake, 6.0 if big else 2.5)
		_spawn_sparks(global_position + Vector2(float(facing) * minf(reach * 0.7, 90.0), -16.0), 14 if big else 7, 0.7 if big else 0.45)
	if (GameState.weapon_active() or GameState.perk("wave_combo") > 0.0) and (atk_heavy or atk_anim == "attack3"):
		_spawn_gravity_wave(atk_heavy)


func _ground_slam() -> void:
	shock_t = 0.45
	shock_pos = global_position + Vector2(float(facing) * 70.0, 28.0)
	for i in range(16):
		var a := randf_range(PI * 1.05, PI * 1.95)
		var sp := randf_range(80.0, 300.0)
		dust.append({"p": shock_pos + Vector2(randf_range(-20.0, 20.0), 0.0), "v": Vector2(cos(a), sin(a) * 0.6) * sp, "l": 0.6, "m": 0.6, "r": randf_range(4.0, 9.0)})
	cam_shake = maxf(cam_shake, 7.0)
	_play_sfx2(ParrySfx.slam(), -4.0)
	var qd := GameState.perk("quake")
	if qd > 0.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not e.has_method("take_damage"):
				continue
			var ep: Vector2 = (e as Node2D).global_position
			if absf(ep.x - shock_pos.x) < 240.0 and absf(ep.y - shock_pos.y) < 160.0:
				var pull := clampf(shock_pos.x - ep.x, -80.0, 80.0)   # Hentakan Gravitasi: musuh tertarik ke pusat
				var en2 := e as Node2D
				en2.global_position.x += pull
				e.take_damage(int(qd * (1.0 + GameState.perk("dmg_pct"))), shock_pos.x)


func _ignite(target: Node) -> void:
	for b in burning:
		if b["n"] == target:
			b["t"] = 3.0
			return
	burning.append({"n": target, "t": 3.0})


func _update_burn(delta: float) -> void:
	if burning.is_empty():
		return
	burn_tick -= delta
	var tick := burn_tick <= 0.0
	if tick:
		burn_tick = 0.5
	var i := burning.size() - 1
	while i >= 0:
		var b: Dictionary = burning[i]
		var n = b["n"]   # tanpa tipe: musuh bisa sudah di-free (assign instance terhapus = error)
		b["t"] = float(b["t"]) - delta
		if not is_instance_valid(n) or float(b["t"]) <= 0.0 or (n.get("dead") == true):
			burning.remove_at(i)
		elif tick and n.has_method("take_damage"):
			if n.has_method("is_skill_immune") and n.is_skill_immune():
				burning.remove_at(i)
			else:
				n.take_damage(int(GameState.perk("burn") * (1.0 + GameState.perk("dmg_pct") * 0.5)), NAN)
		i -= 1


func _update_dust(delta: float) -> void:
	var i := dust.size() - 1
	while i >= 0:
		var d: Dictionary = dust[i]
		var v: Vector2 = d["v"]
		v *= maxf(0.0, 1.0 - 3.0 * delta)
		d["v"] = v
		d["p"] = Vector2(d["p"]) + v * delta
		d["l"] = float(d["l"]) - delta
		if float(d["l"]) <= 0.0:
			dust.remove_at(i)
		i -= 1


func _spawn_gravity_wave(big: bool) -> void:
	if get_parent() == null:
		return
	var w := Node2D.new()
	w.set_script(GravityWave)
	w.set("dir", facing)
	w.set("dmg", int(float(HEAVY_DAMAGE if big else ATTACK_DAMAGE) * (1.0 + GameState.perk("dmg_pct")) * (1.6 if big else 1.0)))
	w.set("speed", 700.0 if big else 560.0)
	get_parent().add_child(w)
	w.global_position = global_position + Vector2(float(facing) * 50.0, 8.0)


func _play_sfx2(stream: AudioStream, vol: float) -> void:
	if _sfx2 == null:
		return
	_sfx2.stream = stream
	_sfx2.volume_db = vol
	_sfx2.pitch_scale = randf_range(0.93, 1.07)
	_sfx2.play()


func on_enemy_killed() -> void:
	rage_kills += 1
	if GameState.perk("chain_dmg") > 0.0:
		chain_t = 4.0
	if randf() < GameState.perk("kill_wave"):
		_spawn_gravity_wave(false)
	var kh := int(GameState.perk("kill_heal"))
	if kh > 0:
		heal(kh, true)
	if rage_active and GameState.perk("rage_extend") > 0.0:
		rage_time += GameState.perk("rage_extend")


# ------------------------------------------------------------------ pemulihan

func heal(amount: int, show_text: bool = true) -> void:
	var max_total := GameState.max_hp_total()
	if amount <= 0 or hp >= max_total:
		return
	hp = mini(max_total, hp + amount)
	GameState.player_hp = hp
	health_changed.emit(hp)
	if show_text and amount >= 2:
		_spawn_float("+" + str(amount), Color("#7dffa8"))


func _spawn_float(text: String, col: Color) -> void:
	if get_parent() == null:
		return
	var n := Node2D.new()
	n.set_script(preload("res://scripts/damage_number.gd"))
	n.set("text", text)
	n.set("color", col)
	n.position = global_position + Vector2(randf_range(-8.0, 8.0), -64.0)
	get_parent().add_child(n)


func use_potion() -> void:
	if GameState.potions <= 0 or hp >= GameState.max_hp_total():
		return
	GameState.potions -= 1
	if GameState.perk("vow_dmg") > 0.0:
		vow_t = 12.0
		_spawn_float("SUMPAH EMAS", Color("#ffd35a"))
	heal(40 + int(GameState.perk("potion_heal")))
	potion_changed.emit(GameState.potions)


func heal_nature() -> void:
	heal(25)


func die(cause: String = "hp") -> void:
	if dead:
		return
	dead = true
	death_cause = cause
	# matikan tabrakan supaya tubuh menembus tanah / jatuh bebas
	collision_layer = 0
	collision_mask = 0
	dash_time = 0.0
	_cancel_attack()
	modulate.a = 1.0
	hurt_cooldown = 0.0
	var tw := create_tween().set_parallel(true)
	if cause == "void":
		# kamera berhenti mengikuti agar pemain terlihat tenggelam ke dalam void
		for c in get_children():
			if c is Camera2D:
				c.reparent(get_parent(), true)
		velocity = Vector2(velocity.x * 0.3, maxf(velocity.y, 80.0))
		tw.tween_property(self, "rotation", float(facing) * 3.2, 1.0)
		tw.tween_property(self, "scale", Vector2(0.4, 0.4), 1.0)
		tw.tween_property(self, "modulate:a", 0.0, 1.0)
	else:
		velocity = Vector2(-float(facing) * 140.0, -260.0)
		tw.tween_property(self, "rotation", -float(facing) * 1.45, 0.45)
		tw.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.7)
	died.emit()


# ------------------------------------------------------------------ parry / guard (gaya Sekiro)

func start_parry() -> void:
	if dead or guarding or guard_cd > 0.0 or knock_time > 0.0:
		return
	if parry_anim > PARRY_ANIM_LEN * 0.55:   # masih di tengah tangkisan sebelumnya
		return
	_cancel_attack()
	guarding = true
	guard_t = 0.0
	guard_out = 0.0
	parry_anim = 0.0


func _end_guard(play_out: bool = true) -> void:
	if not guarding:
		return
	guarding = false
	guard_cd = GUARD_COOLDOWN
	if play_out:
		guard_out = GUARD_OUT_LEN


func _cancel_parry_pose() -> void:
	_end_guard(false)
	parry_anim = 0.0
	guard_out = 0.0


func _update_guard(delta: float) -> void:
	guard_cd = maxf(0.0, guard_cd - delta)
	parry_anim = maxf(0.0, parry_anim - delta)
	guard_out = maxf(0.0, guard_out - delta)
	block_recoil = maxf(0.0, block_recoil - delta)
	riposte_t = maxf(0.0, riposte_t - delta)
	flare_t = maxf(0.0, flare_t - delta)
	_update_sparks(delta)
	_update_camera_shake(delta)
	if guarding:
		guard_t += delta
		if guard_t >= GUARD_MIN and not Input.is_action_pressed("parry"):
			_end_guard()


func _guard_hit_from_front(from_x: float) -> bool:
	if is_nan(from_x):
		return true
	var dir := 1 if from_x > global_position.x else -1
	return dir == facing


# Tangkisan sempurna: animasi deflect, percikan api, hit-stop, guncangan kamera,
# lalu penyerang terguncang (boss: postur/perisai hancur sementara).
func _resolve_parry(source: Object, from_x: float) -> void:
	guarding = false
	guard_t = 0.0
	guard_cd = 0.0
	guard_out = 0.0
	parry_anim = PARRY_ANIM_LEN
	parry_variant = 1 - parry_variant
	deflect_anim = "parry2" if parry_variant == 1 else "parry"
	parry_flash = 0.42
	flare_t = 0.16
	hurt_cooldown = maxf(hurt_cooldown, 0.3)
	riposte_t = 1.2
	velocity.x = -float(facing) * 150.0
	battle_timer = 4.0
	out_of_battle_time = 0.0
	flare_pos = global_position + Vector2(float(facing) * 38.0, -14.0)
	_spawn_sparks(flare_pos, 30, 1.0)
	_spawn_float("PERFECT PARRY", Color("#ffe28a"))
	_play_sfx(true)
	cam_shake = 7.0
	_camera_punch()
	GameState.hit_stop(0.09, 0.06)
	var ph := int(GameState.perk("parry_heal"))
	if ph > 0:
		heal(ph)
	var psk := GameState.perk("parry_shock")
	if psk > 0.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("take_damage") and e != source and global_position.distance_to((e as Node2D).global_position) < 220.0:
				e.take_damage(int(psk), global_position.x)
		_spawn_sparks(global_position + Vector2(0.0, -20.0), 22, 0.9)
	if source != null and source.has_method("on_parried"):
		source.on_parried(self)


# Block biasa (lewat jendela perfect): sebagian besar damage ditahan, tanpa serangan balik.
func _resolve_block(from_x: float) -> void:
	hurt_cooldown = 0.3
	block_recoil = 0.16
	var away := 1 if global_position.x >= from_x else -1
	if is_nan(from_x):
		away = -facing
	velocity.x = float(away) * 170.0
	flare_pos = global_position + Vector2(float(facing) * 34.0, -14.0)
	_spawn_sparks(flare_pos, 9, 0.5)
	_play_sfx(false)
	cam_shake = 2.5
	GameState.hit_stop(0.04, 0.15)


func _play_sfx(perfect: bool) -> void:
	if _sfx == null:
		return
	_sfx.stream = ParrySfx.clang(perfect)
	_sfx.volume_db = -3.0 if perfect else -8.0
	_sfx.pitch_scale = randf_range(0.95, 1.06)
	_sfx.play()


func _spawn_sparks(pos: Vector2, count: int, power: float) -> void:
	for i in range(count):
		var a := randf_range(-1.7, 1.7)
		var speed := randf_range(220.0, 700.0) * power
		var life := randf_range(0.22, 0.5)
		sparks.append({"p": pos, "v": Vector2(cos(a) * float(facing), sin(a) - 0.25) * speed, "l": life, "m": life})


func _update_sparks(delta: float) -> void:
	var i := sparks.size() - 1
	while i >= 0:
		var sp: Dictionary = sparks[i]
		var v: Vector2 = sp["v"]
		v.y += 900.0 * delta
		v *= maxf(0.0, 1.0 - 2.6 * delta)
		sp["v"] = v
		sp["p"] = Vector2(sp["p"]) + v * delta
		sp["l"] = float(sp["l"]) - delta
		if float(sp["l"]) <= 0.0:
			sparks.remove_at(i)
		i -= 1


func _update_camera_shake(delta: float) -> void:
	if cam_shake <= 0.0:
		return
	var cam := get_viewport().get_camera_2d()
	cam_shake = maxf(0.0, cam_shake - delta * 36.0)
	if cam:
		cam.offset = Vector2.ZERO if cam_shake <= 0.0 else Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake


func _camera_punch() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var z0 := cam.zoom
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(cam, "zoom", z0 * 1.045, 0.05)
	tw.tween_property(cam, "zoom", z0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func take_damage(amount: int, from_x: float = NAN, source: Object = null) -> void:
	if dead or hurt_cooldown > 0:
		return
	var blocked := false
	# Hanya serangan yang punya sumber (musuh/boss) dari depan yang bisa ditangkis / di-block.
	if guarding and source != null and amount < 9999 and _guard_hit_from_front(from_x):
		if guard_t <= PERFECT_WINDOW + GameState.perk("perfect_window"):
			_resolve_parry(source, from_x)
			return
		blocked = true
		amount = maxi(1, int(ceil(float(amount) * BLOCK_TAKEN)))
		_resolve_block(from_x)
	elif guarding:
		_end_guard(false)
	parry_anim = 0.0
	if not blocked:
		_cancel_attack()
	if amount < 9999 and GameState.ng_plus > 0:
		amount = maxi(1, int(round(float(amount) * GameState.ng_dmg_mult())))   # New Game+: musuh lebih menyakitkan
	if amount < 9999 and GameState.difficulty != 1:
		amount = maxi(1, int(round(float(amount) * GameState.diff_dmg_mult())))   # kesulitan: damage musuh
	# Perisai Akar: menahan satu serangan penuh
	if not blocked and GameState.perk("shield") > 0.0 and shield_timer <= 0.0:
		shield_timer = 20.0
		hurt_cooldown = 0.5
		_spawn_float("TERTAHAN", Color("#9fe0ff"))
		return
	var red := clampf(GameState.perk("dmg_red"), 0.0, 0.6)
	var dmg := maxi(1, int(ceil(float(amount) * (1.0 - red))))
	if blocked:
		_spawn_float("BLOCK", Color("#9feaff"))
	elif not is_nan(from_x):
		var away := 1 if global_position.x >= from_x else -1
		var kr := 1.0 - clampf(GameState.perk("knock_resist"), 0.0, 0.9)
		velocity.x = away * 260.0 * kr
		velocity.y = -230.0 * (0.4 + 0.6 * kr)
		knock_time = maxf(0.05, 0.2 * kr)
	hp = maxi(0, hp - dmg)
	if not blocked:
		hurt_cooldown = 0.7 + GameState.perk("iframes")
	battle_timer = 4.0
	out_of_battle_time = 0.0
	GameState.player_hp = hp
	health_changed.emit(hp)
	if not blocked:
		_thorns(from_x)
	if hp <= 0:
		if GameState.perk("revive") > 0.0 and not revive_used:
			revive_used = true
			hp = maxi(1, GameState.max_hp_total() / 2)
			hurt_cooldown = 2.0
			GameState.player_hp = hp
			health_changed.emit(hp)
			_spawn_float("BANGKIT!", Color("#ffe58a"))
		else:
			die("hp")


func _thorns(from_x: float) -> void:
	var th := GameState.perk("thorns")
	if th <= 0.0 or is_nan(from_x):
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("take_damage") and e.global_position.distance_to(global_position) < 140.0:
			e.take_damage(int(th), global_position.x)


func collect_coin(amount: int = 1) -> void:
	coin_accum += float(amount) * (1.0 + GameState.perk("coin_pct"))
	var whole := int(coin_accum)
	coin_accum -= float(whole)
	GameState.coins += whole
	coins_changed.emit(GameState.coins)


func _draw() -> void:
	# bayangan kontak lembut di tanah (kedalaman ala render 3D)
	draw_set_transform(Vector2(0.0, 28.0), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.4 if is_on_floor() else 0.16))
	draw_circle(Vector2.ZERO, 15.0, Color(0, 0, 0, 0.3 if is_on_floor() else 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_regen_fx()
	var star := GameState.weapon_active()
	var fa := ""
	var ff := 0
	if atk_anim != "":
		fa = atk_anim
		ff = int(_atk_frame_f())
	elif parry_anim > 0.0:
		fa = deflect_anim
		var k := 1.0 - parry_anim / PARRY_ANIM_LEN
		ff = mini(PARRY_GUARD_FRAME + 1 + int(k * float(PARRY_FRAMES - PARRY_GUARD_FRAME - 1)), PARRY_FRAMES - 1)
	elif guarding:
		if guard_t < GUARD_RAISE:
			fa = "parry"
			ff = int(guard_t / GUARD_RAISE * float(PARRY_GUARD_FRAME))
		else:
			fa = "guard"
			ff = int(anim_t * 7.0) % 4
	elif guard_out > 0.0:
		fa = "parry"
		ff = int(guard_out / GUARD_OUT_LEN * float(PARRY_GUARD_FRAME))
	var armor_on := GameState.armor_active()
	var run_ratio := clampf(absf(velocity.x) / SPEED, 0.0, 1.5)
	if armor_on:
		RadahnArmor.draw_back(self, anim_t, facing, run_ratio)
	HeroArt.draw_hero(self, anim_t, facing, absf(velocity.x) / SPEED, is_on_floor(), velocity.y, -1.0, 28.0, dash_time > 0.0, false, knock_time > 0.0, fa, ff, star)
	if armor_on:
		RadahnArmor.draw_front(self, HeroArt.last_anim, HeroArt.last_frame, anim_t, facing, run_ratio, 28.0)
	if star:
		_draw_star_aura()
	_draw_attack_trail()
	_draw_ground_fx()
	_draw_parry_fx()
	if riposte_t > 0.0 and atk_anim == "" and not dead:
		draw_string(ThemeDB.fallback_font, Vector2(-30.0, -84.0), "SERANG!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.9, 0.5, 0.55 + 0.45 * sin(anim_t * 20.0)))
	if rage_active or rage_anim > 0.0:
		var alpha := 1.0 if rage_active else clampf(rage_anim/0.45,0.0,1.0)
		draw_arc(Vector2(0,-48),15,0,TAU,24,Color(0.8,0.95,1.0,0.8*alpha),3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-54),Vector2(12,-54),Vector2(9,-39),Vector2(0,-34),Vector2(-9,-39)]),Color(0.10,0.13,0.19,alpha))
		draw_circle(Vector2(-5,-47),2,Color(1,0.25,0.2,alpha))
		draw_circle(Vector2(5,-47),2,Color(1,0.25,0.2,alpha))
	if dash_time > 0.0:
		for i in range(3):
			var y := -14.0 + float(i) * 18.0
			draw_line(Vector2(-facing * 26.0, y), Vector2(-facing * (62.0 + float(i) * 10.0), y), Color(0.5, 0.9, 1.0, 0.55), 3.0)


# Efek tangkisan: sapuan bilah, kilatan benturan, cincin kejut, dan percikan api.
func _draw_parry_fx() -> void:
	# sapuan bilah mengikuti animasi deflect (jejak dari posisi ujung pedang tiap frame)
	if parry_anim > 0.0:
		var k := 1.0 - parry_anim / PARRY_ANIM_LEN
		var cf := float(PARRY_GUARD_FRAME + 1) + k * float(PARRY_FRAMES - PARRY_GUARD_FRAME - 2)
		_draw_blade_trail(deflect_anim, float(PARRY_GUARD_FRAME), cf, 1.0 - smoothstep(0.35, 0.8, k), Color(1.0, 0.93, 0.7))
	if parry_flash > 0.0:
		var pa := clampf(parry_flash / 0.42, 0.0, 1.0)
		var rr := 26.0 + (1.0 - pa) * 70.0
		draw_arc(to_local(flare_pos), rr, 0.0, TAU, 36, Color(1.0, 0.86, 0.45, pa * pa), 4.0 * pa + 1.0)
	if flare_t > 0.0:
		var fk := flare_t / 0.16
		var fp := to_local(flare_pos)
		var len_a := 62.0 * fk
		draw_circle(fp, 20.0 * fk, Color(1.0, 0.85, 0.5, 0.35 * fk))
		draw_circle(fp, 9.0 * fk, Color(1.0, 1.0, 1.0, 0.9 * fk))
		for q in range(4):
			var ang := float(q) * PI * 0.25 + 0.1
			var d := Vector2(cos(ang), sin(ang))
			var ln := len_a if q % 2 == 0 else len_a * 0.6
			draw_line(fp - d * ln, fp + d * ln, Color(1.0, 0.95, 0.75, fk), 2.5 * fk + 0.5)
	for sp in sparks:
		var sv: Vector2 = sp["v"]
		var sl: float = float(sp["l"]) / float(sp["m"])
		var p0 := to_local(Vector2(sp["p"]))
		var tail := sv.normalized() * minf(sv.length() * 0.045, 26.0)
		draw_line(p0 - tail, p0, Color(1.0, 0.62 + 0.38 * sl, 0.2 + 0.6 * sl, sl), 1.5 + 2.0 * sl)


func _draw_regen_fx() -> void:
	# Perisai Akar siap
	if GameState.perk("shield") > 0.0 and shield_timer <= 0.0 and not dead:
		draw_arc(Vector2(0, -8), 44.0, 0.0, TAU, 36, Color(0.55, 0.85, 1.0, 0.35 + 0.15 * sin(anim_t * 4.0)), 2.0)
	# Efek AUTO HEAL: aura hijau + tanda plus naik, hanya menyala saat TIDAK sedang battle
	if regen_fx <= 0.01 or dead:
		return
	var a := regen_fx
	var pulse := 0.5 + 0.5 * sin(anim_t * 3.0)
	draw_circle(Vector2(0, -6), 46.0 + pulse * 4.0, Color(0.35, 1.0, 0.55, 0.10 * a))
	draw_circle(Vector2(0, -6), 32.0, Color(0.45, 1.0, 0.65, 0.10 * a))
	draw_arc(Vector2(0, -6), 40.0 + pulse * 3.0, 0.0, TAU, 40, Color(0.55, 1.0, 0.7, 0.55 * a), 2.0)
	for i in range(6):
		var ph := fposmod(anim_t * 0.7 + float(i) / 6.0, 1.0)
		var px := sin(float(i) * 2.3 + anim_t) * 22.0
		var py := 26.0 - ph * 78.0
		var col := Color(0.6, 1.0, 0.7, (1.0 - ph) * a)
		draw_rect(Rect2(px - 1.0, py - 4.0, 2.0, 8.0), col)
		draw_rect(Rect2(px - 4.0, py - 1.0, 8.0, 2.0), col)


# ------------------------------------------------------------------ jejak tebasan & efek senjata

func _to_hero(v: Vector2) -> Vector2:
	return Vector2(v.x * float(facing), v.y + 28.0)


# Posisi [tangan, ujung pedang] pada frame pecahan f (sudut diinterpolasi agar tebasan mulus).
func _blade_at(arr: Array, f: float) -> Array:
	var n := arr.size()
	var i0 := clampi(int(floor(f)), 0, n - 1)
	var i1 := mini(i0 + 1, n - 1)
	var k := clampf(f - float(i0), 0.0, 1.0)
	var a: Array = arr[i0]
	var b: Array = arr[i1]
	var h0: Vector2 = a[0]
	var t0: Vector2 = a[1]
	var h1: Vector2 = b[0]
	var t1: Vector2 = b[1]
	var v0 := t0 - h0
	var v1 := t1 - h1
	var ang := v0.angle() + wrapf(v1.angle() - v0.angle(), -PI, PI) * k
	var ln := lerpf(v0.length(), v1.length(), k)
	var hand := h0.lerp(h1, k)
	return [hand, hand + Vector2.from_angle(ang) * ln]


func _draw_blade_trail(anim: String, f0: float, cf: float, fade: float, col: Color) -> void:
	var tips: Dictionary = HeroData.TIP_STAR if GameState.weapon_active() else HeroData.TIP
	var arr: Array = tips.get(anim, [])
	if arr.size() < 2 or cf <= f0 or fade <= 0.01:
		return
	var steps := int(ceil((cf - f0) * 4.0))
	var prev_t := Vector2.ZERO
	var prev_m := Vector2.ZERO
	for s in range(steps + 1):
		var f := minf(f0 + float(s) * 0.25, cf)
		var bl := _blade_at(arr, f)
		var hnd: Vector2 = bl[0]
		var tp: Vector2 = bl[1]
		var tl := _to_hero(tp)
		var ml := _to_hero(hnd.lerp(tp, 0.45))
		if s > 0 and (tl - prev_t).length() > 0.6 and (ml - prev_m).length() > 0.1:
			var k := float(s) / float(steps)
			var al := k * k * fade
			draw_colored_polygon(PackedVector2Array([prev_m, prev_t, tl, ml]), Color(col.r, col.g, col.b, 0.75 * al))
			draw_line(prev_t, tl, Color(1.0, 1.0, 1.0, al), 2.5)
		prev_t = tl
		prev_m = ml


func _draw_attack_trail() -> void:
	if atk_anim == "":
		return
	var d: Dictionary = ATK_DEF[atk_anim]
	var p := atk_t / maxf(atk_len, 0.001)
	var hit_p := atk_hit_t / maxf(atk_len, 0.001)
	var fade := clampf(1.0 - (p - hit_p) / maxf(0.001, 1.0 - hit_p) * 1.3, 0.0, 1.0)
	var col := Color(0.82, 0.94, 1.0)
	if GameState.weapon_active():
		col = Color(1.0, 0.68, 0.3)
	elif atk_anim == "riposte":
		col = Color(1.0, 0.85, 0.6)
	_draw_blade_trail(atk_anim, float(maxi(0, int(d["hit"]) - 1)), _atk_frame_f(), fade, col)


# Aura bara/gravitasi pada Starscourge Greatsword.
func _draw_star_aura() -> void:
	var arr: Array = HeroData.TIP_STAR.get(HeroArt.last_anim, [])
	if arr.is_empty():
		return
	var fr: Array = arr[clampi(HeroArt.last_frame, 0, arr.size() - 1)]
	var hnd: Vector2 = fr[0]
	var tp: Vector2 = fr[1]
	var h := _to_hero(hnd)
	var e := _to_hero(tp)
	var pulse := 0.5 + 0.5 * sin(anim_t * 5.0)
	draw_circle(h.lerp(e, 0.55), 17.0 + pulse * 3.0, Color(1.0, 0.4, 0.12, 0.10))
	draw_circle(e, 9.0 + pulse * 2.0, Color(1.0, 0.6, 0.25, 0.20))
	draw_circle(e, 3.5, Color(1.0, 0.9, 0.6, 0.55))
	# lidah api yang naik dari bilah
	for i in range(10):
		var ph := fposmod(anim_t * 1.3 + float(i) * 0.1, 1.0)
		var pos := h.lerp(e, float(i) / 10.0 + 0.05) + Vector2(sin(anim_t * 5.0 + float(i) * 2.0) * 3.0, -ph * 22.0)
		draw_circle(pos, 2.6 * (1.0 - ph) + 0.5, Color(1.0, 0.45 + 0.4 * ph, 0.12, 0.85 * (1.0 - ph)))
	# percikan petir biru di sekitar bilah dan tangan (jalur bergerigi, berkedip)
	var seed_t := floorf(anim_t * 18.0)
	for q in range(3):
		var a0 := h.lerp(e, fposmod(seed_t * 0.37 + float(q) * 0.31, 0.9) + 0.05)
		var pts := PackedVector2Array()
		var cur := a0
		for k in range(5):
			pts.append(cur)
			cur += Vector2(sin(seed_t * 12.9898 + float(q * 7 + k)) * 7.0, cos(seed_t * 78.233 + float(q * 5 + k)) * 7.0)
		draw_polyline(pts, Color(0.55, 0.8, 1.0, 0.9), 1.6)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.7), 0.7)


# Gelombang kejut + debu saat serangan berat menghantam tanah.
func _draw_ground_fx() -> void:
	if shock_t > 0.0:
		var k := 1.0 - shock_t / 0.45
		draw_set_transform(to_local(shock_pos), 0.0, Vector2(1.0, 0.18))
		draw_arc(Vector2.ZERO, 30.0 + k * 150.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.5, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
		draw_arc(Vector2.ZERO, 18.0 + k * 100.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, (1.0 - k) * 0.7), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for d in dust:
		var l := float(d["l"]) / float(d["m"])
		draw_circle(to_local(Vector2(d["p"])), float(d["r"]) * (1.4 - l * 0.4), Color(0.62, 0.52, 0.4, 0.55 * l))
