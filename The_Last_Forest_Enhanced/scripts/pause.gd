extends CanvasLayer
# Menu jeda: panel gelap di kiri, tombol bergaris aksen.

const UI = preload("res://scripts/ue_ui.gd")
var paused := false
var root: Control = null
var status_label: Label = null
var equip_btn: Button = null
var weapon_btn: Button = null


func _unhandled_input(event: InputEvent) -> void:
    # F5 = simpan cepat, F9 = muat cepat
    var kev := event as InputEventKey
    if kev and kev.pressed and not kev.echo:
        if kev.physical_keycode == KEY_F5:
            _save()
            get_viewport().set_input_as_handled()
            return
        if kev.physical_keycode == KEY_F9:
            _load()
            get_viewport().set_input_as_handled()
            return
    if event.is_action_pressed("pause"):
        # jangan menumpuk jika layar lain (mis. pohon kemampuan) sudah menjeda game
        if not paused and get_tree().paused:
            return
        _set_paused(not paused)
        get_viewport().set_input_as_handled()
    elif paused and event.is_action_pressed("ui_cancel"):
        _set_paused(false)
        get_viewport().set_input_as_handled()


func _set_paused(v: bool) -> void:
    paused = v
    get_tree().paused = v
    if v:
        _build()
    elif root and is_instance_valid(root):
        root.queue_free()
        root = null


func _build() -> void:
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    var dim := ColorRect.new()
    dim.color = Color(0.01, 0.015, 0.02, 0.7)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(dim)
    var side := ColorRect.new()
    side.color = Color(0.04, 0.045, 0.055, 0.96)
    side.size = Vector2(460, 720)
    root.add_child(side)
    var edge := ColorRect.new()
    edge.color = UI.ACCENT
    edge.position = Vector2(458, 0)
    edge.size = Vector2(2, 720)
    root.add_child(edge)
    var tag := UI.label("GAME  DIJEDA", 13, UI.ACCENT, 7)
    tag.position = Vector2(64, 200)
    root.add_child(tag)
    var title := UI.label("PAUSED", 64, UI.INK, 12)
    title.position = Vector2(58, 220)
    root.add_child(title)
    var resume := UI.menu_button("LANJUTKAN", 340.0)
    resume.position = Vector2(60, 320)
    root.add_child(resume)
    var save_btn := UI.menu_button("SIMPAN GAME  [F5]", 340.0)
    save_btn.position = Vector2(60, 378)
    root.add_child(save_btn)
    var load_btn := UI.menu_button("LOAD GAME  [F9]", 340.0)
    load_btn.position = Vector2(60, 436)
    load_btn.disabled = not GameState.has_run_save()
    root.add_child(load_btn)
    var menu := UI.menu_button("MENU UTAMA", 340.0)
    menu.position = Vector2(60, 494)
    root.add_child(menu)
    status_label = UI.label("", 13, UI.GOLD, 2)
    status_label.position = Vector2(60, 296)
    root.add_child(status_label)
    if GameState.armor_unlocked:
        equip_btn = UI.menu_button(_equip_text(), 420.0)
        equip_btn.position = Vector2(40, 552)
        root.add_child(equip_btn)
        equip_btn.pressed.connect(func():
            status_label.text = GameState.toggle_armor()
            equip_btn.text = _equip_text())
    if GameState.weapon_unlocked:
        weapon_btn = UI.menu_button(_weapon_text(), 420.0)
        weapon_btn.position = Vector2(40, 610)
        root.add_child(weapon_btn)
        weapon_btn.pressed.connect(func():
            status_label.text = GameState.toggle_weapon()
            weapon_btn.text = _weapon_text())
    var hint := UI.prompt_bar([[["pause"], "LANJUTKAN"], [["nav"], "NAVIGASI"], [["ui_accept"], "PILIH"]], [], 11)
    hint.position = Vector2(60, 676)
    root.add_child(hint)
    resume.pressed.connect(func(): _set_paused(false))
    save_btn.pressed.connect(_save)
    load_btn.pressed.connect(_load)
    menu.pressed.connect(func():
        get_tree().paused = false
        get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
    resume.grab_focus()


func _equip_text() -> String:
    if not GameState.armor_usable():
        return "EQUIPMENT  [NG+ SAJA]"
    return "EQUIPMENT  [%s]  [C]" % ("DIPAKAI" if GameState.armor_equipped else "DILEPAS")


func _weapon_text() -> String:
    if not GameState.weapon_usable():
        return "SENJATA  [NG+ SAJA]"
    return "SENJATA  [%s]  [V]" % ("DIPAKAI" if GameState.weapon_equipped else "DILEPAS")


func _say(msg: String) -> void:
    if status_label and is_instance_valid(status_label):
        status_label.text = msg
    var lv := get_tree().current_scene
    if lv and lv.has_method("show_message"):
        lv.show_message(msg)


# SIMPAN GAME: stage saat ini + HP, koin, potion, skill, dan equipment.
func _save() -> void:
    var lv := get_tree().current_scene
    var st := int(lv.get("stage")) if lv and lv.get("stage") != null else GameState.current_stage
    var plr := get_tree().get_first_node_in_group("player")
    var hp_now: int = int(plr.get("hp")) if plr else GameState.player_hp
    if lv and lv.get("boss_dead") == true and st == 5:
        GameState.save_game()
        _say("Progres tersimpan. (Run sudah tamat — lanjutkan lewat NEW GAME +)")
        return
    GameState.save_run(st, hp_now)
    _say("Game tersimpan di %s." % ("PROLOG" if st == 0 else "STAGE %d" % st))
    if root and is_instance_valid(root):
        var lb: Button = null
        for c in root.get_children():
            if c is Button and (c as Button).text.begins_with("LOAD GAME"):
                lb = c
        if lb:
            lb.disabled = false


# LOAD GAME: muat slot simpanan lalu mulai ulang stage tersebut.
func _load() -> void:
    var scene := GameState.continue_run()
    if scene == "":
        _say("Belum ada data simpanan untuk dimuat.")
        return
    get_tree().paused = false
    paused = false
    get_tree().change_scene_to_file(scene)
