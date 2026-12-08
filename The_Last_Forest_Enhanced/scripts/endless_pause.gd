extends CanvasLayer
# Menu jeda sederhana untuk mini game Endless Battle (tanpa Save/Load agar cerita utama aman).
signal retry
signal menu

const UI = preload("res://scripts/ue_ui.gd")
var root: Control = null
var enabled := true


func _ready() -> void:
    layer = 20
    process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
    if not enabled:
        return
    if event.is_action_pressed("pause"):
        if root == null and get_tree().paused:
            return   # layar lain (mis. pohon kemampuan) sudah menjeda game
        _toggle(root == null)
        get_viewport().set_input_as_handled()
    elif root != null and event.is_action_pressed("ui_cancel"):
        _toggle(false)
        get_viewport().set_input_as_handled()


func _toggle(open: bool) -> void:
    get_tree().paused = open
    if open:
        _build()
    elif root != null:
        root.queue_free()
        root = null


func _build() -> void:
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    var dim := ColorRect.new()
    dim.color = Color(0.01, 0.015, 0.02, 0.72)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(dim)
    var tag := UI.label("MINI GAME", 12, UI.ACCENT, 5)
    tag.position = Vector2(480, 214)
    root.add_child(tag)
    var title := UI.label("ENDLESS BATTLE  •  JEDA", 30, UI.INK, 5)
    title.position = Vector2(478, 232)
    root.add_child(title)
    var box := VBoxContainer.new()
    box.position = Vector2(480, 296)
    box.add_theme_constant_override("separation", 2)
    root.add_child(box)
    var resume := UI.menu_button("LANJUTKAN", 320.0)
    resume.pressed.connect(func() -> void: _toggle(false))
    box.add_child(resume)
    var again := UI.menu_button("ULANGI DARI AWAL", 320.0)
    again.pressed.connect(func() -> void:
        _toggle(false)
        retry.emit()
    )
    box.add_child(again)
    var quit := UI.menu_button("KEMBALI KE MENU", 320.0)
    quit.pressed.connect(func() -> void:
        _toggle(false)
        menu.emit()
    )
    box.add_child(quit)
    var note := UI.label("Progres cerita utama tidak terpengaruh.", 12, UI.DIM, 2)
    note.position = Vector2(480, 440)
    root.add_child(note)
    resume.grab_focus()
