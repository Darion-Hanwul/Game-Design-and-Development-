extends CanvasLayer
# Kotak dialog prolog: potret NPC, teks mengetik, lalu daftar pertanyaan yang bisa dipilih.
# Dipakai juga untuk narasi tanpa menu lewat play().
signal closed(npc_id: String)
signal topic_asked(npc_id: String, index: int, gift: Dictionary)

const UI = preload("res://scripts/ue_ui.gd")
const Art = preload("res://scripts/npc_art.gd")


class Portrait extends Control:
    const NArt = preload("res://scripts/npc_art.gd")
    var kind := ""
    var t := 0.0
    var talking := false

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _process(delta: float) -> void:
        t += delta
        queue_redraw()

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.9))
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.66, 1.0, 0.7), false, 2.0)
        if kind == "":
            return
        draw_rect(Rect2(2.0, size.y * 0.55, size.x - 4.0, size.y * 0.45 - 2.0), Color(0.08, 0.12, 0.1, 0.9))
        NArt.draw(self, kind, t, 1, talking, Vector2(size.x * 0.5, size.y - 18.0), 2.0, kind == "guard")


var active := false
var data: Dictionary = {}
var asked: Array = []
var mode := "line"          # "line" | "menu"
var lines: Array = []
var idx := 0
var after := "menu"         # "menu" | "close"
var typed := 0.0
var open_frame := -1
var root: Control
var portrait: Portrait
var name_l: Label
var role_l: Label
var body: Label
var menu_box: VBoxContainer
var hint: Control


func _ready() -> void:
    layer = 9
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.visible = false
    add_child(root)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.01, 0.02, 0.38)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(dim)
    var panel := Panel.new()
    panel.position = Vector2(60, 372)
    panel.size = Vector2(1160, 316)
    var sb := UI.box(Color(0.03, 0.04, 0.055, 0.95), Color(0.18, 0.66, 1.0, 0.8), 0, 6)
    sb.border_width_top = 3
    panel.add_theme_stylebox_override("panel", sb)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(panel)
    portrait = Portrait.new()
    portrait.position = Vector2(84, 396)
    portrait.size = Vector2(190, 268)
    root.add_child(portrait)
    name_l = UI.label("", 24, UI.GOLD, 5)
    name_l.position = Vector2(300, 392)
    root.add_child(name_l)
    role_l = UI.label("", 11, UI.ACCENT, 4)
    role_l.position = Vector2(302, 424)
    root.add_child(role_l)
    body = UI.label("", 20, UI.INK, 1)
    body.position = Vector2(300, 462)
    body.size = Vector2(880, 150)
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(body)
    menu_box = VBoxContainer.new()
    menu_box.position = Vector2(300, 452)
    menu_box.size = Vector2(880, 220)
    menu_box.add_theme_constant_override("separation", 3)
    root.add_child(menu_box)
    hint = UI.prompt_bar([[["interact"], "LANJUT"]], [], 12)
    hint.position = Vector2(1000, 650)
    root.add_child(hint)


# Percakapan dengan NPC: salam dulu, lalu menu pertanyaan.
func open(npc: Dictionary, asked_before: Array) -> void:
    data = npc
    asked = asked_before.duplicate()
    portrait.kind = String(npc.get("kind", ""))
    name_l.text = String(npc.get("name", ""))
    role_l.text = String(npc.get("role", ""))
    _begin()
    var greet: Array = npc.get("greet", [])
    if asked.is_empty() and not greet.is_empty():
        _lines(greet, "menu")
    else:
        _lines([String(npc.get("again", "..."))], "menu")


# Narasi tanpa menu pertanyaan.
func play(speaker: String, role: String, kind: String, list: Array) -> void:
    data = {"id": "narasi", "name": speaker, "role": role, "kind": kind, "topics": []}
    asked = []
    portrait.kind = kind
    name_l.text = speaker
    role_l.text = role
    _begin()
    _lines(list, "close")


func _begin() -> void:
    active = true
    open_frame = Engine.get_process_frames()
    root.visible = true
    portrait.visible = portrait.kind != ""
    _clear_menu()


func _lines(list: Array, then: String) -> void:
    lines = list
    idx = 0
    after = then
    mode = "line"
    _clear_menu()
    _show_line()


func _show_line() -> void:
    body.visible = true
    hint.visible = true
    body.text = Prompts.fmt(String(lines[idx]))
    body.visible_characters = 0
    typed = 0.0
    portrait.talking = true


func _process(delta: float) -> void:
    if not active or mode != "line":
        return
    if portrait.talking:
        typed += delta * 62.0
        body.visible_characters = int(typed)
        if int(typed) >= body.text.length():
            body.visible_characters = -1
            portrait.talking = false


func _advance() -> void:
    if portrait.talking:
        body.visible_characters = -1
        portrait.talking = false
        return
    idx += 1
    if idx < lines.size():
        _show_line()
        return
    if after == "menu":
        _show_menu()
    else:
        _close()


func _clear_menu() -> void:
    for c in menu_box.get_children():
        c.queue_free()
    menu_box.visible = false


func _show_menu() -> void:
    mode = "menu"
    body.visible = false
    hint.visible = false
    portrait.talking = false
    for c in menu_box.get_children():
        menu_box.remove_child(c)
        c.queue_free()
    menu_box.visible = true
    var head := UI.label("APA YANG INGIN KAU TANYAKAN?", 11, UI.DIM, 4)
    menu_box.add_child(head)
    var topics: Array = data.get("topics", [])
    var first: Button = null
    for i in range(topics.size()):
        var tp: Dictionary = topics[i]
        var done := asked.has(i)
        var b := UI.menu_button(("•  " if not done else "–  ") + String(tp["q"]) + ("   (sudah ditanya)" if done else ""), 880.0)
        b.custom_minimum_size = Vector2(880.0, 36.0)
        b.add_theme_font_size_override("font_size", 16)
        b.add_theme_color_override("font_color", UI.DIM if done else UI.SOFT)
        b.pressed.connect(_pick.bind(i))
        menu_box.add_child(b)
        if first == null:
            first = b
    var bye := UI.menu_button("PERGI", 880.0)
    bye.custom_minimum_size = Vector2(880.0, 36.0)
    bye.add_theme_font_size_override("font_size", 16)
    bye.pressed.connect(_close)
    menu_box.add_child(bye)
    if first != null:
        first.grab_focus()
    else:
        bye.grab_focus()


func _pick(i: int) -> void:
    var topics: Array = data.get("topics", [])
    var tp: Dictionary = topics[i]
    var first_time := not asked.has(i)
    if first_time:
        asked.append(i)
    var gift: Dictionary = {}
    if first_time and tp.has("gift"):
        gift = tp["gift"]
    topic_asked.emit(String(data.get("id", "")), i, gift)
    var ans: Array = tp["a"]
    _lines(ans, "menu")


func _close() -> void:
    active = false
    root.visible = false
    _clear_menu()
    closed.emit(String(data.get("id", "")))


func _unhandled_input(event: InputEvent) -> void:
    if not active or Engine.get_process_frames() == open_frame:
        return
    if mode == "line":
        var go := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
        var mb := event as InputEventMouseButton
        if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
            go = true
        if go:
            _advance()
            get_viewport().set_input_as_handled()
    elif mode == "menu":
        if event.is_action_pressed("ui_cancel"):
            _close()
            get_viewport().set_input_as_handled()
        elif event.is_action_pressed("interact"):
            var f := get_viewport().gui_get_focus_owner()
            if f is Button:
                (f as Button).pressed.emit()
            get_viewport().set_input_as_handled()
