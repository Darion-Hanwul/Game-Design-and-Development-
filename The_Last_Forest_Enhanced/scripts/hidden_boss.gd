extends "res://scripts/boss_base.gd"
# HIDDEN BOSS: THE HOLLOW KING (bayangan penguasa jurang).
# - KEBAL terhadap semua efek skill pohon kemampuan (damage bonus, kritis, rage, dsb).
# - Memiliki PERISAI 999 di setiap fase. Perisai hanya bisa dihancurkan dengan skill jalur PEMECAH.
# - 2 FASE: tiap fase punya bilah HP sendiri (1000); HP kembali PENUH di fase 2 + perisai baru.

const SpriteAnim = preload("res://scripts/sprite_anim.gd")

enum St { INTRO, IDLE, TELE, ACT, RECOVER, PHASE, STUN }

const SHIELD_MAX := 999
const BODY_FOOT := Vector2(220.0, 372.0)
const SHOULDER := Vector2(140.0, 152.0)
const ARM_PIVOT := Vector2(184.0, 48.0)

var st: int = St.INTRO
var st_t := 0.0
var atk := ""
var last_atk := ""
var did := false
var tele_len := 0.6
var act_len := 0.4
var rec_len := 0.8
var arm_a := -0.3
var sword_a := -0.4
var hover := 40.0
var alpha := 1.0
var lunge_from := 0.0
var lunge_to := 0.0
var enraged := false      # true saat fase 2
var phase := 1
var shield := SHIELD_MAX
var max_shield := SHIELD_MAX
var shield_flash := 0.0
var stun_len := 2.2
var hint_shown := false
# Perfect parry menghancurkan perisai SEMENTARA: perisai kembali (dengan sisa HP-nya) setelah waktu habis.
const PARRY_BREAK_TIME := 6.5
var shield_backup := 0
var shield_restore_t := 0.0


func _ready() -> void:
    super._ready()
    setup_phases([1000, 1000])
    boss_title = "THE HOLLOW KING"
    boss_sub = "Penguasa jurang yang terlupakan"
    bar_color = Color("#52fff0")
    hurtbox = Rect2(-120.0, -340.0, 240.0, 330.0)
    arena_min = 500.0
    arena_max = 1800.0
    invuln = true
    _announce("Raja yang terlupakan membuka matanya...")


func _spd() -> float:
    return 0.7 if enraged else 1.0


func _go(s: int) -> void:
    st = s
    st_t = 0.0


# ------------------------------------------------------------------ kebal skill + perisai

func is_skill_immune() -> bool:
    return true


func take_damage(amount: int, from_x: float = NAN) -> void:
    hit_special(amount, 0, from_x)


# flat = damage dasar serangan (tanpa bonus skill), shield_dmg = damage ke perisai (dari skill PEMECAH)
func hit_special(flat: int, shield_dmg: int, _from_x: float = NAN) -> void:
    if dead:
        return
    if invuln or st == St.PHASE:
        _dmg_number(0, true)
        return
    if shield > 0:
        if shield_dmg <= 0:
            _dmg_number(0, true)
            flash = 0.05
            _hint_once()
            return
        var dealt := mini(shield, shield_dmg)
        shield -= dealt
        shield_flash = 0.15
        _shield_number(dealt)
        var pierce := GameState.perk("shield_pierce")
        if pierce > 0.0:
            _hp_loss(int(float(dealt) * pierce))
        if shield <= 0:
            _break_shield()
        return
    flash = 0.1
    _dmg_number(flat, false)
    _hp_loss(flat)


func _hp_loss(d: int) -> void:
    if d <= 0 or dead:
        return
    hp = maxi(0, hp - d)
    if hp <= 0:
        if phase == 1:
            _start_phase2()
        else:
            _die()


# Dipanggil pemain saat PERFECT PARRY: perisai hancur sementara + boss terjatuh (STUN).
func on_parried(_by: Node) -> void:
    if dead or invuln or st == St.PHASE or st == St.INTRO:
        return
    effects.clear()
    alpha = 1.0
    stun_len = 3.4 + GameState.perk("shield_stun")
    shake = 12.0
    flash = 0.16
    fx_ring(global_position + Vector2(0.0, -170.0), 0.8, Color("#9feaff"), 360.0)
    if shield > 0:
        shield_backup = shield
        shield = 0
        shield_restore_t = PARRY_BREAK_TIME + GameState.perk("shield_stun")
        shield_flash = 0.3
        _stagger_text("PERISAI HANCUR!")
        _announce("PARRY SEMPURNA — PERISAI HANCUR SEMENTARA! Serang sekarang!")
    else:
        if shield_restore_t > 0.0:
            shield_restore_t = maxf(shield_restore_t, PARRY_BREAK_TIME * 0.6)
        _stagger_text("POSTURE BREAK!")
    _go(St.STUN)


func _restore_shield() -> void:
    shield_restore_t = 0.0
    if shield <= 0 and shield_backup > 0:
        shield = shield_backup
        shield_backup = 0
        shield_flash = 0.4
        fx_ring(global_position + Vector2(0.0, -170.0), 0.7, Color("#52fff0"), 280.0)
        _announce("Perisai The Hollow King pulih!")


func _break_shield() -> void:
    shield = 0
    stun_len = 2.2 + GameState.perk("shield_stun")
    effects.clear()
    alpha = 1.0
    shake = 12.0
    fx_ring(global_position + Vector2(0.0, -170.0), 0.8, Color("#52fff0"), 340.0)
    _announce("PERISAI HANCUR!  Serang sekarang!")
    _go(St.STUN)


func _hint_once() -> void:
    if hint_shown:
        return
    hint_shown = true
    _announce("Perisai ini kebal terhadap semua skill biasa. Gunakan skill jalur PEMECAH di pohon skill [{skill_tree}]!")


func _shield_number(amount: int) -> void:
    var n := Node2D.new()
    n.set_script(preload("res://scripts/damage_number.gd"))
    n.set("text", str(amount))
    n.set("color", Color("#7ff4ff"))
    n.position = global_position + Vector2(randf_range(-40.0, 40.0), -230.0 + randf_range(-20.0, 20.0))
    get_parent().add_child(n)


func _start_phase2() -> void:
    phase = 2
    phase_idx = 1
    max_hp = int(phase_hp[1])
    hp = max_hp
    enraged = true
    invuln = true
    shield_backup = 0
    shield_restore_t = 0.0
    shield = int(float(SHIELD_MAX) * (1.0 - clampf(GameState.perk("shield_p2_reduce"), 0.0, 0.7)))
    max_shield = shield
    effects.clear()
    alpha = 1.0
    shake = 14.0
    _announce("FASE 2 — THE HOLLOW KING MENCIPTAKAN PERISAI BARU!")
    fx_ring(global_position + Vector2(0.0, -150.0), 1.0, Color("#52fff0"), 460.0)
    _go(St.PHASE)


# ------------------------------------------------------------------ AI

func _process(delta: float) -> void:
    super._process(delta)
    if dead:
        return
    st_t += delta
    shield_flash = maxf(0.0, shield_flash - delta)
    if shield_restore_t > 0.0:
        shield_restore_t -= delta
        if shield_restore_t <= 0.0:
            _restore_shield()
    if bar:
        bar.call("set_shield", float(shield) / float(maxi(max_shield, 1)) if shield > 0 else 0.0, shield, phase)
    match st:
        St.INTRO:
            if st_t >= 2.2:
                invuln = false
                _go(St.IDLE)
        St.PHASE:
            if st_t >= 2.4:
                invuln = false
                _go(St.IDLE)
        St.STUN:
            if st_t >= stun_len:
                _go(St.IDLE)
        St.IDLE:
            _face_player()
            if is_instance_valid(player):
                var dx: float = player.global_position.x - global_position.x
                if absf(dx) > 300.0:
                    global_position.x += signf(dx) * 130.0 * delta
                    clamp_x()
            if st_t >= 0.9 * _spd():
                _start(_pick())
        St.TELE:
            _tele_step()
            if st_t >= tele_len:
                _go(St.ACT)
                did = false
        St.ACT:
            _act_step()
            if st_t >= act_len:
                alpha = 1.0
                _go(St.RECOVER)
        St.RECOVER:
            if st_t >= rec_len * _spd():
                _go(St.IDLE)
    var ts := -0.4
    if st == St.TELE:
        ts = 0.9 if atk == "slash" else -0.2
    elif st == St.ACT and atk == "slash":
        ts = -2.0
    elif st == St.STUN:
        ts = -1.6
    elif st == St.TELE or st == St.ACT:
        ts = -0.2
    sword_a = lerpf(sword_a, ts, clampf(delta * (25.0 if st == St.ACT else 9.0), 0.0, 1.0))
    var th := 40.0
    if (st == St.TELE or st == St.ACT) and (atk == "nova" or atk == "orbs"):
        th = 150.0
    elif st == St.STUN:
        th = 0.0
    hover = lerpf(hover, th, clampf(delta * 5.0, 0.0, 1.0))
    queue_redraw()


func _pick() -> String:
    var pool := ["slash", "rift", "rain", "nova"]
    if phase == 2:
        pool.append("orbs")
    pool.shuffle()
    for a in pool:
        if a != last_atk:
            return a
    return pool[0]


func _start(a: String) -> void:
    atk = a
    last_atk = a
    did = false
    var s := _spd()
    match a:
        "slash":
            tele_len = 0.55 * s
            act_len = 0.5
            rec_len = 0.9
            var side := 1.0 if randf() < 0.5 else -1.0
            var px: float = player.global_position.x
            var tx := clampf(px + side * 300.0, arena_min, arena_max)
            global_position.x = tx
            facing = 1 if px > tx else -1
            alpha = 0.0
            fx_ring(Vector2(tx, GROUND_Y - 100.0), 0.5, Color("#52fff0"), 150.0)
            var f := float(facing)
            fx_zone(Rect2(minf(tx, tx + f * 420.0), GROUND_Y - 150.0, 420.0, 150.0), tele_len)
        "rift":
            tele_len = 0.4 * s
            act_len = 1.8 * s
            rec_len = 0.8
        "rain":
            tele_len = 0.5 * s
            act_len = 2.4 * s
            rec_len = 0.8
        "nova":
            tele_len = 1.0 * s
            act_len = 0.4
            rec_len = 1.1
        "orbs":
            tele_len = 0.7 * s
            act_len = 1.0
            rec_len = 1.2
    _go(St.TELE)


func _tele_step() -> void:
    if atk == "slash":
        alpha = clampf(st_t / 0.25, 0.0, 1.0)
        lunge_from = global_position.x
        lunge_to = lunge_from + float(facing) * 420.0


func _act_step() -> void:
    var s := _spd()
    var boost := 6 if enraged else 0
    match atk:
        "slash":
            var k := clampf(st_t / 0.18, 0.0, 1.0)
            global_position.x = clampf(lerpf(lunge_from, lunge_to, k), arena_min - 200.0, arena_max + 300.0)
            if not did and k >= 1.0:
                did = true
                var x0 := minf(lunge_from, lunge_to)
                hurt_player(Rect2(x0, GROUND_Y - 150.0, 420.0, 150.0), 26 + boost, lunge_from)
                fx_wave(global_position.x, facing, 520.0, 380.0, 70.0, 16 + boost, "rift")
                shake = 9.0
        "rift":
            if not did:
                did = true
                var px: float = global_position.x
                var dir := 1 if player.global_position.x > px else -1
                for i in range(1, 9 if not enraged else 11):
                    fx_spike(px + float(dir * i) * 105.0, float(i) * 0.17 * s, 0.5 * s, 200.0, 56.0, 20 + boost, "rift")
        "rain":
            if not did:
                did = true
                var cx: float = player.global_position.x
                for i in range(9 if not enraged else 13):
                    var rx := cx + (randf_range(-420.0, 420.0) if i > 1 else 0.0)
                    fx_spike(clampf(rx, 60.0, 2100.0), float(i) * 0.22 * s, 0.6 * s, 720.0, 44.0, 18 + boost, "shard")
        "nova":
            if not did:
                did = true
                var gx := global_position.x
                fx_ring(Vector2(gx, GROUND_Y), 0.7, Color("#52fff0"), 500.0)
                fx_wave(gx, 1, 380.0, 800.0, 52.0, 24 + boost, "rift")
                fx_wave(gx, -1, 380.0, 800.0, 52.0, 24 + boost, "rift")
                if enraged:
                    fx_wave(gx, 1, 560.0, 900.0, 52.0, 20, "shard")
                    fx_wave(gx, -1, 560.0, 900.0, 52.0, 20, "shard")
                shake = 14.0
        "orbs":
            if not did:
                did = true
                var c := global_position + Vector2(0.0, -200.0)
                for i in range(5):
                    var a := -PI * 0.5 + (float(i) - 2.0) * 0.55
                    fx_orb(c, Vector2(cos(a), sin(a)) * 260.0, 18 + boost, 4.2)
                shake = 6.0


# ------------------------------------------------------------------ gambar

func _draw() -> void:
    var fl := -float(facing)
    var base := Transform2D(Vector2(fl, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
    var bob := sin(t * 2.4) * 6.0 - hover
    var col := Color(1, 1, 1, alpha)
    draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.12))
    draw_circle(Vector2.ZERO, 100.0, Color(0, 0, 0, 0.3 * alpha))
    draw_set_transform_matrix(Transform2D(0.0, Vector2.ZERO))
    var body: Texture2D = SpriteAnim.tex("res://assets/bosses/king_body.png")
    var arm: Texture2D = SpriteAnim.tex("res://assets/bosses/king_arm.png")
    draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0.0, bob)))
    draw_texture(body, -BODY_FOOT, col)
    # lengan cakar panjang (ikut animasi serangan)
    var ang := clampf(sword_a * 0.7, -1.2, 0.95) + sin(t * 1.7) * 0.05
    var grip := SHOULDER - BODY_FOOT + Vector2(0.0, bob)
    draw_set_transform_matrix(base * Transform2D(ang, grip))
    draw_texture(arm, -ARM_PIVOT, col)
    draw_set_transform_matrix(Transform2D(0.0, Vector2.ZERO))
    var cc := Vector2(0.0, bob - 170.0)
    if enraged:
        draw_circle(Vector2(0.0, bob - 160.0), 120.0 + sin(t * 8.0) * 8.0, Color(0.3, 1.0, 0.95, 0.08))
    if shield > 0:
        # gelembung perisai 999
        var pulse := 0.5 + 0.5 * sin(t * 3.0)
        var fl_a := shield_flash / 0.15
        draw_circle(cc, 175.0, Color(0.3, 0.95, 1.0, 0.06 + 0.05 * pulse + 0.18 * fl_a))
        draw_arc(cc, 175.0, 0.0, TAU, 64, Color(0.5, 1.0, 1.0, 0.45 + 0.25 * pulse + 0.3 * fl_a), 3.0)
        draw_arc(cc, 163.0, 0.0, TAU, 64, Color(0.5, 1.0, 1.0, 0.18), 1.5)
        for i in range(8):
            var a := t * 0.4 + float(i) * TAU / 8.0
            draw_line(cc + Vector2(cos(a), sin(a)) * 163.0, cc + Vector2(cos(a), sin(a)) * 175.0, Color(0.7, 1.0, 1.0, 0.5), 2.0)
    elif st == St.STUN:
        # perisai pecah: percikan di sekitar tubuh
        for i in range(10):
            var a2 := float(i) * 0.7 + t * 2.0
            draw_rect(Rect2(cc + Vector2(cos(a2), sin(a2)) * (150.0 + 20.0 * sin(t * 6.0 + float(i))) - Vector2(2, 2), Vector2(4, 4)), Color(0.6, 1.0, 1.0, 0.8))
    draw_effects()
