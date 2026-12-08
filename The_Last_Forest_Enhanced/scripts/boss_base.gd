extends Node2D
# Basis boss: HP, kilat, efek serangan (tertelegraf), hit-test, bilah HP.
signal defeated

const GROUND_Y := 470.0
const FxShader = preload("res://scripts/fx_shader.gd")
const BossBar = preload("res://scripts/boss_bar.gd")

var max_hp := 1500
var hp := 1500
var dead := false
var invuln := false
# Boss sedang di luar jangkauan (mis. melompat ke langit saat Meteor Impact): serangan pemain tidak mengenai,
# TANPA tulisan IMMUNE dan tanpa mengunci HP. Dipisah dari `invuln` agar tidak bisa "tersangkut" kebal.
var untargetable := false
var t := 0.0
var flash := 0.0
var shake := 0.0
var player = null
var facing := -1
var effects: Array = []
var hurtbox := Rect2(-160.0, -250.0, 320.0, 250.0)
var boss_title := "BOSS"
var boss_sub := ""
var bar_color := Color("#ff5a6a")
var bar: Control = null
var mat: ShaderMaterial = null
var arena_min := 600.0
var arena_max := 2000.0
# Sistem fase: tiap fase punya bilah HP sendiri; HP kembali PENUH saat fase baru dimulai.
var phase_hp: Array = []
var phase_idx := 0
var phase_pending := false
# Parry sempurna dari pemain membuat boss terguncang (postur hancur): AI berhenti & damage +50%.
const STAGGER_LEN := 2.4
const STAGGER_BONUS := 1.5
var stagger_t := 0.0


func _ready() -> void:
    add_to_group("final_boss")
    z_index = 1
    player = get_tree().get_first_node_in_group("player")
    mat = FxShader.make()
    material = mat
    var layer := CanvasLayer.new()
    layer.layer = 8
    add_child(layer)
    bar = Control.new()
    bar.set_script(BossBar)
    bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(bar)


func _process(delta: float) -> void:
    t += delta
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
    flash = maxf(0.0, flash - delta)
    mat.set_shader_parameter("flash", 1.0 if flash > 0.0 else 0.0)
    if shake > 0.0:
        shake = maxf(0.0, shake - delta * 18.0)
        var cam := get_viewport().get_camera_2d()
        if cam:
            cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
    if bar:
        bar.call("update_state", boss_title, boss_sub, float(hp) / float(max_hp), bar_color)
    if not dead:
        _update_effects(delta)


func _face_player() -> void:
    if is_instance_valid(player):
        facing = 1 if player.global_position.x > global_position.x else -1


func hit_test(from_pos: Vector2, dir: int, reach: float) -> bool:
    if dead or untargetable:
        return false
    var atk := Rect2(from_pos.x - (0.0 if dir > 0 else reach), from_pos.y - 44.0, reach, 88.0)
    var hb := Rect2(global_position + hurtbox.position, hurtbox.size)
    return atk.intersects(hb)


func take_damage(amount: int, _from_x: float = NAN) -> void:
    if dead:
        return
    if invuln:
        _dmg_number(0, true)
        return
    if phase_pending:
        _dmg_number(0, true)
        return
    if stagger_t > 0.0:
        amount = int(float(amount) * STAGGER_BONUS)
    hp = maxi(0, hp - amount)
    flash = 0.1
    _dmg_number(amount, false)
    if hp <= 0:
        _on_hp_depleted()


func _on_hp_depleted() -> void:
    if phase_hp.size() > phase_idx + 1:
        phase_idx += 1
        phase_pending = true
        max_hp = int(phase_hp[phase_idx])
        hp = max_hp
        _on_phase_changed(phase_idx + 1)
    else:
        _die()


# Dipanggil pemain saat PERFECT PARRY terhadap serangan boss ini.
func on_parried(_by: Node) -> void:
    if dead or invuln or phase_pending or untargetable:
        return
    effects.clear()
    stagger_t = STAGGER_LEN
    flash = 0.16
    shake = 10.0
    _interrupt()
    fx_ring(global_position + Vector2(0.0, -150.0), 0.6, Color("#9feaff"), 320.0)
    _stagger_text("POSTURE BREAK!")


# Dioverride boss turunan: batalkan serangan yang sedang berjalan dan kembali ke IDLE.
func _interrupt() -> void:
    pass


# Mengembalikan true selama boss terguncang (AI dibekukan). Panggil di awal _process turunan.
func _stagger_tick(delta: float) -> bool:
    if stagger_t <= 0.0:
        if absf(rotation) > 0.0001:
            rotation = move_toward(rotation, 0.0, delta * 1.2)
        return false
    stagger_t = maxf(0.0, stagger_t - delta)
    var el := STAGGER_LEN - stagger_t
    var env := smoothstep(0.0, 0.18, el) * (1.0 - smoothstep(STAGGER_LEN - 0.5, STAGGER_LEN, el))
    # condong ke belakang (menjauhi pemain) + gemetar halus
    rotation = -float(facing) * 0.09 * env + sin(el * 38.0) * 0.006 * env
    return true


func _stagger_text(text: String) -> void:
    var n := Node2D.new()
    n.set_script(preload("res://scripts/damage_number.gd"))
    n.set("text", text)
    n.set("color", Color("#9feaff"))
    n.position = global_position + Vector2(0.0, -hurtbox.size.y - 20.0)
    get_parent().add_child(n)


# Dioverride boss turunan. HP sudah PENUH saat dipanggil.
func _on_phase_changed(_new_phase: int) -> void:
    phase_pending = false


func setup_phases(list: Array) -> void:
    # New Game+: HP boss ikut membesar.
    var scaled: Array = []
    for v in list:
        scaled.append(int(round(float(v) * GameState.ng_hp_mult())))
    phase_hp = scaled
    phase_idx = 0
    max_hp = int(scaled[0])
    hp = max_hp


func _dmg_number(amount: int, blocked: bool) -> void:
    var n := Node2D.new()
    n.set_script(preload("res://scripts/damage_number.gd"))
    n.set("text", "IMMUNE" if blocked else str(amount))
    n.set("color", Color("#9aa7b4") if blocked else (Color("#ffd35a") if amount >= 40 else Color.WHITE))
    var c := global_position + hurtbox.position + hurtbox.size * Vector2(0.5, 0.2)
    n.position = c + Vector2(randf_range(-30.0, 30.0), randf_range(-20.0, 20.0))
    get_parent().add_child(n)


func _die() -> void:
    dead = true
    remove_from_group("final_boss")
    effects.clear()
    shake = 14.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 0.0, 2.4)
    tw.tween_callback(queue_free)
    defeated.emit()
    queue_redraw()


func _announce(msg: String) -> void:
    var lv := get_parent()
    if lv and lv.has_method("show_message"):
        lv.show_message(msg)


func clamp_x() -> void:
    global_position.x = clampf(global_position.x, arena_min, arena_max)


func hurt_player(rect: Rect2, dmg: int, from_x: float) -> bool:
    if not is_instance_valid(player) or player.dead:
        return false
    var pr := Rect2(player.global_position.x - 13.0, player.global_position.y - 28.0, 26.0, 56.0)
    if pr.intersects(rect):
        player.take_damage(dmg, from_x, self)
        return true
    return false


# ------------------------------------------------------------ efek serangan

func fx_spike(x: float, delay: float, warn: float, h: float, w: float, dmg: int, style: String) -> void:
    effects.append({"kind": "spike", "x": x, "t": -delay, "warn": warn, "act": 0.35, "h": h, "w": w, "dmg": dmg, "style": style, "hit": false})


func fx_wave(x: float, dir: int, speed: float, dist: float, hgt: float, dmg: int, style: String) -> void:
    effects.append({"kind": "wave", "x": x, "dir": dir, "speed": speed, "left": dist, "t": 0.0, "h": hgt, "dmg": dmg, "style": style, "hit": false})


func fx_zone(rect: Rect2, dur: float) -> Dictionary:
    var d := {"kind": "zone", "rect": rect, "t": 0.0, "dur": dur}
    effects.append(d)
    return d


func fx_ring(pos: Vector2, dur: float, col: Color, radius: float) -> void:
    effects.append({"kind": "ring", "pos": pos, "t": 0.0, "dur": dur, "col": col, "r": radius})


func fx_orb(pos: Vector2, vel: Vector2, dmg: int, life: float) -> void:
    effects.append({"kind": "orb", "pos": pos, "vel": vel, "t": 0.0, "life": life, "dmg": dmg})


# Proyektil serbaguna: panah, panah gravitasi, meteor, bintang. anchor: posisi melayang relatif boss sebelum diluncurkan.
func fx_proj(pos: Vector2, vel: Vector2, dmg: int, life: float, style: String, rad: float, homing: float, delay: float, pull: float, aim_launch: bool, anchor: Variant = null) -> void:
    var d := {"kind": "proj", "pos": pos, "vel": vel, "t": 0.0, "life": life, "dmg": dmg, "style": style, "rad": rad, "homing": homing, "delay": delay, "pull": pull, "aim": aim_launch, "aimed": false, "speed": vel.length()}
    if anchor != null:
        d["anchor"] = anchor
    effects.append(d)


func _update_effects(delta: float) -> void:
    var i := effects.size() - 1
    while i >= 0:
        var e: Dictionary = effects[i]
        e["t"] = float(e["t"]) + delta
        var kind: String = e["kind"]
        var done := false
        if kind == "spike":
            var tt: float = e["t"]
            var w: float = e["w"]
            var h: float = e["h"]
            var st: float = e["warn"]
            if tt >= st and tt <= st + float(e["act"]) and not bool(e["hit"]):
                var r := Rect2(float(e["x"]) - w * 0.5, GROUND_Y - h, w, h)
                if hurt_player(r, int(e["dmg"]), float(e["x"])):
                    e["hit"] = true
            if tt > st + float(e["act"]) + 0.3:
                done = true
        elif kind == "wave":
            var step: float = float(e["speed"]) * delta
            e["x"] = float(e["x"]) + float(e["dir"]) * step
            e["left"] = float(e["left"]) - step
            if not bool(e["hit"]):
                var r2 := Rect2(float(e["x"]) - 26.0, GROUND_Y - float(e["h"]), 52.0, float(e["h"]))
                if hurt_player(r2, int(e["dmg"]), float(e["x"])):
                    e["hit"] = true
            if float(e["left"]) <= 0.0:
                done = true
        elif kind == "proj":
            var pt: float = e["t"]
            var pdl: float = e["delay"]
            var ppos: Vector2 = e["pos"]
            if pt < pdl:
                if e.has("anchor"):
                    ppos = global_position + Vector2(e["anchor"]) + Vector2(0.0, sin(pt * 3.0 + float(e["rad"])) * 6.0)
                    e["pos"] = ppos
            else:
                if bool(e["aim"]) and not bool(e["aimed"]) and is_instance_valid(player):
                    e["aimed"] = true
                    e["vel"] = (player.global_position + Vector2(0.0, -10.0) - ppos).normalized() * float(e["speed"])
                var pv: Vector2 = e["vel"]
                if float(e["homing"]) > 0.0 and is_instance_valid(player) and not player.dead:
                    var want: Vector2 = (player.global_position + Vector2(0.0, -10.0) - ppos).normalized() * float(e["speed"])
                    pv = pv.move_toward(want, float(e["homing"]) * delta)
                    e["vel"] = pv
                ppos += pv * delta
                e["pos"] = ppos
                var prad: float = e["rad"]
                if hurt_player(Rect2(ppos.x - prad, ppos.y - prad, prad * 2.0, prad * 2.0), int(e["dmg"]), ppos.x - pv.x * 0.05):
                    if float(e["pull"]) > 0.0 and is_instance_valid(player):
                        player.velocity.x = signf(global_position.x - player.global_position.x) * float(e["pull"])
                    done = true
                if ppos.y >= GROUND_Y - 4.0:
                    effects.append({"kind": "ring", "pos": Vector2(ppos.x, GROUND_Y), "t": 0.0, "dur": 0.35, "col": Color("#ffb070"), "r": 70.0})
                    done = true
            if pt > float(e["life"]):
                done = true
        elif kind == "orb":
            if is_instance_valid(player) and not player.dead:
                var target: Vector2 = player.global_position + Vector2(0.0, -6.0)
                var want: Vector2 = (target - Vector2(e["pos"])).normalized() * 200.0
                e["vel"] = Vector2(e["vel"]).move_toward(want, 380.0 * delta)
            e["pos"] = Vector2(e["pos"]) + Vector2(e["vel"]) * delta
            var op: Vector2 = e["pos"]
            if hurt_player(Rect2(op.x - 14.0, op.y - 14.0, 28.0, 28.0), int(e["dmg"]), op.x - 40.0):
                done = true
            if float(e["t"]) > float(e["life"]):
                done = true
        else:
            if float(e["t"]) >= float(e["dur"]):
                done = true
        if done:
            effects.remove_at(i)
        i -= 1


func draw_effects() -> void:
    for e in effects:
        var kind: String = e["kind"]
        if kind == "zone":
            var r: Rect2 = e["rect"]
            var p := float(e["t"]) / float(e["dur"])
            var a := 0.16 + 0.22 * absf(sin(float(e["t"]) * 14.0)) * p
            var lr := Rect2(to_local(r.position), r.size)
            draw_rect(lr, Color(1.0, 0.15, 0.2, a))
            draw_rect(lr, Color(1.0, 0.45, 0.45, 0.35 + 0.5 * p), false, 2.0)
        elif kind == "spike":
            _draw_spike(e)
        elif kind == "wave":
            _draw_wave(e)
        elif kind == "proj":
            _draw_proj(e)
        elif kind == "orb":
            var op := to_local(Vector2(e["pos"]))
            var pulse := 1.0 + 0.2 * sin(float(e["t"]) * 16.0)
            draw_circle(op, 26.0 * pulse, Color(0.8, 0.2, 1.0, 0.18))
            draw_circle(op, 15.0 * pulse, Color(0.75, 0.3, 1.0, 0.85))
            draw_circle(op, 7.0, Color(1, 0.9, 1, 1))
        elif kind == "ring":
            var k := clampf(float(e["t"]) / float(e["dur"]), 0.0, 1.0)
            var c: Color = e["col"]
            draw_arc(to_local(Vector2(e["pos"])), float(e["r"]) * k, 0.0, TAU, 40, Color(c.r, c.g, c.b, 1.0 - k), 5.0 * (1.0 - k) + 1.0)


func _draw_proj(e: Dictionary) -> void:
    var pp := to_local(Vector2(e["pos"]))
    var st: String = e["style"]
    var rr: float = e["rad"]
    var tt: float = e["t"]
    var v: Vector2 = e["vel"]
    var moving := tt >= float(e["delay"])
    if st == "arrow":
        var d := v.normalized() if moving and v.length() > 1.0 else Vector2(1, 0)
        draw_line(pp - d * 34.0, pp + d * 12.0, Color("#7a4a26"), 3.0)
        draw_line(pp - d * 34.0, pp + d * 12.0, Color("#ffd98a"), 1.4)
        draw_colored_polygon(PackedVector2Array([pp + d * 22.0, pp + d * 8.0 + d.orthogonal() * 4.5, pp + d * 8.0 - d.orthogonal() * 4.5]), Color("#fff0c0"))
    elif st == "grav":
        var pulse := 1.0 + 0.2 * sin(tt * 18.0)
        draw_circle(pp, rr * 2.1 * pulse, Color(0.55, 0.25, 1.0, 0.16))
        draw_circle(pp, rr * 1.2 * pulse, Color(0.7, 0.4, 1.0, 0.8))
        draw_circle(pp, rr * 0.55, Color(1, 0.95, 1, 1))
        if moving:
            draw_line(pp, pp - v.normalized() * 46.0, Color(0.7, 0.4, 1.0, 0.5), rr * 0.9)
    elif st == "meteor":
        draw_circle(pp, rr * 1.9, Color(1.0, 0.45, 0.15, 0.14))
        draw_circle(pp, rr * 1.1, Color("#4a3a46"))
        draw_circle(pp + Vector2(-rr * 0.25, -rr * 0.25), rr * 0.7, Color("#7a5a58"))
        draw_circle(pp, rr * 1.1, Color(1.0, 0.5, 0.2, 0.35), false, 2.0)
        if moving:
            draw_line(pp, pp - v.normalized() * 70.0, Color(1.0, 0.55, 0.2, 0.55), rr * 1.2)
    else:
        draw_circle(pp, rr * 1.6, Color(0.75, 0.5, 1.0, 0.18))
        draw_circle(pp, rr, Color(0.9, 0.8, 1.0, 0.9))


func _style_colors(style: String) -> Array:
    match style:
        "arrow":
            return [Color("#ffd98a"), Color("#a06a22"), Color("#ffffff")]
        "gravity":
            return [Color("#b98cff"), Color("#4a2a9a"), Color("#f0e0ff")]
        "light":
            return [Color("#fff0b0"), Color("#d9a840"), Color("#ffffff")]
        "blood":
            return [Color("#ff4a4a"), Color("#7a0f1a"), Color("#ffd0c0")]
        "crystal":
            return [Color("#9fe8ff"), Color("#3a8fd0"), Color("#d8f8ff")]
        "tendril":
            return [Color("#6a4cc0"), Color("#2a1a5a"), Color("#c9a8ff")]
        "bolt":
            return [Color("#ff5a6a"), Color("#a01028"), Color("#fff0f0")]
        "shard":
            return [Color("#52fff0"), Color("#18788a"), Color("#ffffff")]
        "rift":
            return [Color("#52fff0"), Color("#18788a"), Color("#e8fffd")]
        _:
            return [Color("#c9a8ff"), Color("#5a2cc0"), Color("#ffffff")]


func _draw_spike(e: Dictionary) -> void:
    var tt: float = e["t"]
    if tt < 0.0:
        return
    var x: float = e["x"]
    var w: float = e["w"]
    var h: float = e["h"]
    var warn: float = e["warn"]
    var act: float = e["act"]
    var cols := _style_colors(String(e["style"]))
    var gx := to_local(Vector2(x, GROUND_Y)).x
    var gy := to_local(Vector2(x, GROUND_Y)).y
    if tt < warn:
        var k := tt / warn
        draw_rect(Rect2(gx - w * 0.5, gy - 4.0, w, 6.0), Color(1.0, 0.2, 0.3, 0.35 + 0.5 * k))
        draw_line(Vector2(gx, gy - 4.0), Vector2(gx, gy - 4.0 - 60.0 * k), Color(1.0, 0.5, 0.5, 0.5), 2.0)
    elif tt <= warn + act + 0.3:
        var grow := clampf((tt - warn) / 0.08, 0.0, 1.0)
        var fade := 1.0 - clampf((tt - warn - act) / 0.3, 0.0, 1.0)
        var hh := h * grow
        var top := Vector2(gx, gy - hh)
        var c1: Color = cols[0]
        var c2: Color = cols[1]
        c1.a = fade
        c2.a = fade
        if String(e["style"]) == "light":
            draw_rect(Rect2(gx - w * 0.5, gy - hh, w, hh), Color(c1.r, c1.g, c1.b, 0.55 * fade))
            draw_rect(Rect2(gx - w * 0.18, gy - hh, w * 0.36, hh), Color(1, 1, 1, 0.9 * fade))
        elif String(e["style"]) == "bolt" or String(e["style"]) == "shard" or String(e["style"]) == "arrow":
            var tp := to_local(Vector2(x, 0.0))
            var pts := PackedVector2Array([tp])
            for s in range(1, 9):
                pts.append(Vector2(gx + sin(float(s) * 2.3 + tt * 40.0) * 18.0, tp.y + (gy - tp.y) * float(s) / 8.0))
            draw_polyline(pts, Color(c1.r, c1.g, c1.b, 0.5 * fade), w * 0.6)
            draw_polyline(pts, Color(1, 0.97, 0.97, fade), 5.0)
        else:
            draw_colored_polygon(PackedVector2Array([Vector2(gx - w * 0.5, gy), top + Vector2(-w * 0.12, 0), top + Vector2(0, -8), top + Vector2(w * 0.12, 0), Vector2(gx + w * 0.5, gy)]), c2)
            draw_colored_polygon(PackedVector2Array([Vector2(gx - w * 0.5, gy), top + Vector2(-w * 0.12, 0), top + Vector2(0, -8), Vector2(gx, gy)]), c1)


func _draw_wave(e: Dictionary) -> void:
    var x := to_local(Vector2(float(e["x"]), GROUND_Y)).x
    var gy := to_local(Vector2(0.0, GROUND_Y)).y
    var dir: int = e["dir"]
    var hh: float = e["h"]
    var cols := _style_colors(String(e["style"]))
    var c1: Color = cols[0]
    var c2: Color = cols[1]
    for k in range(5):
        var kx := x - float(dir) * float(k) * 14.0
        var ph := hh * (1.0 - float(k) * 0.16)
        draw_colored_polygon(PackedVector2Array([Vector2(kx - 9.0, gy), Vector2(kx, gy - ph), Vector2(kx + 9.0, gy)]), c2 if k % 2 == 0 else c1)
