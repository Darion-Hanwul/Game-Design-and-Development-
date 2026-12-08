extends Node
# Pengaturan tampilan global (autoload "Settings"): layar penuh & opasitas UI. Tersimpan di user://settings.cfg.
#   F11  = layar penuh / jendela      F10 = turunkan opasitas UI 10% (0% = HUD tersembunyi, lalu kembali 100%)
signal changed

const PATH := "user://settings.cfg"

var fullscreen := false
var opacity_pct := 100   # 0..100 (kelipatan 10)


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        fullscreen = bool(cfg.get_value("display", "fullscreen", false))
        opacity_pct = clampi(int(cfg.get_value("display", "ui_opacity_pct", 100)), 0, 100)
    _apply_window()


func ui_opacity() -> float:
    return float(opacity_pct) / 100.0


func opacity_text() -> String:
    return "%d%%" % opacity_pct


func fullscreen_text() -> String:
    return "NYALA" if fullscreen else "MATI"


func toggle_fullscreen() -> void:
    fullscreen = not fullscreen
    _apply_window()
    _save()
    changed.emit()


# Turun 10% tiap tekan; setelah 0% kembali ke 100%.
func cycle_opacity() -> void:
    opacity_pct = opacity_pct - 10 if opacity_pct > 0 else 100
    _save()
    changed.emit()


# Atur langsung: d = +1 / -1 (per 10%), berhenti di 0% dan 100%.
func step_opacity(d: int) -> void:
    opacity_pct = clampi(opacity_pct + d * 10, 0, 100)
    _save()
    changed.emit()


func _apply_window() -> void:
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.load(PATH)
    cfg.set_value("display", "fullscreen", fullscreen)
    cfg.set_value("display", "ui_opacity_pct", opacity_pct)
    cfg.save(PATH)


func _unhandled_key_input(event: InputEvent) -> void:
    var k := event as InputEventKey
    if k == null or not k.pressed or k.echo:
        return
    if k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
        toggle_fullscreen()
        get_viewport().set_input_as_handled()
    elif k.keycode == KEY_F10:
        cycle_opacity()
        get_viewport().set_input_as_handled()
