extends CanvasLayer
# Layar Pohon Kemampuan (tombol U). Pohon besar bergaya "passive tree": 120 node, 6 jalur.

const UI = preload("res://scripts/ue_ui.gd")
const View = preload("res://scripts/skill_tree_view.gd")

var opened := false
var status: Label
var coin_value: Label
var view: Control
var close_btn: Button


func _ready() -> void:
    layer = 30
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build()
    visible = false


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("skill_tree"):
        # jangan dibuka di atas menu jeda
        if not opened and get_tree().paused:
            return
        _set_open(not opened)
        get_viewport().set_input_as_handled()
    elif opened and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE)):
        _set_open(false)
        get_viewport().set_input_as_handled()


func _set_open(v: bool) -> void:
    opened = v
    visible = v
    view.active = v
    get_tree().paused = v
    if v:
        _refresh()


func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.01, 0.012, 0.018, 0.97)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)

    var title := UI.label("POHON KEMAMPUAN", 26, UI.INK, 6)
    title.position = Vector2(34, 18)
    add_child(title)
    var sub := UI.label("10 jalur, 180 node. PEMECAH (teal) untuk perisai Hollow King. GERHANA / SAMURAI / SHINOBI (40 node) terbuka setelah Radahn tumbang, aktif di NEW GAME +.", 12, UI.DIM, 1)
    sub.position = Vector2(36, 56)
    add_child(sub)

    coin_value = UI.label("KOIN  000", 22, UI.GOLD, 3)
    coin_value.position = Vector2(780, 22)
    add_child(coin_value)

    var reset := Button.new()
    reset.text = "RESET (refund koin)"
    reset.position = Vector2(960, 16)
    reset.size = Vector2(170, 38)
    reset.focus_mode = Control.FOCUS_NONE
    reset.pressed.connect(_on_reset)
    add_child(reset)
    close_btn = Button.new()
    close_btn.text = "TUTUP [%s]" % Prompts.action_text("skill_tree")
    close_btn.position = Vector2(1140, 16)
    close_btn.size = Vector2(110, 38)
    close_btn.focus_mode = Control.FOCUS_NONE
    close_btn.pressed.connect(func(): _set_open(false))
    add_child(close_btn)
    Prompts.mode_changed.connect(func(_p: bool): close_btn.text = "TUTUP [%s]" % Prompts.action_text("skill_tree"))

    view = View.new()
    view.position = Vector2(20, 84)
    view.size = Vector2(1240, 570)
    view.message.connect(func(m: String): status.text = m)
    view.changed.connect(_refresh)
    add_child(view)

    status = UI.label("Arahkan atau pilih node untuk melihat detail.", 13, UI.ACCENT_L, 1)
    status.position = Vector2(34, 668)
    add_child(status)
    var bar := UI.prompt_bar(
        [[["@DRAG"], "GESER"], [["@SCROLL"], "ZOOM"], [["@KLIK"], "BELI"], [["skill_tree"], "TUTUP"]],
        [[["nav"], "PILIH NODE"], [["ui_accept"], "BELI"], [["zoom"], "ZOOM"], [["ui_cancel"], "TUTUP"]], 11)
    bar.anchor_left = 1.0
    bar.anchor_right = 1.0
    bar.offset_left = -30.0
    bar.offset_right = -30.0
    bar.offset_top = 662.0
    bar.offset_bottom = 688.0
    bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    add_child(bar)
    var foot := UI.label("KOIN DIDAPAT DARI MUSUH — ULANGI STAGE UNTUK MENCARI KOIN LEBIH BANYAK", 11, UI.DIM, 2)
    foot.position = Vector2(34, 694)
    add_child(foot)


func _on_reset() -> void:
    var back := GameState.refund_all()
    status.text = "Semua node direset. %d koin dikembalikan." % back
    _refresh()


func _refresh() -> void:
    if is_instance_valid(coin_value):
        coin_value.text = "KOIN  %03d" % GameState.coins
