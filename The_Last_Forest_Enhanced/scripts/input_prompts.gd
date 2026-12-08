extends Node
# Autoload "Prompts": mendeteksi perangkat input TERAKHIR yang dipakai pemain
# (keyboard/mouse atau gamepad) dan memberi tahu seluruh UI supaya ikon tombol,
# petunjuk, dan pesan ikut berganti secara otomatis.

signal mode_changed(is_pad: bool)

enum Style { XBOX, PLAYSTATION, SWITCH }

const PAD_AXIS_THRESHOLD := 0.55
const MOUSE_MOVE_THRESHOLD := 6.0

# Aksi gabungan (beberapa tombol sekaligus). Token mentah diawali "@" (keycap teks bebas).
const VIRTUAL := {
    "move": {"kb": ["A", "D"], "pad": ["LS"]},
    "nav": {"kb": ["UP", "DOWN"], "pad": ["DPAD"]},
    "zoom": {"kb": ["@SCROLL"], "pad": ["LB", "RB"]},
}

var pad_mode := false
var style: int = Style.XBOX

var _rx := RegEx.create_from_string("\\{(\\w+)\\}")


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    Input.joy_connection_changed.connect(_on_joy_changed)


func _input(event: InputEvent) -> void:
    if event is InputEventJoypadButton:
        if event.pressed:
            _set_pad(true, event.device)
    elif event is InputEventJoypadMotion:
        if absf(event.axis_value) >= PAD_AXIS_THRESHOLD:
            _set_pad(true, event.device)
    elif event is InputEventKey:
        if event.pressed and not event.echo:
            _set_pad(false)
    elif event is InputEventMouseButton:
        if event.pressed:
            _set_pad(false)
    elif event is InputEventMouseMotion:
        if pad_mode and event.relative.length() >= MOUSE_MOVE_THRESHOLD:
            _set_pad(false)


func _on_joy_changed(_device: int, _connected: bool) -> void:
    # gamepad dicabut -> kembali ke keyboard
    if pad_mode and Input.get_connected_joypads().is_empty():
        _set_pad(false)


func _set_pad(v: bool, device: int = -1) -> void:
    var new_style := style
    if v and device >= 0:
        new_style = _style_from_name(Input.get_joy_name(device))
    if v == pad_mode and new_style == style:
        return
    pad_mode = v
    style = new_style
    # kursor mouse disembunyikan saat memakai gamepad
    Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if v else Input.MOUSE_MODE_VISIBLE
    mode_changed.emit(pad_mode)


func _style_from_name(joy_name: String) -> int:
    var n := joy_name.to_lower()
    for k in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
        if n.contains(k):
            return Style.PLAYSTATION
    for k in ["nintendo", "switch", "joy-con", "joycon", "pro controller"]:
        if n.contains(k):
            return Style.SWITCH
    return Style.XBOX


func device_label() -> String:
    if not pad_mode:
        return "KEYBOARD / MOUSE"
    match style:
        Style.PLAYSTATION:
            return "PLAYSTATION CONTROLLER"
        Style.SWITCH:
            return "SWITCH CONTROLLER"
    return "XBOX CONTROLLER"


# ------------------------------------------------------------------ token

# Daftar token ikon untuk sebuah aksi pada mode saat ini.
func tokens_for(action: String) -> Array:
    if VIRTUAL.has(action):
        return VIRTUAL[action]["pad" if pad_mode else "kb"]
    if action.begins_with("@"):
        return [action]
    if InputMap.has_action(action):
        for ev in InputMap.action_get_events(action):
            if pad_mode:
                if ev is InputEventJoypadButton:
                    return [_btn_token(ev.button_index)]
                if ev is InputEventJoypadMotion:
                    return [_axis_token(ev.axis)]
            elif ev is InputEventKey:
                return [_key_token(ev)]
    return ["?"]


func _key_token(ev: InputEventKey) -> String:
    var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
    match code:
        KEY_ESCAPE:
            return "ESC"
        KEY_SPACE:
            return "SPACE"
        KEY_ENTER, KEY_KP_ENTER:
            return "ENTER"
        KEY_UP:
            return "UP"
        KEY_DOWN:
            return "DOWN"
        KEY_LEFT:
            return "LEFT"
        KEY_RIGHT:
            return "RIGHT"
    return OS.get_keycode_string(code).to_upper()


func _btn_token(i: int) -> String:
    match i:
        JOY_BUTTON_A:
            return "FACE_S"
        JOY_BUTTON_B:
            return "FACE_E"
        JOY_BUTTON_X:
            return "FACE_W"
        JOY_BUTTON_Y:
            return "FACE_N"
        JOY_BUTTON_BACK:
            return "BACK"
        JOY_BUTTON_START:
            return "START"
        JOY_BUTTON_LEFT_STICK:
            return "L3"
        JOY_BUTTON_RIGHT_STICK:
            return "R3"
        JOY_BUTTON_LEFT_SHOULDER:
            return "LB"
        JOY_BUTTON_RIGHT_SHOULDER:
            return "RB"
        JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
            return "DPAD"
    return "BTN" + str(i)


func _axis_token(a: int) -> String:
    match a:
        JOY_AXIS_TRIGGER_LEFT:
            return "LT"
        JOY_AXIS_TRIGGER_RIGHT:
            return "RT"
        JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
            return "RS"
    return "LS"


# Teks polos sebuah token (untuk pesan/toast): "A", "Cross", "RB", "R1", ...
func token_text(tok: String) -> String:
    var s := style
    match tok:
        "FACE_S":
            return ["A", "Cross", "B"][s]
        "FACE_E":
            return ["B", "Circle", "A"][s]
        "FACE_W":
            return ["X", "Square", "Y"][s]
        "FACE_N":
            return ["Y", "Triangle", "X"][s]
        "LB":
            return ["LB", "L1", "L"][s]
        "RB":
            return ["RB", "R1", "R"][s]
        "LT":
            return ["LT", "L2", "ZL"][s]
        "RT":
            return ["RT", "R2", "ZR"][s]
        "START":
            return ["MENU", "OPTIONS", "+"][s]
        "BACK":
            return ["VIEW", "SHARE", "-"][s]
        "LS":
            return "L-Stick"
        "RS":
            return "R-Stick"
        "DPAD":
            return "D-Pad"
        "UP":
            return "Up"
        "DOWN":
            return "Down"
        "LEFT":
            return "Left"
        "RIGHT":
            return "Right"
    return tok.trim_prefix("@")


func action_text(action: String) -> String:
    var parts := PackedStringArray()
    for tok in tokens_for(action):
        parts.append(token_text(String(tok)))
    return "/".join(parts)


# Ganti {nama_aksi} di dalam teks dengan tombol yang sesuai perangkat saat ini.
# Contoh: "Parry [{parry}]" -> "Parry [F]" (keyboard) atau "Parry [RB]" (gamepad).
func fmt(text: String) -> String:
    var out := text
    for m in _rx.search_all(text):
        out = out.replace(m.get_string(0), action_text(m.get_string(1)))
    return out
