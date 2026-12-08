extends "res://scripts/boss_base.gd"
# PROLOG: TREE SENTINEL — kesatria emas berkuda dengan halberd & perisai besar (Elden Ring).
# Satu fase. HP dikalibrasi untuk pemain level awal; damage ~20-30% HP dasar per serangan.

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const AD = preload("res://scripts/art_data.gd")
const Brain = preload("res://scripts/sentinel_brain.gd")

enum State { INTRO, IDLE, TELEGRAPH, ATTACK, RECOVER, FLEE }

const RIG_S := 0.8
const TS_HP := 1400

var state: State = State.INTRO
var state_time := 0.0
var attack_name := ""
var last_attack := ""
var cur: Dictionary = {}
var tele_len := 0.8
var attack_len := 0.5
var rec_len := 0.9
var style := "overhead"
var lift := 0.0
var move_active := false
var move_t0 := 0.0
var move_dur := 0.4
var move_from := 0.0
var move_to := 0.0
var move_contact := 0
var move_hit := false
var walk_t := 0.0
var movement_blend := 0.0
var previous_x := 0.0
var rear := 0.0
var combo_count := 0
# --- pengaturan dari level ---
var hp_total := TS_HP     # HP total boss (prolog 1400; stage 4 jauh lebih besar)
var flee_at := 0.0        # >0: saat HP turun ke fraksi ini boss TIDAK bisa dikalahkan — ia kabur (prolog)
var dormant := false      # tertidur sampai pemain mencapai wake_x (arena stage 4)
var wake_x := 0.0
var flee_t := 0.0
var brain = null          # otak AI: behavior tree + fuzzy + decision tree + rule-based


func _ready() -> void:
	super._ready()
	previous_x = global_position.x
	setup_phases([hp_total])
	brain = Brain.new(self)
	boss_title = "TREE SENTINEL"
	boss_sub = "Penjaga Erdtree yang kehilangan akal"
	bar_color = Color("#e0b44a")
	hurtbox = Rect2(-170.0, -360.0, 340.0, 360.0)
	invuln = true
	if dormant:
		if bar:
			bar.visible = false
	elif flee_at > 0.0:
		_announce("TREE SENTINEL — penjaga emas Erdtree menyerangmu! Parry [{parry}] bisa menggagalkan tebasannya. Kau belum cukup kuat untuk membunuhnya...")
	else:
		_announce("TREE SENTINEL — penjaga emas Erdtree menyerangmu! Parry [{parry}] bisa menggagalkan tebasannya.")


func _interrupt() -> void:
	if state == State.TELEGRAPH or state == State.ATTACK or state == State.RECOVER:
		lift = 0.0
		rear = 0.0
		move_active = false
		_goto(State.IDLE)

func _process(delta: float) -> void:
	super._process(delta)
	if dead:
		return
	if dormant:
		if is_instance_valid(player) and player.global_position.x >= wake_x:
			dormant = false
			state = State.INTRO
			state_time = 0.0
			shake = 12.0
			if bar:
				bar.visible = true
			Music.play("boss_sentinel", 0.8)
			_announce("TREE SENTINEL kembali! Kali ini kau harus mengalahkannya — tidak ada jalan lain menuju Stage 5.")
		queue_redraw()
		return
	brain.observe(delta)
	if _stagger_tick(delta):
		queue_redraw()
		return
	state_time += delta
	var spd: float = absf(global_position.x - previous_x) / maxf(delta, 0.0001)
	previous_x = global_position.x
	movement_blend = move_toward(movement_blend, clampf(spd / 380.0, 0.0, 1.0), delta * 4.0)
	walk_t += delta * (3.0 + movement_blend * 9.0)
	match state:
		State.INTRO:
			if state_time >= 2.2:
				invuln = false
				_goto(State.IDLE)
		State.IDLE:
			_face_player()
			if is_instance_valid(player):
				var dx: float = player.global_position.x - global_position.x
				if absf(dx) > 250.0:
					global_position.x += signf(dx) * 230.0 * delta
					clamp_x()
			if state_time >= brain.idle_len():
				_decide()
		State.TELEGRAPH:
			if bool(cur.get("track", true)):
				_face_player()
			if attack_name == "horse_stomp":
				rear = smoothstep(0.0, 1.0, state_time / maxf(tele_len, 0.01))
			if state_time >= tele_len:
				_goto(State.ATTACK)
		State.ATTACK:
			_run(delta)
			if state_time >= attack_len:
				move_active = false
				_goto(State.RECOVER)
		State.FLEE:
			flee_t += delta
			facing = 1
			global_position.x += 640.0 * delta
			if flee_t > 1.8:
				modulate.a = move_toward(modulate.a, 0.0, delta * 1.0)
			if flee_t >= 3.6 or global_position.x > arena_max + 1100.0:
				_finish_flee()
				return
		State.RECOVER:
			rear = move_toward(rear, 0.0, delta * 3.0)
			lift = move_toward(lift, 0.0, delta * 600.0)
			if state_time >= rec_len:
				_goto(State.IDLE)
	queue_redraw()


func _goto(s: State) -> void:
	state = s
	state_time = 0.0


func _decide() -> void:
	var d: String = brain.think()
	if d == "flee":
		_start_flee()
	else:
		_begin(d)


func take_damage(amount: int, from_x: float = NAN) -> void:
	if state == State.FLEE:
		return
	if flee_at > 0.0 and not dead:
		# Prolog: boss tak bisa dikalahkan — HP tidak akan turun di bawah ambang kabur.
		var floor_hp := int(float(max_hp) * flee_at)
		amount = mini(amount, maxi(0, hp - floor_hp))
	super.take_damage(amount, from_x)
	if flee_at > 0.0 and not dead and hp <= int(float(max_hp) * flee_at):
		_start_flee()


func _start_flee() -> void:
	if state == State.FLEE:
		return
	effects.clear()
	invuln = true
	stagger_t = 0.0
	lift = 0.0
	rear = 0.0
	move_active = false
	flee_t = 0.0
	facing = 1
	_goto(State.FLEE)
	fx_ring(global_position + Vector2(0.0, -150.0), 0.8, Color("#ffe9a0"), 380.0)
	shake = 12.0
	_announce("TREE SENTINEL terluka parah, memutar kudanya dan melarikan diri ke timur! Kau belum bisa membunuhnya... kita akan bertemu lagi.")


func _finish_flee() -> void:
	dead = true
	remove_from_group("final_boss")
	defeated.emit()
	queue_free()


func _m(t: float, reach: float, h: float, dmg: int, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"t": t, "k": "melee", "fired": false, "reach": reach, "h": h, "dmg": dmg, "warn": true}
	d.merge(extra)
	return d


func _def(n: String) -> Dictionary:
	var ev: Array = []
	var d: Dictionary = {"style": "overhead", "tele": 0.85, "dur": 0.5, "rec": 0.9, "track": true}
	match n:
		"halberd_overhead":
			d.merge({"style": "overhead", "tele": 0.95, "dur": 0.45, "rec": 1.0})
			ev.append(_m(0.05, 340.0, 270.0, 26, {"shake": 9.0}))
		"halberd_sweep":
			d.merge({"style": "sweep", "tele": 0.8, "dur": 0.45, "rec": 0.9})
			ev.append(_m(0.05, 440.0, 190.0, 22, {"shake": 6.0}))
		"sweep_overhead_combo":
			d.merge({"style": "sweep", "tele": 0.75, "dur": 1.3, "rec": 1.0})
			ev.append(_m(0.05, 430.0, 190.0, 18))
			ev.append(_m(0.85, 340.0, 270.0, 26, {"warn": false, "shake": 10.0, "style": "overhead"}))
		"halberd_thrust":
			d.merge({"style": "thrust", "tele": 0.95, "dur": 0.7, "rec": 1.0})
			ev.append({"t": 0.0, "k": "move", "fired": false, "mode": "lunge", "dist": 230.0, "dur": 0.28})
			ev.append(_m(0.14, 430.0, 130.0, 26, {"shake": 7.0}))
		"gallop_charge":
			d.merge({"style": "thrust", "tele": 1.05, "dur": 1.1, "rec": 1.1, "track": false})
			ev.append({"t": 0.0, "k": "move", "fired": false, "mode": "dash", "dist": 720.0, "dur": 0.8, "contact": 28})
			ev.append(_m(0.85, 360.0, 200.0, 18, {"warn": false}))
		"horse_stomp":
			d.merge({"style": "rear", "tele": 1.0, "dur": 0.6, "rec": 1.0, "track": false})
			ev.append(_m(0.1, 240.0, 120.0, 22, {"ring": true, "shake": 12.0}))
			ev.append({"t": 0.1, "k": "wave", "fired": false, "speed": 480.0, "dist": 380.0, "h": 44.0, "dmg": 12})
	d["ev"] = ev
	return d


func _begin(which: String) -> void:
	attack_name = which
	last_attack = which
	cur = _def(which)
	_face_player()
	style = String(cur["style"])
	tele_len = float(cur["tele"]) * (1.0 - 0.18 * GameState.ai_skill())
	attack_len = float(cur["dur"])
	rec_len = float(cur["rec"])
	move_hit = false
	var ev: Array = cur["ev"]
	for e in ev:
		var ed: Dictionary = e
		if String(ed["k"]) == "melee" and bool(ed.get("warn", false)):
			var reach: float = ed["reach"]
			var h: float = ed["h"]
			var life: float = tele_len + float(ed["t"]) + 0.05
			if bool(ed.get("ring", false)):
				fx_zone(Rect2(global_position.x - reach, GROUND_Y - h, reach * 2.0, h), life)
			else:
				fx_zone(_front(reach, h), life)
	_goto(State.TELEGRAPH)


func _front(reach: float, h: float) -> Rect2:
	var x := global_position.x
	if facing > 0:
		return Rect2(x, GROUND_Y - h, reach, h)
	return Rect2(x - reach, GROUND_Y - h, reach, h)


func _run(_delta: float) -> void:
	var ev: Array = cur["ev"]
	for e in ev:
		var ed: Dictionary = e
		if bool(ed["fired"]) or state_time < float(ed["t"]):
			continue
		ed["fired"] = true
		_fire(ed)
	if move_active:
		var k: float = clampf((state_time - move_t0) / maxf(move_dur, 0.01), 0.0, 1.0)
		var ek: float = k * k * (3.0 - 2.0 * k)
		global_position.x = clampf(lerpf(move_from, move_to, ek), arena_min - 120.0, arena_max + 120.0)
		if move_contact > 0 and not move_hit:
			if hurt_player(Rect2(global_position.x - 150.0, GROUND_Y - 230.0, 300.0, 230.0), move_contact, global_position.x):
				move_hit = true
		if k >= 1.0:
			move_active = false


func _fire(ed: Dictionary) -> void:
	var x := global_position.x
	var f := float(facing)
	match String(ed["k"]):
		"melee":
			var reach: float = ed["reach"]
			var h: float = ed["h"]
			var rect: Rect2
			if bool(ed.get("ring", false)):
				rect = Rect2(x - reach, GROUND_Y - h, reach * 2.0, h)
			else:
				rect = _front(reach, h)
			hurt_player(rect, int(ed["dmg"]), x)
			if ed.has("style"):
				style = String(ed["style"])
			shake = maxf(shake, float(ed.get("shake", 6.0)))
			fx_ring(Vector2(x + f * reach * 0.45, GROUND_Y - h * 0.4), 0.3, Color("#ffe9a0"), minf(reach, 230.0))
		"wave":
			for dd in [-1, 1]:
				fx_wave(x, dd, float(ed["speed"]), float(ed["dist"]), float(ed["h"]), int(ed["dmg"]), "shard")
		"move":
			move_t0 = state_time
			move_dur = float(ed["dur"])
			move_from = x
			move_contact = int(ed.get("contact", 0))
			move_hit = false
			if String(ed["mode"]) == "dash":
				move_to = clampf(x + f * float(ed["dist"]), arena_min - 120.0, arena_max + 120.0)
			else:
				move_to = clampf(x + f * float(ed["dist"]), arena_min, arena_max)
			move_active = true


# ------------------------------------------------------------------ gambar (rig sprite)

const POSES := {
	"rest": [0.3, 0.35],
	"overhead": [[-1.8, -0.9], [0.9, 2.3]],
	"sweep": [[-0.3, -1.4], [0.45, 1.7]],
	"thrust": [[-0.55, 1.0], [0.15, 1.55]],
	"rear": [[-0.8, -0.4], [-0.8, -0.4]],
}


func _pose() -> Array:
	var rest: Array = POSES["rest"]
	var st: Array = POSES.get(style, POSES["overhead"])
	var wind: Array = st[0]
	var hit: Array = st[1]
	var a: Array = rest
	var b: Array = rest
	var k := 0.0
	match state:
		State.TELEGRAPH:
			b = wind
			k = smoothstep(0.0, 1.0, state_time / maxf(tele_len, 0.01))
		State.ATTACK:
			a = wind
			b = hit
			k = clampf(state_time / 0.14, 0.0, 1.0)
		State.RECOVER:
			a = hit
			b = rest
			k = smoothstep(0.0, 1.0, state_time / maxf(rec_len, 0.01))
	var aa: float = lerpf(float(a[0]), float(b[0]), k)
	var sa: float = lerpf(float(a[1]), float(b[1]), k)
	if state == State.IDLE or state == State.INTRO:
		aa += sin(t * 2.0) * 0.04
		sa += sin(t * 2.0 + 0.7) * 0.05
	return [aa, sa]


func _part(part_name: String, pivot: Vector2, pos: Vector2, rot: float, mod: Color = Color.WHITE) -> void:
	var tex: Texture2D = SpriteAnim.tex("res://assets/bosses/%s.png" % part_name)
	var f := float(facing)
	SpriteAnim.draw_part(self, tex, pivot, Vector2(pos.x * f, pos.y - lift) * RIG_S, rot * f, mod, Vector2(f * RIG_S, RIG_S))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.12))
	draw_circle(Vector2.ZERO, 190.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cy := -200.0
	draw_circle(Vector2(0.0, cy), 190.0 + sin(t * 2.4) * 6.0, Color(1.0, 0.85, 0.35, 0.05))
	var T: Dictionary = AD.BOSS2["ts"]
	var bob := sin(walk_t) * (1.2 + movement_blend * 4.0)
	var origin := Vector2(-210.0, -306.0 + bob - rear * 18.0)
	var leg_f: Vector2 = T["leg_f"]
	var leg_b: Vector2 = T["leg_b"]
	var anchor: Vector2 = T["leg_anchor"]
	var stride := 0.06 + movement_blend * 0.55
	var rear_rot := -rear * 0.28
	# kaki sisi jauh, badan kuda, kaki sisi dekat
	_part("ts_leg_b", anchor, origin + leg_b + Vector2(-20.0, 0.0), sin(walk_t) * stride, Color(0.7, 0.7, 0.72))
	_part("ts_leg_f", anchor, origin + leg_f + Vector2(-20.0, 0.0), sin(walk_t + PI) * stride - rear * 0.7, Color(0.7, 0.7, 0.72))
	_part("ts_horse", Vector2.ZERO, origin, rear_rot * 0.5)
	_part("ts_leg_b", anchor, origin + leg_b, sin(walk_t + PI) * stride)
	_part("ts_leg_f", anchor, origin + leg_f, sin(walk_t) * stride - rear * 0.9)
	var saddle_d: Vector2 = T["saddle"]
	var saddle := origin + saddle_d
	var pivk: Vector2 = T["knight_pivot"]
	var pose: Array = _pose()
	var lean := 0.0
	if state == State.TELEGRAPH:
		lean = -0.08
	elif state == State.ATTACK:
		lean = 0.12
	var sway := sin(t * 1.8) * 0.02 + lean + rear_rot
	var sh_d: Vector2 = T["sh_f"]
	var sh: Vector2 = saddle + (sh_d - pivk).rotated(sway)
	var arm_pivot: Vector2 = T["arm_pivot"]
	var hand_d: Vector2 = T["hand"]
	var aa: float = float(pose[0])
	var sa: float = float(pose[1])
	var hand: Vector2 = sh + (hand_d - arm_pivot).rotated(aa)
	_part("ts_knight", pivk, saddle, sway)
	# perisai besar di depan dada
	var shp: Vector2 = T["shield_pivot"]
	_part("ts_shield", shp, saddle + Vector2(40.0, -112.0).rotated(sway), sway * 0.5 - 0.05)
	var hb: Vector2 = T["halberd_pivot"]
	_part("ts_arm", arm_pivot, sh, aa)
	_part("ts_halberd", hb, hand, sa)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == State.TELEGRAPH:
		var ph := 0.5 + 0.5 * sin(t * 12.0)
		draw_arc(Vector2(0.0, cy), 215.0 + ph * 8.0, 0.0, TAU, 56, Color(1.0, 0.85, 0.35, 0.35), 3.0)
	draw_effects()
