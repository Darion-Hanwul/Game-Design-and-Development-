extends "res://scripts/boss_base.gd"
# Stage 5: STARSCOURGE RADAHN — 4 fase, tiap fase punya bilah HP sendiri (HP kembali PENUH saat fase baru).
#  Fase 1 & 2 = Starscourge Radahn menunggang (Maliketh).  Fase 3 & 4 = Radahn berjalan kaki (Promised Consort).
# Moveset mengikuti Elden Ring. Damage dikalibrasi terhadap HP dasar pemain 100 (ER memakai stat pemain):
#  tebasan pedang ~25-45% HP, proyektil ~12-30%, serangan besar (Gravity Dive / Meteor) 40-85%.

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const AD = preload("res://scripts/art_data.gd")

enum State { INTRO, IDLE, TELEGRAPH, ATTACK, RECOVER, PHASE_SHIFT }

const PHASE_HP := [1800, 2000, 2200, 2400]
const DMG_SCALE := [1.0, 1.05, 1.10, 1.18]
const RIG_S := 0.8   # skala gambar rig

var state: State = State.INTRO
var state_time := 0.0
var phase := 1
var dismounted := false
var attack_name := ""
var last_attack := ""
var cur: Dictionary = {}
var tele_len := 0.7
var attack_len := 0.5
var rec_len := 0.8
var style := "overhead"
var forced_next := ""
var lift := 0.0
var vis_alpha := 1.0
var move_active := false
var move_t0 := 0.0
var move_dur := 0.5
var move_from := 0.0
var move_to := 0.0
var move_contact := 0
var move_hit := false
var jump_height := 0.0
var pull_timer := 0.0
var pull_force := 0.0
var rock_timer := 0.0
var charmed := false
var meteor_cd := 0.0
var meteor_rain_used_at := -999.0
var mi_target_x := 0.0
var mi_locked := false
var walk_t := 0.0
var movement_blend := 0.0
var previous_x := 0.0
var spin_t := 0.0
var swing_phase := 0.0
var swings := 1
var shift_guard := 0.0     # pengaman: lama phase_pending (detik nyata)
var hidden_guard := 0.0    # pengaman: lama boss tak bisa disentuh
const PHASE_SHIFT_LEN := 1.2    # jeda transisi fase (HP sudah penuh; hanya sebentar kebal)
const HIDDEN_MAX := 7.0         # batas maksimum boss "menghilang" sebelum dipaksa muncul


func _ready() -> void:
    super._ready()
    previous_x = global_position.x
    setup_phases(PHASE_HP)
    boss_title = "STARSCOURGE RADAHN"
    boss_sub = "Fase 1/4 — Sang Singa Merah menunggangi Maliketh"
    bar_color = Color("#d7a75b")
    hurtbox = Rect2(-185.0, -380.0, 370.0, 380.0)
    invuln = true
    _announce("STARSCOURGE RADAHN — sang penghancur bintang datang bersama Maliketh!")


func _dm(base: int) -> int:
    var m: float = float(DMG_SCALE[clampi(phase - 1, 0, 3)])
    return int(round(float(base) * m))


# ------------------------------------------------------------------ loop utama

func _interrupt() -> void:
    if state == State.TELEGRAPH or state == State.ATTACK or state == State.RECOVER:
        lift = 0.0
        move_active = false
        vis_alpha = 1.0
        modulate.a = 1.0
        untargetable = false
        pull_timer = 0.0
        _set_state(State.IDLE)

func _process(delta: float) -> void:
    super._process(delta)
    if dead:
        return
    _immunity_watchdog(delta)
    if _stagger_tick(delta):
        queue_redraw()
        return
    state_time += delta
    meteor_cd = maxf(0.0, meteor_cd - delta)
    rock_timer = maxf(0.0, rock_timer - delta)
    pull_timer = maxf(0.0, pull_timer - delta)
    var spd: float = absf(global_position.x - previous_x) / maxf(delta, 0.0001)
    previous_x = global_position.x
    movement_blend = move_toward(movement_blend, clampf(spd / 400.0, 0.0, 1.0), delta * 4.0)
    walk_t += delta * (3.0 + movement_blend * 9.0)
    if pull_timer > 0.0 and is_instance_valid(player) and not player.dead:
        var dir: float = signf(global_position.x - player.global_position.x)
        player.velocity.x = move_toward(player.velocity.x, dir * pull_force, 1500.0 * delta)
    match state:
        State.INTRO:
            if state_time >= 2.7:
                invuln = false
                _set_state(State.IDLE)
        State.IDLE:
            _face_player()
            _approach(delta)
            var gap: float = maxf(0.32, 0.95 - float(phase) * 0.14)
            if state_time >= gap:
                _begin_attack(_choose_attack())
        State.TELEGRAPH:
            if attack_name == "meteor_impact" or attack_name == "consort_meteor_rain":
                pass
            elif cur.get("track", false) and is_instance_valid(player):
                _face_player()
            if state_time >= tele_len:
                _set_state(State.ATTACK)
        State.ATTACK:
            _run_attack(delta)
            if state_time >= attack_len:
                lift = 0.0
                move_active = false
                _set_state(State.RECOVER)
        State.RECOVER:
            lift = move_toward(lift, 0.0, delta * 900.0)
            if state_time >= rec_len:
                vis_alpha = 1.0
                modulate.a = 1.0
                _set_state(State.IDLE)
        State.PHASE_SHIFT:
            if state_time > PHASE_SHIFT_LEN:
                _finish_phase_shift()
    queue_redraw()


func _set_state(next: State) -> void:
    state = next
    state_time = 0.0
    # Keluar dari serangan: boss PASTI terlihat dan bisa dilukai lagi (anti "tersangkut kebal").
    if next == State.IDLE or next == State.RECOVER:
        untargetable = false
        vis_alpha = 1.0
        modulate.a = 1.0


# Pengaman anti-kebal: apa pun yang terjadi, HP boss tidak boleh terkunci selamanya.
func _immunity_watchdog(delta: float) -> void:
    if phase_pending:
        shift_guard += delta
        if shift_guard > PHASE_SHIFT_LEN + 0.6:
            _finish_phase_shift()
    else:
        shift_guard = 0.0
    if untargetable:
        hidden_guard += delta
        if hidden_guard > HIDDEN_MAX:
            _reveal()
    else:
        hidden_guard = 0.0
    if invuln and state != State.INTRO:
        invuln = false   # `invuln` hanya dipakai pada intro


func _reveal() -> void:
    untargetable = false
    vis_alpha = 1.0
    modulate.a = 1.0
    hidden_guard = 0.0
    if state == State.ATTACK or state == State.TELEGRAPH:
        _set_state(State.RECOVER)


func _finish_phase_shift() -> void:
    phase_pending = false
    invuln = false
    untargetable = false
    shift_guard = 0.0
    stagger_t = 0.0
    rotation = 0.0
    vis_alpha = 1.0
    modulate.a = 1.0
    if phase == 2:
        forced_next = "meteor_impact"
    elif phase == 3:
        forced_next = "spinning_gravity_bomb"
    elif phase == 4:
        forced_next = "light_of_miquella"
    _set_state(State.IDLE)


func _approach(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var dx: float = player.global_position.x - global_position.x
    var want := 240.0 if not dismounted else 190.0
    if absf(dx) > want:
        var sp := 250.0 if not dismounted else 175.0
        global_position.x += signf(dx) * sp * delta
        clamp_x()


# ------------------------------------------------------------------ transisi fase (HP PENUH)

func _on_phase_changed(new_phase: int) -> void:
    phase = new_phase
    effects.clear()
    move_active = false
    lift = 0.0
    vis_alpha = 1.0
    modulate.a = 1.0
    untargetable = false
    invuln = false
    shift_guard = 0.0
    shake = 20.0
    flash = 0.6
    _set_state(State.PHASE_SHIFT)
    if phase == 2:
        boss_sub = "Fase 2/4 — Meteor Bintang, Maliketh Terbebas"
        bar_color = Color("#ff9b55")
        _announce("FASE 2 — HP RADAHN KEMBALI PENUH! Ia melompat ke langit memanggil METEOR — serang saat ia mendarat!")
    elif phase == 3:
        dismounted = true
        boss_sub = "Fase 3/4 — Promised Consort Radahn"
        bar_color = Color("#e45b48")
        hurtbox = Rect2(-105.0, -300.0, 210.0, 300.0)
        global_position.x = clampf(global_position.x, arena_min + 80.0, arena_max - 80.0)
        _announce("FASE 3 — HP KEMBALI PENUH! Maliketh tumbang, Radahn bangkit sebagai Promised Consort!")
    else:
        boss_sub = "Fase 4/4 — Cahaya Miquella"
        bar_color = Color("#f0d27a")
        _announce("FASE 4 — HP KEMBALI PENUH! Miquella menurunkan cahaya ilahi!")
    fx_ring(global_position + Vector2(0, -150), 1.2, Color("#ffbd70") if phase < 4 else Color("#fff0b0"), 480.0)


# ------------------------------------------------------------------ pemilihan serangan

func _choose_attack() -> String:
    if forced_next != "":
        var f := forced_next
        forced_next = ""
        return f
    var dist := 500.0
    if is_instance_valid(player):
        dist = absf(player.global_position.x - global_position.x)
    var pool: Array = []
    if phase <= 2:
        if dist < 260.0:
            pool = ["double_blade_slash", "upwards_slash", "slam_sweep_combo", "quick_swings", "gravity_stomp", "cross_slash", "cragblade"]
        elif dist < 560.0:
            pool = ["cross_slash", "slam_sweep_combo", "gravity_stomp", "jumping_slam", "collapsing_stars", "starcaller_cry", "cragblade", "upwards_slash", "double_blade_slash"]
        else:
            pool = ["jumping_slam", "gravity_dive", "collapsing_stars", "starcaller_cry"]
        if phase == 1:
            if dist >= 330.0:
                pool.append_array(["radahns_rain", "gravity_arrow", "scattershot", "radahns_rain", "scattershot"])
        else:
            pool.append_array(["levitating_meteors", "spinning_attack"])
            if dist >= 330.0:
                pool.append_array(["levitating_meteors", "spinning_attack", "gravity_dive"])
    else:
        if dist < 260.0:
            pool = ["six_slash_combo", "slash_swing_combo", "hit_combo", "bloodflame_slash", "cross_slash_wave", "double_slash_uppercut"]
        elif dist < 560.0:
            pool = ["somersault_slam", "cross_slash_wave", "gravity_meteor", "starcaller_cry", "six_slash_combo", "double_slash_uppercut"]
        else:
            pool = ["spinning_gravity_bomb", "gravity_meteor", "starcaller_cry", "somersault_slam"]
        if phase == 4:
            pool.append_array(["promised_consort", "lightspeed_slash", "lightspeed_dash", "ring_of_light", "lightspeed_side_dash", "light_of_miquella", "miquellas_grab"])
            if float(hp) / float(max_hp) < 0.25 and meteor_cd <= 0.0:
                meteor_cd = 60.0
                return "consort_meteor_rain"
    pool.shuffle()
    for c in pool:
        if String(c) != last_attack:
            return String(c)
    return String(pool[0])


# ------------------------------------------------------------------ definisi serangan (timeline kejadian)

func _e(t: float, k: String, extra: Dictionary = {}) -> Dictionary:
    var d: Dictionary = {"t": t, "k": k, "fired": false}
    d.merge(extra)
    return d


func _melee(t: float, reach: float, h: float, dmg: int, extra: Dictionary = {}) -> Dictionary:
    var d: Dictionary = {"reach": reach, "h": h, "dmg": dmg, "warn": true}
    d.merge(extra)
    return _e(t, "melee", d)


func _def(n: String) -> Dictionary:
    var ev: Array = []
    var d: Dictionary = {"style": "overhead", "tele": 0.75, "dur": 0.6, "rec": 0.8, "track": true, "swings": 1}
    match n:
        # ---------------- Starscourge Radahn (fase 1 & 2)
        "radahns_rain":
            d.merge({"style": "raise", "tele": 0.85, "dur": 1.9, "rec": 1.0, "track": false})
            ev.append(_e(0.1, "spikes", {"mode": "line", "n": 8, "warn": 0.7, "step": 0.17, "dmg": _dm(14), "h": 420.0, "w": 40.0, "sty": "arrow"}))
        "gravity_arrow":
            d.merge({"style": "raise", "tele": 0.7, "dur": 0.5, "rec": 1.1})
            ev.append(_e(0.05, "proj", {"mode": "grav_arrow", "dmg": _dm(30)}))
        "scattershot":
            d.merge({"style": "raise", "tele": 0.6, "dur": 0.5, "rec": 0.95})
            ev.append(_e(0.05, "proj", {"mode": "fan", "n": 7, "dmg": _dm(12)}))
        "double_blade_slash":
            d.merge({"style": "sweep", "tele": 0.7, "dur": 0.45, "rec": 0.85, "swings": 2})
            ev.append(_melee(0.0, 400.0, 210.0, _dm(26)))
            ev.append(_melee(0.2, 400.0, 210.0, _dm(24), {"warn": false}))
        "upwards_slash":
            d.merge({"style": "sweep", "tele": 0.9, "dur": 0.4, "rec": 0.9})
            ev.append(_melee(0.05, 360.0, 280.0, _dm(34), {"launch": true}))
        "cross_slash":
            d.merge({"style": "cross", "tele": 0.75, "dur": 1.2, "rec": 0.9, "swings": 2})
            ev.append(_melee(0.0, 380.0, 220.0, _dm(28)))
            ev.append(_e(0.45, "move", {"mode": "lunge", "dist": 170.0, "dur": 0.25}))
            ev.append(_melee(0.8, 300.0, 200.0, _dm(36), {"ring": true, "shake": 12.0, "warn": false}))
        "slam_sweep_combo":
            d.merge({"style": "slam", "tele": 0.7, "dur": 1.7, "rec": 1.0, "swings": 4})
            for i in range(3):
                ev.append(_melee(float(i) * 0.42, 310.0, 240.0, _dm(22), {"shake": 7.0, "warn": i == 0}))
            ev.append(_melee(1.35, 470.0, 210.0, _dm(34), {"warn": false}))
        "quick_swings":
            d.merge({"style": "sweep", "tele": 0.6, "dur": 1.3, "rec": 0.95, "swings": 5})
            for i in range(4):
                ev.append(_melee(float(i) * 0.22, 340.0, 220.0, _dm(14), {"warn": i == 0}))
            ev.append(_melee(1.0, 290.0, 220.0, _dm(26), {"ring": true, "warn": false, "shake": 8.0}))
        "gravity_stomp":
            d.merge({"style": "slam", "tele": 0.85, "dur": 0.9, "rec": 0.9, "swings": 2})
            ev.append(_melee(0.0, 300.0, 130.0, _dm(30), {"ring": true, "shake": 11.0}))
            ev.append(_e(0.0, "wave", {"dir": "both", "speed": 520.0, "dist": 400.0, "h": 50.0, "dmg": _dm(14), "sty": "gravity"}))
            ev.append(_melee(0.6, 390.0, 220.0, _dm(28), {"warn": false}))
        "cragblade":
            d.merge({"style": "slam", "tele": 0.95, "dur": 0.8, "rec": 1.0})
            ev.append(_melee(0.1, 340.0, 320.0, _dm(38), {"ring": true, "shake": 14.0}))
            ev.append(_e(0.1, "pull", {"dur": 0.0, "force": 0.0}))
            ev.append(_e(0.15, "crag", {}))
        "starcaller_cry":
            d.merge({"style": "raise", "tele": 0.7, "dur": 2.3, "rec": 1.0, "track": false})
            ev.append(_e(0.3, "pull", {"dur": 1.2, "force": 360.0}))
            ev.append(_e(0.3, "ring_fx", {"r": 560.0, "col": Color("#b98cff")}))
            ev.append(_e(1.6, "spikes", {"mode": "outward", "n": 6, "gap": 105.0, "warn": 0.5, "step": 0.1, "dmg": _dm(30), "h": 300.0, "w": 70.0, "sty": "gravity"}))
        "collapsing_stars":
            d.merge({"style": "slam", "tele": 0.8, "dur": 0.8, "rec": 1.1})
            ev.append(_e(0.15, "proj", {"mode": "stars", "n": 5, "dmg": _dm(24)}))
        "jumping_slam":
            d.merge({"style": "slam", "tele": 0.9, "dur": 1.2, "rec": 1.0})
            ev.append(_e(0.0, "move", {"mode": "jump", "dur": 0.75, "height": 230.0}))
            ev.append(_melee(0.78, 250.0, 240.0, _dm(44), {"ring": true, "shake": 16.0, "warn": false}))
        "gravity_dive":
            d.merge({"style": "slam", "tele": 0.95, "dur": 1.4, "rec": 1.0})
            ev.append(_e(0.0, "move", {"mode": "jump", "dur": 0.95, "height": 380.0}))
            ev.append(_melee(0.98, 270.0, 260.0, _dm(40), {"ring": true, "shake": 18.0, "warn": false}))
            ev.append(_e(0.98, "wave", {"dir": "both", "speed": 560.0, "dist": 600.0, "h": 70.0, "dmg": _dm(24), "sty": "gravity"}))
        "meteor_impact":
            d.merge({"style": "slam", "tele": 0.9, "dur": 6.2, "rec": 1.2, "track": false})
            ev.append(_melee(0.1, 300.0, 200.0, _dm(24), {"ring": true, "warn": false, "shake": 10.0}))
            ev.append(_e(0.55, "vanish", {}))
            ev.append(_e(1.0, "mi_track", {"until": 4.2}))
            ev.append(_e(4.2, "mi_lock", {}))
            ev.append(_e(5.0, "mi_hit", {"dmg": 85}))
        "levitating_meteors":
            d.merge({"style": "slam", "tele": 0.85, "dur": 2.4, "rec": 1.0, "track": false})
            ev.append(_e(0.2, "proj", {"mode": "meteors", "n": 4, "dmg": _dm(30)}))
        "spinning_attack":
            d.merge({"style": "spin", "tele": 0.75, "dur": 2.0, "rec": 1.0, "track": false})
            ev.append(_e(0.1, "move", {"mode": "dash", "dist": 520.0, "dur": 0.5, "contact": _dm(32)}))
            ev.append(_e(1.0, "move", {"mode": "dash", "dist": 520.0, "dur": 0.5, "contact": _dm(32), "reverse": true}))
        # ---------------- Promised Consort Radahn (fase 3 & 4)
        "spinning_gravity_bomb":
            d.merge({"style": "spin", "tele": 0.7, "dur": 1.2, "rec": 1.0, "track": false})
            ev.append(_e(0.0, "move", {"mode": "dash", "dist": 640.0, "dur": 0.7, "contact": _dm(30), "to_player": true}))
            ev.append(_melee(0.75, 330.0, 300.0, _dm(36), {"ring": true, "warn": false, "shake": 16.0}))
        "six_slash_combo":
            d.merge({"style": "overhead", "tele": 0.6, "dur": 2.1, "rec": 0.9, "swings": 5})
            ev.append(_melee(0.0, 230.0, 130.0, _dm(20), {"ring": true, "shake": 6.0}))
            ev.append(_melee(0.35, 360.0, 240.0, _dm(26), {"warn": false}))
            ev.append(_melee(0.75, 400.0, 200.0, _dm(22), {"warn": false}))
            ev.append(_melee(0.95, 400.0, 200.0, _dm(22), {"warn": false}))
            ev.append(_melee(1.6, 340.0, 250.0, _dm(34), {"warn": false, "shake": 10.0}))
            ev.append(_melee(1.7, 280.0, 140.0, _dm(30), {"ring": true, "warn": false}))
        "slash_swing_combo":
            d.merge({"style": "sweep", "tele": 0.6, "dur": 2.3, "rec": 0.9, "swings": 8})
            ev.append(_melee(0.0, 380.0, 210.0, _dm(20)))
            ev.append(_melee(0.3, 380.0, 210.0, _dm(20), {"warn": false}))
            ev.append(_melee(0.7, 300.0, 220.0, _dm(22), {"ring": true, "warn": false}))
            ev.append(_melee(1.0, 390.0, 210.0, _dm(16), {"warn": false}))
            ev.append(_melee(1.15, 390.0, 210.0, _dm(16), {"warn": false}))
            ev.append(_melee(1.6, 390.0, 210.0, _dm(24), {"warn": false}))
            ev.append(_e(1.85, "move", {"mode": "lunge", "dist": 190.0, "dur": 0.2}))
            ev.append(_melee(2.0, 430.0, 160.0, _dm(30), {"warn": false}))
        "cross_slash_wave":
            d.merge({"style": "cross", "tele": 0.7, "dur": 1.5, "rec": 0.9, "swings": 3})
            ev.append(_melee(0.0, 360.0, 210.0, _dm(18)))
            ev.append(_melee(0.2, 360.0, 210.0, _dm(18), {"warn": false}))
            ev.append(_melee(1.0, 420.0, 240.0, _dm(36), {"warn": false, "shake": 12.0}))
            ev.append(_e(1.0, "wave", {"dir": "f", "speed": 640.0, "dist": 700.0, "h": 90.0, "dmg": _dm(24), "sty": "rift"}))
        "hit_combo":
            d.merge({"style": "overhead", "tele": 0.55, "dur": 1.5, "rec": 0.85, "swings": 5})
            ev.append(_melee(0.0, 360.0, 240.0, _dm(26)))
            ev.append(_melee(0.55, 380.0, 210.0, _dm(16), {"warn": false}))
            ev.append(_melee(0.7, 380.0, 210.0, _dm(16), {"warn": false}))
            ev.append(_melee(1.1, 380.0, 210.0, _dm(14), {"warn": false}))
            ev.append(_melee(1.25, 380.0, 210.0, _dm(14), {"warn": false}))
        "double_slash_uppercut":
            d.merge({"style": "sweep", "tele": 0.75, "dur": 1.5, "rec": 1.0, "swings": 3})
            ev.append(_melee(0.0, 400.0, 230.0, _dm(26), {"launch": true}))
            ev.append(_melee(1.1, 380.0, 280.0, _dm(38), {"warn": false, "shake": 13.0}))
        "somersault_slam":
            d.merge({"style": "slam", "tele": 0.7, "dur": 1.0, "rec": 1.0})
            ev.append(_e(0.0, "move", {"mode": "jump", "dur": 0.65, "height": 170.0}))
            ev.append(_melee(0.68, 280.0, 220.0, _dm(40), {"ring": true, "warn": false, "shake": 15.0}))
        "bloodflame_slash":
            d.merge({"style": "sweep", "tele": 0.6, "dur": 1.5, "rec": 0.9})
            ev.append(_melee(0.0, 280.0, 200.0, _dm(24)))
            ev.append(_e(0.1, "spikes", {"mode": "front", "n": 3, "gap": 90.0, "warn": 0.9, "step": 0.0, "dmg": _dm(22), "h": 200.0, "w": 90.0, "sty": "blood"}))
        "gravity_meteor":
            d.merge({"style": "slam", "tele": 0.8, "dur": 2.6, "rec": 1.0, "track": false})
            ev.append(_melee(0.1, 300.0, 200.0, _dm(18), {"ring": true, "warn": false}))
            ev.append(_e(0.5, "proj", {"mode": "meteors", "n": 5, "dmg": _dm(30)}))
        "promised_consort":
            d.merge({"style": "raise", "tele": 0.85, "dur": 2.4, "rec": 1.0, "swings": 5})
            ev.append(_melee(0.0, 380.0, 220.0, _dm(24)))
            ev.append(_melee(0.35, 380.0, 220.0, _dm(24), {"warn": false}))
            ev.append(_melee(0.8, 300.0, 220.0, _dm(28), {"ring": true, "warn": false}))
            ev.append(_e(1.2, "move", {"mode": "jump", "dur": 0.6, "height": 200.0}))
            ev.append(_melee(1.85, 330.0, 260.0, _dm(38), {"ring": true, "warn": false, "shake": 16.0}))
            ev.append(_e(1.85, "spikes", {"mode": "outward", "n": 5, "gap": 110.0, "warn": 0.25, "step": 0.07, "dmg": _dm(26), "h": 340.0, "w": 80.0, "sty": "light"}))
            ev.append(_e(1.9, "wave", {"dir": "both", "speed": 560.0, "dist": 700.0, "h": 80.0, "dmg": _dm(28), "sty": "light"}))
        "lightspeed_slash":
            d.merge({"style": "slam", "tele": 0.8, "dur": 2.0, "rec": 1.0, "track": false})
            ev.append(_e(0.2, "spikes", {"mode": "at_player", "n": 3, "gap": 150.0, "warn": 0.5, "step": 0.3, "dmg": _dm(30), "h": 380.0, "w": 90.0, "sty": "light"}))
            ev.append(_e(1.2, "move", {"mode": "jump", "dur": 0.5, "height": 260.0}))
            ev.append(_melee(1.75, 280.0, 260.0, _dm(40), {"ring": true, "warn": false, "shake": 15.0}))
        "lightspeed_dash":
            d.merge({"style": "sweep", "tele": 0.8, "dur": 1.8, "rec": 1.0, "track": false})
            ev.append(_e(0.1, "move", {"mode": "dash", "dist": 560.0, "dur": 0.3, "contact": _dm(30), "to_player": true}))
            ev.append(_e(0.6, "move", {"mode": "dash", "dist": 560.0, "dur": 0.3, "contact": _dm(30), "to_player": true}))
            ev.append(_e(1.1, "move", {"mode": "dash", "dist": 560.0, "dur": 0.3, "contact": _dm(30), "to_player": true}))
        "ring_of_light":
            d.merge({"style": "cross", "tele": 0.95, "dur": 1.2, "rec": 1.1, "track": false})
            ev.append(_melee(0.1, 330.0, 240.0, _dm(34), {"ring": true, "shake": 14.0}))
            ev.append(_e(0.1, "wave", {"dir": "both", "speed": 520.0, "dist": 850.0, "h": 80.0, "dmg": _dm(30), "sty": "light"}))
            ev.append(_e(0.1, "ring_fx", {"r": 800.0, "col": Color("#fff0b0")}))
        "lightspeed_side_dash":
            d.merge({"style": "sweep", "tele": 0.7, "dur": 1.5, "rec": 1.0, "track": false})
            ev.append(_e(0.0, "move", {"mode": "dash", "dist": 300.0, "dur": 0.2, "contact": 0, "reverse": true}))
            ev.append(_e(0.5, "move", {"mode": "dash", "dist": 600.0, "dur": 0.3, "contact": _dm(24), "to_player": true}))
            ev.append(_e(0.95, "spikes", {"mode": "at_player", "n": 1, "gap": 0.0, "warn": 0.3, "step": 0.0, "dmg": _dm(22), "h": 340.0, "w": 90.0, "sty": "light"}))
        "light_of_miquella":
            d.merge({"style": "raise", "tele": 1.0, "dur": 2.6, "rec": 1.0, "track": false})
            ev.append(_e(0.2, "spikes", {"mode": "at_player", "n": 1, "gap": 0.0, "warn": 1.4, "step": 0.0, "dmg": _dm(44), "h": 460.0, "w": 190.0, "sty": "light"}))
            ev.append(_e(1.8, "spikes", {"mode": "around_player", "n": 4, "gap": 150.0, "warn": 0.4, "step": 0.1, "dmg": _dm(24), "h": 320.0, "w": 60.0, "sty": "light"}))
        "miquellas_grab":
            d.merge({"style": "slam", "tele": 0.9, "dur": 1.2, "rec": 1.1})
            ev.append(_e(0.0, "move", {"mode": "jump", "dur": 0.6, "height": 190.0}))
            ev.append(_e(0.62, "grab", {}))
        "consort_meteor_rain":
            d.merge({"style": "slam", "tele": 1.0, "dur": 6.0, "rec": 1.6, "track": false})
            ev.append(_e(0.1, "vanish", {}))
            ev.append(_e(3.2, "rain", {"n": 14}))
            ev.append(_e(5.4, "mi_hit", {"dmg": 70, "center": true}))
    d["ev"] = ev
    return d


func _begin_attack(which: String) -> void:
    attack_name = which
    last_attack = which
    cur = _def(which)
    _face_player()
    style = String(cur["style"])
    tele_len = float(cur["tele"])
    attack_len = float(cur["dur"])
    rec_len = float(cur["rec"])
    swings = int(cur["swings"])
    mi_locked = false
    move_hit = false
    # zona peringatan merah untuk tiap serangan jarak dekat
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
                fx_zone(_front_rect(reach, h, 0.0), life)
    _set_state(State.TELEGRAPH)


func _front_rect(reach: float, h: float, back: float) -> Rect2:
    var x := global_position.x
    if facing > 0:
        return Rect2(x - back, GROUND_Y - h, reach + back, h)
    return Rect2(x - reach, GROUND_Y - h, reach + back, h)


# ------------------------------------------------------------------ eksekusi serangan

func _run_attack(delta: float) -> void:
    var ev: Array = cur["ev"]
    swing_phase = fposmod(state_time * float(swings) / maxf(attack_len, 0.01), 1.0)
    if style == "spin":
        spin_t += delta * 22.0
    for e in ev:
        var ed: Dictionary = e
        if bool(ed["fired"]) or state_time < float(ed["t"]):
            continue
        ed["fired"] = true
        _fire(ed)
    if move_active:
        var k: float = clampf((state_time - move_t0) / maxf(move_dur, 0.01), 0.0, 1.0)
        var ek: float = k * k * (3.0 - 2.0 * k)
        global_position.x = clampf(lerpf(move_from, move_to, ek), arena_min - 80.0, arena_max + 80.0)
        if jump_height > 0.0:
            lift = sin(k * PI) * jump_height
        if move_contact > 0 and not move_hit:
            var r := Rect2(global_position.x - 130.0, GROUND_Y - 260.0, 260.0, 260.0)
            if hurt_player(r, move_contact, global_position.x):
                move_hit = true
        if k >= 1.0:
            move_active = false
            lift = 0.0
    if attack_name == "meteor_impact":
        _meteor_tracking()


func _fire(ed: Dictionary) -> void:
    var x := global_position.x
    var f := float(facing)
    var px: float = player.global_position.x if is_instance_valid(player) else x
    var kind: String = ed["k"]
    match kind:
        "melee":
            var reach: float = ed["reach"]
            var h: float = ed["h"]
            var dmg: int = int(ed["dmg"])
            if rock_timer > 0.0:
                dmg = int(float(dmg) * 1.25)
            var rect: Rect2
            if bool(ed.get("ring", false)):
                rect = Rect2(x - reach, GROUND_Y - h, reach * 2.0, h)
            else:
                rect = _front_rect(reach, h, 0.0)
            if hurt_player(rect, dmg, x) and bool(ed.get("launch", false)) and is_instance_valid(player):
                player.velocity.y = -470.0
            shake = maxf(shake, float(ed.get("shake", 6.0)))
            fx_ring(Vector2(x + f * reach * 0.4, GROUND_Y - h * 0.4), 0.3, Color("#ffe0a0") if phase < 4 else Color("#fff0b0"), minf(reach, 260.0))
            if phase == 4 and reach > 250.0 and not bool(ed.get("ring", false)):
                fx_spike(clampf(x + f * reach * 0.8, arena_min - 100.0, arena_max + 100.0), 0.12, 0.35, 260.0, 60.0, _dm(10), "light")
        "wave":
            var dir_s: String = ed["dir"]
            var dirs: Array = []
            if dir_s == "both":
                dirs = [-1, 1]
            elif dir_s == "f":
                dirs = [facing]
            else:
                dirs = [-facing]
            for dd in dirs:
                fx_wave(x, int(dd), float(ed["speed"]), float(ed["dist"]), float(ed["h"]), int(ed["dmg"]), String(ed["sty"]))
        "spikes":
            _spawn_spikes(ed, x, px)
        "proj":
            _spawn_proj(ed, x, px)
        "pull":
            pull_timer = float(ed["dur"])
            pull_force = float(ed["force"])
        "ring_fx":
            fx_ring(Vector2(x, GROUND_Y - 100.0), 0.9, ed["col"], float(ed["r"]))
        "crag":
            rock_timer = 12.0
            _announce("CRAGBLADE — pedang berlapis batu menimbulkan damage tambahan!")
        "move":
            _start_move(ed, x, px)
        "vanish":
            vis_alpha = 0.0
            modulate.a = 0.0
            untargetable = true
            fx_ring(Vector2(x, GROUND_Y - 200.0), 0.6, Color("#ffb070"), 300.0)
            shake = 10.0
        "mi_track":
            mi_locked = false
        "mi_lock":
            mi_locked = true
        "mi_hit":
            _meteor_hit(ed, x)
        "rain":
            _meteor_rain(int(ed["n"]))
        "grab":
            _do_grab(x)


func _spawn_spikes(ed: Dictionary, x: float, px: float) -> void:
    var mode: String = ed["mode"]
    var n: int = int(ed["n"])
    var warn: float = ed["warn"]
    var step: float = ed["step"]
    var dmg: int = ed["dmg"]
    var h: float = ed["h"]
    var w: float = ed["w"]
    var sty: String = ed["sty"]
    var f := float(facing)
    var gap: float = float(ed.get("gap", 100.0))
    for i in range(n):
        var sx: float = x
        match mode:
            "line":
                sx = x + (px - x) * float(i + 1) / float(n)
            "outward":
                sx = x + f * (gap * float(i + 1))
                fx_spike(clampf(x - f * (gap * float(i + 1)), arena_min - 100.0, arena_max + 100.0), float(i) * step, warn, h, w, dmg, sty)
            "front":
                sx = x + f * (gap * float(i + 1))
            "around_player":
                sx = px + (float(i) - float(n - 1) * 0.5) * gap
            "at_player":
                sx = px + (float(i) - float(n - 1) * 0.5) * gap
                if mode == "at_player" and n > 1:
                    sx = px + float(i) * gap * (1.0 if i % 2 == 0 else -1.0) * 0.5
        fx_spike(clampf(sx, arena_min - 100.0, arena_max + 100.0), float(i) * step, warn, h, w, dmg, sty)


func _spawn_proj(ed: Dictionary, x: float, _px: float) -> void:
    var mode: String = ed["mode"]
    var dmg: int = ed["dmg"]
    var f := float(facing)
    var hand := global_position + Vector2(f * 130.0, -250.0 if not dismounted else -200.0)
    match mode:
        "grav_arrow":
            fx_proj(hand, Vector2(f * 440.0, -30.0), dmg, 3.0, "grav", 13.0, 520.0, 0.0, 0.0, false)
        "fan":
            var n: int = int(ed["n"])
            for i in range(n):
                var a: float = deg_to_rad((float(i) - float(n - 1) * 0.5) * 7.5)
                var v := Vector2(f * cos(a), sin(a) + 0.05) * 640.0
                fx_proj(hand, v, dmg, 1.8, "arrow", 9.0, 0.0, 0.0, 0.0, false)
        "stars":
            var n2: int = int(ed["n"])
            for i in range(n2):
                var off := Vector2(f * (90.0 + float(i) * 30.0), -60.0 - float(i % 3) * 40.0)
                fx_proj(global_position + off, Vector2(f * 160.0, -40.0), dmg, 5.5, "star", 15.0, 330.0, 0.2 + float(i) * 0.25, 520.0, false)
        "meteors":
            var n3: int = int(ed["n"])
            for i in range(n3):
                var ang: float = TAU * float(i) / float(n3) - PI * 0.5
                var anchor := Vector2(cos(ang) * 150.0, -230.0 + sin(ang) * 90.0)
                fx_proj(global_position + anchor, Vector2(0.0, 560.0), dmg, 5.0, "meteor", 22.0, 0.0, 1.0 + float(i) * 0.45, 0.0, true, anchor)


func _start_move(ed: Dictionary, x: float, px: float) -> void:
    var mode: String = ed["mode"]
    move_t0 = state_time
    move_dur = float(ed["dur"])
    move_from = x
    move_contact = int(ed.get("contact", 0))
    move_hit = false
    jump_height = 0.0
    var f := float(facing)
    match mode:
        "jump":
            move_to = clampf(px, arena_min, arena_max)
            jump_height = float(ed["height"])
        "dash":
            var dist: float = ed["dist"]
            var dir := f
            if bool(ed.get("reverse", false)):
                dir = -f
            if bool(ed.get("to_player", false)):
                move_to = clampf(px + signf(px - x) * 140.0, arena_min - 60.0, arena_max + 60.0)
            else:
                move_to = clampf(x + dir * dist, arena_min - 60.0, arena_max + 60.0)
        _:
            move_to = clampf(x + f * float(ed["dist"]), arena_min, arena_max)
    move_active = true


# ---- Meteor Impact: ia lenyap, penanda merah mengikuti pemain lalu terkunci, lalu menghantam
func _meteor_tracking() -> void:
    if vis_alpha > 0.5 or not is_instance_valid(player):
        return
    if not mi_locked:
        mi_target_x = clampf(player.global_position.x, arena_min - 200.0, arena_max + 200.0)
    # penanda bahaya di tanah
    effects = effects.filter(func(e): return String(e["kind"]) != "zone" or float(e["t"]) < 0.0)
    fx_zone(Rect2(mi_target_x - 300.0, GROUND_Y - 30.0, 600.0, 30.0), 0.1)


func _meteor_hit(ed: Dictionary, x: float) -> void:
    var tx: float = mi_target_x if not bool(ed.get("center", false)) else (arena_min + arena_max) * 0.5
    global_position.x = clampf(tx, arena_min, arena_max)
    vis_alpha = 1.0
    modulate.a = 1.0
    invuln = false
    untargetable = false
    shake = 26.0
    flash = 0.3
    var cx: float = global_position.x
    if is_instance_valid(player) and absf(player.global_position.x - cx) < 320.0:
        hurt_player(Rect2(cx - 320.0, GROUND_Y - 360.0, 640.0, 360.0), int(ed["dmg"]), cx)
    fx_ring(Vector2(cx, GROUND_Y), 0.9, Color("#ff8a3a"), 420.0)
    fx_ring(Vector2(cx, GROUND_Y), 0.6, Color("#ffe0a0"), 260.0)
    for d in [-1, 1]:
        fx_wave(cx, d, 600.0, 720.0, 90.0, _dm(30), "gravity")


func _meteor_rain(n: int) -> void:
    for i in range(n):
        var rx: float = randf_range(arena_min - 150.0, arena_max + 150.0)
        fx_spike(rx, float(i) * 0.16, 0.9, 420.0, 80.0, _dm(36), "shard")
    shake = 12.0


func _do_grab(x: float) -> void:
    if not is_instance_valid(player) or player.dead:
        return
    var r := Rect2(x - 220.0, GROUND_Y - 260.0, 440.0, 260.0)
    var pr := Rect2(player.global_position.x - 13.0, player.global_position.y - 28.0, 26.0, 56.0)
    if pr.intersects(r):
        if charmed:
            _announce("\"Let us go together.\" — Miquella memeluk untuk kedua kalinya!")
            player.take_damage(9999, x)
        else:
            charmed = true
            _announce("MIQUELLA MEMBERIKAN CHARM — jangan sampai tertangkap lagi!")
            player.velocity.x = signf(player.global_position.x - x) * 260.0
    shake = 8.0


# ------------------------------------------------------------------ gambar (rig sprite)

const POSES := {
    "rest": [0.35, 0.7, 0.2, 0.5],
    "overhead": [[-1.9, -0.7, -1.7, -0.9], [0.9, 2.4, 0.8, 2.2]],
    "sweep": [[-0.2, -1.3, -0.1, -1.4], [0.5, 1.8, 0.4, 1.7]],
    "cross": [[-1.0, 0.2, -0.9, -0.2], [0.4, 1.9, 0.3, 1.7]],
    "slam": [[-2.0, -0.4, -2.0, -0.5], [1.0, 2.7, 1.0, 2.7]],
    "raise": [[-2.3, -0.5, -2.3, 0.5], [-2.3, -0.5, -2.3, 0.5]],
    "spin": [[-0.4, -1.0, -0.3, -1.2], [0.2, 1.6, 0.2, 1.6]],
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
            a = rest
            b = wind
            k = smoothstep(0.0, 1.0, state_time / maxf(tele_len, 0.01))
        State.ATTACK:
            a = wind
            b = hit
            if swings > 1:
                k = clampf(swing_phase * 3.0, 0.0, 1.0)
            else:
                k = clampf(state_time / 0.16, 0.0, 1.0)
        State.RECOVER:
            a = hit
            b = rest
            k = smoothstep(0.0, 1.0, state_time / maxf(rec_len, 0.01))
        _:
            a = rest
            b = rest
    var out: Array = []
    for i in range(4):
        out.append(lerpf(float(a[i]), float(b[i]), k))
    if state == State.IDLE or state == State.INTRO:
        out[0] = float(out[0]) + sin(t * 2.0) * 0.04
        out[1] = float(out[1]) + sin(t * 2.0 + 0.5) * 0.05
    if style == "spin" and state == State.ATTACK:
        out[1] = spin_t
        out[3] = spin_t + 1.4
    return out


func _part(part_name: String, pivot: Vector2, pos: Vector2, rot: float, mod: Color = Color.WHITE) -> void:
    var tex: Texture2D = SpriteAnim.tex("res://assets/bosses/%s.png" % part_name)
    var f := float(facing)
    SpriteAnim.draw_part(self, tex, pivot, Vector2(pos.x * f, pos.y - lift) * RIG_S, rot * f, mod, Vector2(f * RIG_S, RIG_S))


func _draw_arm_sword(sh: Vector2, aa: float, sa: float, omen: bool, rock: bool) -> void:
    var R: Dictionary = AD.BOSS2["rad"]
    var arm_pivot: Vector2 = R["arm_pivot"]
    var hand_p: Vector2 = R["hand"]
    var sw_pivot: Vector2 = R["sword_pivot"]
    var hand: Vector2 = sh + (hand_p - arm_pivot).rotated(aa)
    var tint := Color(0.82, 0.78, 0.74) if rock else Color.WHITE
    _part("rad_arm_omen" if omen else "rad_arm", arm_pivot, sh, aa)
    _part("rad_sword", sw_pivot, hand, sa, tint)
    if rock:
        for i in range(5):
            var tip: Vector2 = hand + Vector2(0.0, -40.0 - float(i) * 48.0).rotated(sa)
            var c := Vector2(tip.x * float(facing), tip.y - lift) * RIG_S
            draw_circle(c, 9.0 - float(i), Color("#6a5a54"))


func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    var aura := Color("#c58aff") if phase == 4 else (Color("#e45b48") if phase >= 3 else Color("#d7a75b"))
    if phase == 4:
        aura = Color("#f0d27a")
    draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.12))
    draw_circle(Vector2.ZERO, 200.0 if not dismounted else 100.0, Color(0, 0, 0, 0.35))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    var cy := -190.0 - lift * RIG_S
    draw_circle(Vector2(0.0, cy), 200.0 + sin(t * 2.8) * 8.0, Color(aura.r, aura.g, aura.b, 0.05))
    draw_arc(Vector2(0.0, -6.0), 170.0 + sin(t * 2.1) * 5.0, 0.0, TAU, 72, Color(aura.r, aura.g, aura.b, 0.3), 2.5)
    for i in range(6):
        var a := t * (0.55 + float(i % 2) * 0.18) + float(i) * TAU / 6.0
        draw_circle(Vector2(cos(a) * 215.0, cy + sin(a) * 150.0), 3.0 + 1.5 * absf(sin(t * 3.0 + float(i))), Color(aura.r, aura.g, aura.b, 0.8))
    if phase == 4:
        for i in range(8):
            var ra := float(i) * TAU / 8.0 + t * 0.2
            draw_line(Vector2(0.0, cy), Vector2(cos(ra), sin(ra)) * 420.0 + Vector2(0.0, cy), Color(1.0, 0.92, 0.6, 0.06), 10.0)
    if dismounted:
        _draw_foot()
    else:
        _draw_mounted()
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if state == State.TELEGRAPH or state == State.PHASE_SHIFT:
        var ph := 0.5 + 0.5 * sin(t * 9.0)
        draw_arc(Vector2(0.0, cy), 235.0 + ph * 10.0, 0.0, TAU, 64, Color(0.75, 0.42, 1.0, 0.45), 3.0)
        for i in range(8):
            var sa := float(i) * TAU / 8.0 + t
            draw_circle(Vector2(cos(sa) * 235.0, cy + sin(sa) * 235.0), 4.5, Color("#d6a0ff"))
    draw_effects()


func _draw_mounted() -> void:
    var M: Dictionary = AD.BOSS2["mal"]
    var bob := sin(walk_t * 1.0) * (1.5 + movement_blend * 4.0)
    var origin := Vector2(-220.0, -300.0 + bob)
    var leg_f: Vector2 = M["leg_f"]
    var leg_b: Vector2 = M["leg_b"]
    var anchor: Vector2 = M["leg_anchor"]
    var stride := 0.06 + movement_blend * 0.55
    var legs := [[leg_b, 0.0, true], [leg_f, PI, true], [leg_b, PI, false], [leg_f, 0.0, false]]
    var names := ["mal_leg_b", "mal_leg_f", "mal_leg_b", "mal_leg_f"]
    # kaki sisi jauh (digelapkan), badan, kaki sisi dekat
    for i in range(2):
        var lp: Vector2 = legs[i][0]
        var ph: float = legs[i][1]
        var off := -22.0 if i == 0 else -20.0
        _part(names[i], anchor, origin + lp + Vector2(off, 0.0), sin(walk_t + ph) * stride, Color(0.62, 0.6, 0.7))
    _part("mal_body", Vector2.ZERO, origin, 0.0)
    for i in range(2, 4):
        var lp2: Vector2 = legs[i][0]
        var ph2: float = legs[i][1]
        _part(names[i], anchor, origin + lp2, sin(walk_t + ph2 + 0.5) * stride)
    var mane_pos: Vector2 = M["mane_pos"]
    var mane_anchor: Vector2 = M["mane_anchor"]
    _part("mal_mane", mane_anchor, origin + mane_pos, sin(t * 3.0 + movement_blend * 2.0) * 0.08 - movement_blend * 0.25)
    # penunggang
    var saddle_d: Vector2 = M["saddle"]
    var saddle := origin + saddle_d
    var R: Dictionary = AD.BOSS2["rad"]
    var pose: Array = _pose()
    var lean: float = 0.0
    if state == State.TELEGRAPH:
        lean = -0.10
    elif state == State.ATTACK:
        lean = 0.14
    var sway := sin(t * 1.8) * 0.025 + lean
    var sh_f_d: Vector2 = R["sh_f"]
    var sh_b_d: Vector2 = R["sh_b"]
    var piv: Vector2 = R["torso_pivot"]
    var neck_d: Vector2 = R["neck"]
    var sh_b: Vector2 = saddle + (sh_b_d - piv).rotated(sway)
    var sh_f: Vector2 = saddle + (sh_f_d - piv).rotated(sway)
    var rock := rock_timer > 0.0
    _draw_arm_sword(sh_b, float(pose[2]), float(pose[3]), false, rock)
    _part("rad_torso", piv, saddle, sway)
    var head_pos: Vector2 = saddle + (neck_d - piv).rotated(sway)
    var head_pivot: Vector2 = R["head_pivot"]
    _part("rad_head", head_pivot, head_pos, sway * 0.6 + sin(t * 2.3) * 0.02)
    _draw_arm_sword(sh_f, float(pose[0]), float(pose[1]), false, rock)


func _draw_foot() -> void:
    var R: Dictionary = AD.BOSS2["rad"]
    var bob := sin(walk_t * 0.8) * (1.0 + movement_blend * 3.0)
    var anchor: Vector2 = R["leg_anchor"]
    var hip_y := -126.0
    var stride := 0.05 + movement_blend * 0.6
    _part("rad_leg_omen", anchor, Vector2(14.0, hip_y + bob), sin(walk_t + PI) * stride, Color(0.7, 0.66, 0.7))
    var pose: Array = _pose()
    var lean: float = 0.0
    if state == State.TELEGRAPH:
        lean = -0.12
    elif state == State.ATTACK:
        lean = 0.2
    var sway := sin(t * 1.6) * 0.02 + lean
    var piv: Vector2 = R["torso_pivot"]
    var hips := Vector2(0.0, hip_y + bob - 6.0)
    var sh_f_d: Vector2 = R["sh_f"]
    var sh_b_d: Vector2 = R["sh_b"]
    var neck_d: Vector2 = R["neck"]
    var rock := rock_timer > 0.0
    _draw_arm_sword(hips + (sh_b_d - piv).rotated(sway), float(pose[2]), float(pose[3]), true, rock)
    _part("rad_leg_omen", anchor, Vector2(-10.0, hip_y + bob), sin(walk_t) * stride)
    _part("rad_torso_omen", piv, hips, sway)
    var head_pivot: Vector2 = R["head_pivot"]
    _part("rad_head_omen", head_pivot, hips + (neck_d - piv).rotated(sway), sway * 0.6 + sin(t * 2.3) * 0.02)
    _draw_arm_sword(hips + (sh_f_d - piv).rotated(sway), float(pose[0]), float(pose[1]), true, rock)
