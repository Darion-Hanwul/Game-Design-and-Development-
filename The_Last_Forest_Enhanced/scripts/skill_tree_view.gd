extends Control
# Kanvas pohon kemampuan: geser dengan mouse, zoom dengan scroll, klik node untuk membeli.

signal message(text: String)
signal changed

const SkillData = preload("res://scripts/skill_data.gd")
const UI = preload("res://scripts/ue_ui.gd")

var nodes: Array = []
var offset := Vector2.ZERO
var zoom := 0.7
var press_pos := Vector2.ZERO
var pressing := false
var dragged := 0.0
var hover_id := ""
var t := 0.0
var fitted := false
var active := false          # diatur oleh skill_tree.gd saat layar terbuka
var use_cursor := false      # true = pilih node lewat gamepad/keyboard, false = mouse
var cursor_id := ""
var nav_dir := Vector2.ZERO
var nav_repeat := 0.0


func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    nodes = SkillData.get_nodes()
    resized.connect(func(): fitted = false)


func fit() -> void:
    var minp := Vector2(0, 0)
    var maxp := Vector2(0, 0)
    for n in nodes:
        var p: Vector2 = n["pos"]
        minp = Vector2(minf(minp.x, p.x), minf(minp.y, p.y))
        maxp = Vector2(maxf(maxp.x, p.x), maxf(maxp.y, p.y))
    var w := maxp.x - minp.x + 140.0
    var h := maxp.y - minp.y + 140.0
    zoom = clampf(minf(size.x / w, size.y / h), 0.4, 1.2)
    var center := (minp + maxp) * 0.5
    offset = size * 0.5 - center * zoom
    fitted = true


func _process(delta: float) -> void:
    t += delta
    if not visible:
        return
    if active:
        _poll_navigation(delta)
    if use_cursor and cursor_id != "":
        var node_pos: Vector2 = SkillData.node_by_id(cursor_id)["pos"]
        var target: Vector2 = size * 0.5 - node_pos * zoom
        offset = offset.lerp(target, 1.0 - exp(-9.0 * delta))
    queue_redraw()


func _shown_id() -> String:
    return cursor_id if use_cursor else hover_id


# Navigasi kursor node dengan stick / D-pad / panah, dengan pengulangan saat ditahan.
func _poll_navigation(delta: float) -> void:
    var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
    var dir := Vector2.ZERO
    if v.length() > 0.5:
        dir = Vector2(signf(v.x), 0.0) if absf(v.x) > absf(v.y) else Vector2(0.0, signf(v.y))
    if dir == Vector2.ZERO:
        nav_dir = Vector2.ZERO
        return
    if dir != nav_dir:
        nav_dir = dir
        nav_repeat = 0.3
        _move_cursor(dir)
    else:
        nav_repeat -= delta
        if nav_repeat <= 0.0:
            nav_repeat = 0.13
            _move_cursor(dir)


func _move_cursor(dir: Vector2) -> void:
    use_cursor = true
    if cursor_id == "":
        _init_cursor()
        return
    var cur: Vector2 = SkillData.node_by_id(cursor_id)["pos"]
    var best := ""
    var best_score := 1.0e12
    for n in nodes:
        var id := String(n["id"])
        if id == cursor_id:
            continue
        var v: Vector2 = Vector2(n["pos"]) - cur
        var dist := v.length()
        if dist < 1.0:
            continue
        var c := v.normalized().dot(dir)
        if c < 0.45:
            continue
        var score := dist * (1.0 + (1.0 - c) * 2.0)
        if score < best_score:
            best_score = score
            best = id
    if best != "":
        cursor_id = best


func _init_cursor() -> void:
    use_cursor = true
    var best := ""
    var best_d := 1.0e12
    var center := (size * 0.5 - offset) / zoom
    for n in nodes:
        var id := String(n["id"])
        if not GameState.is_available(id):
            continue
        var d: float = Vector2(n["pos"]).distance_to(center)
        if d < best_d:
            best_d = d
            best = id
    if best == "" and not nodes.is_empty():
        best = String(nodes[0]["id"])
    cursor_id = best


func _buy(id: String) -> void:
    var msg := GameState.buy_node(id)
    if msg != "":
        message.emit(msg)
        changed.emit()


func _input(event: InputEvent) -> void:
    if not (active and visible):
        return
    if event.is_action_pressed("ui_accept") and use_cursor and cursor_id != "":
        _buy(cursor_id)
        get_viewport().set_input_as_handled()
    elif event is InputEventJoypadButton and event.pressed:
        if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
            _zoom_at(1.0 / 1.18, size * 0.5)
        elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
            _zoom_at(1.18, size * 0.5)


func _to_screen(p: Vector2) -> Vector2:
    return offset + p * zoom


func _node_radius(kind: String) -> float:
    match kind:
        "key":
            return 20.0
        "notable":
            return 17.0
    return 13.0


func _node_at(screen: Vector2) -> String:
    var best := ""
    var best_d := 1.0e9
    for n in nodes:
        var d: float = _to_screen(n["pos"]).distance_to(screen)
        var r := _node_radius(String(n["kind"])) * zoom + 6.0
        if d < r and d < best_d:
            best_d = d
            best = String(n["id"])
    return best


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        var ev := event as InputEventMouseMotion
        if ev.relative.length() > 0.5:
            use_cursor = false
        if pressing:
            dragged += ev.relative.length()
            offset += ev.relative
        else:
            hover_id = _node_at(ev.position)
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
            _zoom_at(1.12, mb.position)
        elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
            _zoom_at(1.0 / 1.12, mb.position)
        elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
            if mb.pressed:
                use_cursor = false
                pressing = true
                dragged = 0.0
                press_pos = mb.position
            else:
                pressing = false
                if mb.button_index == MOUSE_BUTTON_LEFT and dragged < 6.0:
                    var id := _node_at(mb.position)
                    if id != "":
                        _buy(id)
                hover_id = _node_at(mb.position)


func _zoom_at(f: float, at: Vector2) -> void:
    var nz := clampf(zoom * f, 0.4, 1.7)
    var k := nz / zoom
    offset = at - (at - offset) * k
    zoom = nz


func _draw() -> void:
    if not fitted and size.x > 10.0:
        fit()
    var font := ThemeDB.fallback_font
    draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0c10"))
    # lingkaran samar sebagai latar
    for i in range(1, 8):
        draw_arc(_to_screen(Vector2.ZERO), (SkillData.BASE + float(i) * 70.0) * zoom, 0.0, TAU, 72, Color(1, 1, 1, 0.025), 1.0)

    # garis penghubung
    for n in nodes:
        var parent_id: String = n["parent"]
        var p0 := _to_screen(Vector2.ZERO) if parent_id == "ROOT" else _to_screen(SkillData.node_by_id(parent_id)["pos"])
        var p1 := _to_screen(n["pos"])
        var own := GameState.is_owned(String(n["id"]))
        var par_own := parent_id == "ROOT" or GameState.is_owned(parent_id)
        if own and par_own:
            draw_line(p0, p1, Color("#e8c35a"), maxf(2.0, 3.0 * zoom))
        elif par_own:
            draw_line(p0, p1, Color(0.62, 0.68, 0.74, 0.85), maxf(1.5, 2.0 * zoom))
        else:
            draw_line(p0, p1, Color(0.32, 0.35, 0.4, 0.8), maxf(1.0, 1.6 * zoom))

    # titik awal
    var rc := _to_screen(Vector2.ZERO)
    draw_circle(rc, 24.0 * zoom, Color(0.9, 0.75, 0.3, 0.18))
    draw_circle(rc, 15.0 * zoom, Color("#e8c35a"))
    draw_circle(rc, 9.0 * zoom, Color("#fff2b8"))

    # label jalur di ujung tiap cabang
    for b in range(SkillData.BRANCHES.size()):
        var br: Dictionary = SkillData.BRANCHES[b]
        var key_node: Dictionary = SkillData.node_by_id("%s7" % br["letter"])
        var kp: Vector2 = key_node["pos"]
        var lp := _to_screen(kp + kp.normalized() * 48.0)
        var txt: String = br["name"]
        var fs := int(clampf(15.0 * zoom + 3.0, 11.0, 24.0))
        var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_string(font, lp - Vector2(tw * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, br["color"])

    # node
    for n in nodes:
        _draw_node(n)

    _draw_tooltip(font)
    # legenda
    var ly := size.y - 22.0
    var lx := 16.0
    draw_circle(Vector2(lx + 6.0, ly), 6.0, Color("#2d6bff"))
    draw_string(font, Vector2(lx + 18.0, ly + 5.0), "Minor", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.SOFT)
    _diamond(Vector2(lx + 88.0, ly), 8.0, Color("#3fcf74"), Color("#c9ffd9"))
    draw_string(font, Vector2(lx + 102.0, ly + 5.0), "Notable", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.SOFT)
    draw_rect(Rect2(Vector2(lx + 182.0, ly - 7.0), Vector2(14, 14)), Color("#d83a4b"))
    draw_string(font, Vector2(lx + 202.0, ly + 5.0), "Keystone", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.SOFT)


func _diamond(c: Vector2, r: float, fill: Color, ring: Color) -> void:
    var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
    draw_colored_polygon(pts, fill)
    pts.append(pts[0])
    draw_polyline(pts, ring, 2.0)


func _draw_node(n: Dictionary) -> void:
    var id: String = n["id"]
    var kind: String = n["kind"]
    var c := _to_screen(n["pos"])
    var r := _node_radius(kind) * zoom
    var owned := GameState.is_owned(id)
    var avail := GameState.is_available(id)
    var hov := id == _shown_id()
    var bcol: Color = SkillData.BRANCHES[int(n["branch"])]["color"]
    var base_col := Color("#2d6bff")
    var ring_col := Color("#8fb4ff")
    if kind == "notable":
        base_col = Color("#3fcf74")
        ring_col = Color("#c9ffd9")
    elif kind == "key":
        base_col = Color("#d83a4b")
        ring_col = Color("#ffb3bb")
    var fill := base_col if owned else Color(0.05, 0.07, 0.11)
    var ring := ring_col if owned else (base_col.lightened(0.15) if avail else base_col.darkened(0.55))
    if avail:
        var pulse := 0.5 + 0.5 * sin(t * 4.0)
        draw_circle(c, r + 5.0 * zoom + pulse * 3.0, Color(base_col.r, base_col.g, base_col.b, 0.25))
    if owned:
        draw_circle(c, r + 6.0 * zoom, Color(base_col.r, base_col.g, base_col.b, 0.22))
    var w := maxf(2.0, 2.5 * zoom)
    if kind == "minor":
        draw_circle(c, r, fill)
        draw_arc(c, r, 0.0, TAU, 28, ring, w)
    elif kind == "notable":
        _diamond(c, r * 1.12, fill, ring)
    else:
        var rect := Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
        draw_rect(rect, fill)
        draw_rect(rect, ring, false, w)
    # titik warna jalur di tengah
    draw_circle(c, maxf(2.5, r * 0.28), Color(bcol.r, bcol.g, bcol.b, 1.0 if (owned or avail) else 0.4))
    if hov:
        draw_arc(c, r + 8.0 * zoom, 0.0, TAU, 28, Color(1, 1, 1, 0.9), 2.0)


func _draw_tooltip(font: Font) -> void:
    var id := _shown_id()
    if id == "":
        return
    var n: Dictionary = SkillData.node_by_id(id)
    if n.is_empty():
        return
    var kind: String = n["kind"]
    var kind_txt := "NODE MINOR"
    var kind_col := Color("#8fb4ff")
    if kind == "notable":
        kind_txt = "NOTABLE"
        kind_col = Color("#6bf0b0")
    elif kind == "key":
        kind_txt = "KEYSTONE"
        kind_col = Color("#ff7a88")
    var state_txt := ""
    var state_col := UI.SOFT
    if GameState.is_owned(id):
        state_txt = "SUDAH DIMILIKI"
        state_col = Color("#e8c35a")
    elif not GameState.is_available(id):
        state_txt = "BELUM TERHUBUNG"
        state_col = UI.DIM
    elif GameState.coins < int(n["cost"]):
        state_txt = "KOIN KURANG  (%d)" % int(n["cost"])
        state_col = UI.BAD
    else:
        if use_cursor:
            state_txt = "TEKAN [%s] UNTUK BELI  (%d koin)" % [Prompts.action_text("ui_accept"), int(n["cost"])]
        else:
            state_txt = "KLIK UNTUK BELI  (%d koin)" % int(n["cost"])
        state_col = UI.GOOD
    var box := Rect2(Vector2(size.x - 336.0, 14.0), Vector2(322.0, 132.0))
    draw_rect(box, Color(0.03, 0.04, 0.06, 0.94))
    draw_rect(box, kind_col, false, 2.0)
    draw_string(font, box.position + Vector2(14, 22), kind_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, kind_col)
    draw_string(font, box.position + Vector2(14, 46), String(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.INK)
    draw_multiline_string(font, box.position + Vector2(14, 70), String(n["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 294.0, 13, 3, UI.SOFT)
    draw_string(font, box.position + Vector2(14, 120), state_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, state_col)
