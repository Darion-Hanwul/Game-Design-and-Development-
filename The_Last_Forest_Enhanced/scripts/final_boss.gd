extends "res://scripts/boss_base.gd"
# LAST BOSS dua wujud: THE PALE WARDEN (gambar 2) -> VOID COLOSSUS (gambar 3).

const AD = preload("res://scripts/art_data.gd")
const SpriteAnim = preload("res://scripts/sprite_anim.gd")

enum St { INTRO, IDLE, TELE, ACT, RECOVER, TRANSFORM }

var form := 1
var phase := 1
var st: int = St.INTRO
var st_t := 0.0
var atk := ""
var last_atk := ""
var did := false
var arm_a := 0.0
var arm_b := 0.0
var mane_a := 0.0
var crouch := 0.0
var air_y := 0.0
var leap_from := 0.0
var leap_to := 0.0
var marker: Dictionary = {}
var tele_len := 0.8
var act_len := 0.4
var rec_len := 0.8
var idle_len := 1.0
var rest_pose := true


func _ready() -> void:
    super._ready()
    max_hp = 1500
    hp = max_hp
    boss_title = "THE PALE WARDEN"
    boss_sub = "Penjaga terakhir hutan yang telah rusak"
    bar_color = Color("#d9e0ff")
    hurtbox = Rect2(-170.0, -250.0, 330.0, 250.0)
    invuln = true
    _announce("Sesuatu yang kuno terbangun di reruntuhan...")


func _spd() -> float:
    match phase:
        1: return 1.0
        2: return 0.75
        3: return 0.9
    return 0.7


func _interrupt() -> void:
    if st == St.TELE or st == St.ACT or st == St.RECOVER:
        rest_pose = true
        crouch = 0.0
        air_y = 0.0
        _go(St.IDLE)

func _process(delta: float) -> void:
    super._process(delta)
    if dead:
        return
    if _stagger_tick(delta):
        queue_redraw()
        return
    st_t += delta
    _update_phase()
    match st:
        St.INTRO:
            if st_t >= 2.4:
                invuln = false
                _go(St.IDLE)
        St.IDLE:
            _face_player()
            var spd := (70.0 if form == 1 else 45.0) * (1.0 if phase % 2 == 1 else 1.5)
            if is_instance_valid(player):
                var dx: float = player.global_position.x - global_position.x
                if absf(dx) > 260.0:
                    global_position.x += signf(dx) * spd * delta
                    clamp_x()
            if st_t >= idle_len * _spd():
                _start_attack(_pick())
        St.TELE:
            _tele(delta)
            if st_t >= tele_len:
                _go(St.ACT)
                did = false
        St.ACT:
            _act(delta)
            if st_t >= act_len:
                _go(St.RECOVER)
        St.RECOVER:
            if st_t >= rec_len * _spd():
                _go(St.IDLE)
        St.TRANSFORM:
            _transform_step()
    _animate(delta)
    queue_redraw()


func _go(s: int) -> void:
    st = s
    st_t = 0.0


func _update_phase() -> void:
    if form == 1 and hp <= 550 and st != St.TRANSFORM:
        _begin_transform()
        return
    if form == 1:
        phase = 1 if hp > 1000 else 2
    else:
        phase = 3 if hp > 250 else 4
    if form == 1:
        boss_sub = "Fase %d" % phase
    else:
        boss_sub = "Fase %d  •  Korupsi tak terbendung" % (phase - 1)


func _begin_transform() -> void:
    effects.clear()
    invuln = true
    _go(St.TRANSFORM)
    did = false
    _announce("THE PALE WARDEN HANCUR... KORUPSI VOID MENGAMBIL ALIH!")
    shake = 16.0


func _transform_step() -> void:
    shake = maxf(shake, 5.0)
    if st_t > 1.8 and not did:
        did = true
        form = 2
        phase = 3
        boss_title = "VOID COLOSSUS"
        bar_color = Color("#b06bff")
        hurtbox = Rect2(-300.0, -390.0, 470.0, 390.0)
        fx_ring(global_position + Vector2(0, -150), 1.2, Color("#ff3b4a"), 520.0)
        flash = 0.5
        shake = 22.0
    if st_t >= 3.2:
        invuln = false
        _go(St.IDLE)


func _pick() -> String:
    var near := 9999.0
    if is_instance_valid(player):
        near = absf(player.global_position.x - global_position.x)
    var pool: Array = []
    if form == 1:
        pool = ["slam", "pounce", "burst"]
        if near < 340.0:
            pool.append("lash")
            pool.append("lash")
    else:
        pool = ["sweep", "bolts", "orbs", "tendrils"]
        if near < 450.0:
            pool.append("sweep")
    pool.shuffle()
    for a in pool:
        if a != last_atk:
            return a
    return pool[0]


func _start_attack(a: String) -> void:
    atk = a
    last_atk = a
    did = false
    _face_player()
    var s := _spd()
    var fx := global_position.x
    var f := float(facing)
    match a:
        "slam":
            tele_len = 0.85 * s
            act_len = 0.35
            rec_len = 0.9
            var x0 := fx + f * 80.0
            fx_zone(Rect2(minf(x0, x0 + f * 320.0), GROUND_Y - 120.0, 320.0, 120.0), tele_len)
        "pounce":
            tele_len = 0.75 * s
            act_len = 0.8 * s
            rec_len = 1.0
            marker = fx_zone(Rect2(0, 0, 0, 0), 0.01)
            marker["dur"] = 99.0
            marker["kind"] = "ring"
            marker["pos"] = Vector2(player.global_position.x, GROUND_Y)
            marker["col"] = Color(1.0, 0.2, 0.3)
            marker["r"] = 60.0
        "burst":
            tele_len = 0.5 * s
            act_len = 2.1 * s
            rec_len = 0.8
        "lash":
            tele_len = 0.5 * s
            act_len = 0.3
            rec_len = 0.7
            var x1 := fx + f * 40.0
            fx_zone(Rect2(minf(x1, x1 + f * 340.0), GROUND_Y - 180.0, 340.0, 180.0), tele_len)
        "sweep":
            tele_len = 0.95 * s
            act_len = 0.45
            rec_len = 0.9
            var x2 := fx + f * 40.0
            fx_zone(Rect2(minf(x2, x2 + f * 640.0), GROUND_Y - 62.0, 640.0, 62.0), tele_len)
        "bolts":
            tele_len = 0.6 * s
            act_len = 3.0 * s
            rec_len = 0.9
        "orbs":
            tele_len = 0.8 * s
            act_len = 0.6
            rec_len = 1.1
        "tendrils":
            tele_len = 0.6 * s
            act_len = 2.0 * s
            rec_len = 0.9
    _go(St.TELE)


func _tele(_delta: float) -> void:
    if atk == "pounce" and not marker.is_empty() and is_instance_valid(player):
        if st_t < tele_len - 0.25:
            marker["pos"] = Vector2(player.global_position.x, GROUND_Y)
        marker["t"] = 0.0
        crouch = lerpf(0.0, 16.0, clampf(st_t / tele_len, 0.0, 1.0))
        leap_from = global_position.x
        leap_to = clampf(float((marker["pos"] as Vector2).x), arena_min, arena_max)


func _act(_delta: float) -> void:
    var f := float(facing)
    var gp := global_position
    var s := _spd()
    var dmg_boost := 0 if phase < 2 else 4
    match atk:
        "slam":
            if not did:
                did = true
                var x0 := gp.x + f * 80.0
                if hurt_player(Rect2(minf(x0, x0 + f * 320.0), GROUND_Y - 120.0, 320.0, 120.0), 26 + dmg_boost, gp.x):
                    pass
                fx_ring(Vector2(gp.x + f * 240.0, GROUND_Y), 0.5, Color("#9fe8ff"), 140.0)
                fx_wave(gp.x + f * 300.0, facing, 470.0, 620.0, 46.0, 14 + dmg_boost, "crystal")
                fx_wave(gp.x + f * 300.0, -facing, 470.0, 300.0, 46.0, 14 + dmg_boost, "crystal")
                shake = 10.0
        "pounce":
            var k := clampf(st_t / act_len, 0.0, 1.0)
            global_position.x = lerpf(leap_from, leap_to, k)
            air_y = -sin(PI * k) * 250.0
            crouch = 0.0
            if k >= 1.0 and not did:
                did = true
                air_y = 0.0
                effects = effects.filter(func(e): return e["kind"] != "ring" or float(e["dur"]) < 90.0)
                marker = {}
                var cx := global_position.x
                hurt_player(Rect2(cx - 190.0, GROUND_Y - 130.0, 380.0, 130.0), 28 + dmg_boost, cx)
                fx_ring(Vector2(cx, GROUND_Y), 0.55, Color("#d9e0ff"), 220.0)
                fx_wave(cx, 1, 440.0, 440.0, 44.0, 14 + dmg_boost, "crystal")
                fx_wave(cx, -1, 440.0, 440.0, 44.0, 14 + dmg_boost, "crystal")
                shake = 14.0
        "burst":
            if not did:
                did = true
                var px: float = player.global_position.x
                var n := 5 if phase == 1 else 7
                var xs: Array = [px]
                for i in range(1, n):
                    xs.append(px + (float(i) - float(n) * 0.5) * 130.0 + randf_range(-30.0, 30.0))
                for i in range(xs.size()):
                    fx_spike(clampf(float(xs[i]), 80.0, 2300.0), float(i) * 0.22 * s, 0.65 * s, 170.0, 58.0, 18 + dmg_boost, "crystal")
        "lash":
            if not did:
                did = true
                var x1 := gp.x + f * 40.0
                hurt_player(Rect2(minf(x1, x1 + f * 340.0), GROUND_Y - 180.0, 340.0, 180.0), 22 + dmg_boost, gp.x)
                fx_ring(Vector2(gp.x + f * 200.0, GROUND_Y - 80.0), 0.35, Color.WHITE, 180.0)
                shake = 7.0
        "sweep":
            if not did:
                did = true
                var x2 := gp.x + f * 40.0
                hurt_player(Rect2(minf(x2, x2 + f * 640.0), GROUND_Y - 62.0, 640.0, 62.0), 28 + dmg_boost, gp.x)
                fx_wave(gp.x + f * 80.0, facing, 560.0, 640.0, 40.0, 12, "tendril")
                shake = 12.0
        "bolts":
            if not did:
                did = true
                var px2: float = player.global_position.x
                var nb := 6 if phase == 3 else 9
                for i in range(nb):
                    var bx := px2 + (randf_range(-260.0, 260.0) if i > 0 else 0.0)
                    fx_spike(clampf(bx, 80.0, 2300.0), float(i) * 0.3 * s, 0.7 * s, 720.0, 56.0, 22 + dmg_boost, "bolt")
        "orbs":
            if not did:
                did = true
                var head := gp + Vector2(f * 290.0, -190.0)
                var no := 3 if phase == 3 else 5
                for i in range(no):
                    fx_orb(head, Vector2(f * 120.0, -160.0 + float(i) * 70.0), 14 + dmg_boost, 5.0)
        "tendrils":
            if not did:
                did = true
                var px3: float = player.global_position.x
                for i in range(4 if phase == 3 else 6):
                    var tx := px3 + (randf_range(-220.0, 220.0) if i > 0 else 0.0)
                    fx_spike(clampf(tx, 80.0, 2300.0), float(i) * 0.4 * s, 0.7 * s, 230.0, 70.0, 24 + dmg_boost, "tendril")


func _animate(delta: float) -> void:
    var ta := sin(t * 1.6) * 0.05
    var tb := sin(t * 1.6 + 1.0) * 0.05
    var tm := sin(t * 1.2) * 0.04
    var k := clampf(delta * 11.0, 0.0, 1.0)
    if st == St.INTRO:
        ta = -0.9 + sin(t * 8.0) * 0.1
        tb = ta
        tm = -0.2
    elif st == St.TRANSFORM:
        ta = -1.1 + sin(t * 20.0) * 0.12
        tb = ta
        tm = sin(t * 20.0) * 0.2
    elif st == St.TELE:
        match atk:
            "slam", "sweep":
                ta = -1.35
                tb = -0.3
            "lash":
                ta = -0.7
                tb = -0.7
                tm = -0.3
            "pounce":
                ta = 0.5
                tb = 0.4
            "burst", "bolts", "tendrils":
                ta = -1.0
                tb = -1.0
            "orbs":
                ta = 0.3
                tb = -0.6
    elif st == St.ACT:
        k = clampf(delta * 26.0, 0.0, 1.0)
        match atk:
            "slam":
                ta = 0.45
                tb = 0.2
            "sweep":
                ta = 0.9
                tb = 0.3
            "lash":
                ta = 0.3
                tb = 0.3
                tm = 0.4
            "pounce":
                ta = 0.9
                tb = 0.9
            "burst", "tendrils":
                ta = 0.5
                tb = 0.5
            "bolts":
                ta = -1.2
                tb = -1.2
    arm_a = lerpf(arm_a, ta, k)
    arm_b = lerpf(arm_b, tb, k)
    mane_a = lerpf(mane_a, tm, clampf(delta * 8.0, 0.0, 1.0))
    if st != St.TELE or atk != "pounce":
        crouch = lerpf(crouch, 0.0, clampf(delta * 8.0, 0.0, 1.0))
    if st != St.ACT or atk != "pounce":
        air_y = lerpf(air_y, 0.0, clampf(delta * 14.0, 0.0, 1.0))


func _draw() -> void:
    var key := "warden" if form == 1 else "colossus"
    var spec: Dictionary = AD.BOSS[key]
    var foot: Vector2 = spec["foot"]
    var shoulder: Vector2 = spec["shoulder"]
    var pivot: Vector2 = spec["arm_pivot"]
    var fl := -float(facing)
    var base := Transform2D(Vector2(fl, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
    var bob := sin(t * 2.0) * 3.0 + crouch + air_y
    var sh_local := shoulder - foot + Vector2(0.0, bob)
    var body: Texture2D = SpriteAnim.tex("res://assets/bosses/%s_body.png" % key)
    var arm: Texture2D = SpriteAnim.tex("res://assets/bosses/%s_arm_a.png" % key)
    var arm2: Texture2D = SpriteAnim.tex("res://assets/bosses/%s_arm_b.png" % key)
    # bayangan tanah
    draw_set_transform_matrix(Transform2D(0.0, Vector2.ZERO))
    var sc := 1.0 - clampf(-air_y / 400.0, 0.0, 0.5)
    draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.12))
    draw_circle(Vector2.ZERO, 190.0 * sc, Color(0, 0, 0, 0.35))
    draw_set_transform_matrix(Transform2D(0.0, Vector2.ZERO))
    if form == 1:
        var mane: Texture2D = SpriteAnim.tex("res://assets/bosses/warden_mane.png")
        var mp := Vector2(165.0, 150.0)
        draw_set_transform_matrix(base * Transform2D(mane_a, mp - foot + Vector2(0.0, bob)))
        draw_texture(mane, -mp)
    draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0.0, bob)))
    draw_texture(body, -foot)
    # lengan belakang lalu depan
    draw_set_transform_matrix(base * Transform2D(arm_b, sh_local + Vector2(-22.0, 0.0)))
    draw_texture(arm2, -pivot)
    draw_set_transform_matrix(base * Transform2D(arm_a, sh_local))
    draw_texture(arm, -pivot)
    draw_set_transform_matrix(Transform2D(0.0, Vector2.ZERO))
    if form == 2:
        # percikan listrik merah di sekujur tubuh
        for i in range(7):
            var sx := -250.0 + fmod(float(i) * 97.0 + t * 130.0, 420.0)
            var sy := -340.0 + fmod(float(i) * 53.0, 240.0)
            if int(t * 9.0 + float(i)) % 3 != 0:
                var o := Vector2(sx * -fl * -1.0, sy)
                draw_polyline(PackedVector2Array([o, o + Vector2(9, 14), o + Vector2(-3, 22), o + Vector2(8, 38)]), Color(1.0, 0.25, 0.3, 0.9), 2.0)
    if st == St.TRANSFORM:
        draw_circle(Vector2(0.0, -180.0), 180.0 + sin(t * 30.0) * 20.0, Color(1.0, 0.2, 0.3, 0.15))
    draw_effects()
