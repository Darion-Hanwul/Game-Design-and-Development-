extends Control
# Menu utama SINEMATIK (gaya Ghost of Tsushima): hanya sebuah katana tertancap di hamparan rumput saat senja.
# Rumput bergoyang oleh angin (shader), kain merah berkibar, kelopak & debu melayang, kilau menyapu bilah,
# kamera menarik mundur perlahan lalu mendorong maju sangat pelan. Aset dibuat oleh tools/art_menu.py.

const UI = preload("res://scripts/ue_ui.gd")
const MenuArt = preload("res://scripts/menu_art_data.gd")
const Ambience = preload("res://scripts/menu_ambience.gd")
const SwordFx = preload("res://scripts/menu_sword.gd")
const ParrySfx = preload("res://scripts/parry_sfx.gd")

const A := "res://assets/menu/"
const SWORD_POS := Vector2(805.0, 616.0)   # titik bilah masuk tanah (koordinat layar)
const SWORD_SCALE := 0.9
const SUN_POS := Vector2(1010.0, 352.0)
const CAM_PIVOT := Vector2(810.0, 400.0)
const INTRO_LEN := 7.0

# Goyangan rumput: UV digeser horizontal, makin besar ke atas, dengan dua gelombang angin.
const WIND_SHADER := """
shader_type canvas_item;
uniform float strength = 0.004;
uniform float speed = 1.0;
uniform float freq = 6.0;
uniform float phase = 0.0;
void fragment() {
    float h = clamp(1.0 - UV.y, 0.0, 1.0);
    float w1 = sin(TIME * speed + UV.x * freq + UV.y * 2.0 + phase);
    float w2 = sin(TIME * speed * 0.53 + UV.x * freq * 0.37 + phase * 1.7);
    float off = (w1 * 0.6 + w2 * 0.4) * strength * (0.35 + h);
    COLOR = texture(TEXTURE, UV + vec2(off, 0.0));
}
"""

var world: Node2D
var layers: Array = []
var rays: Array = []
var mists: Array = []
var sun_glow: Sprite2D
var sun_core: Sprite2D
var ui_root: Control
var wind_player: AudioStreamPlayer
var fade: ColorRect
var t := 0.0
var intro := 0.0
var start_btn: Button
var load_btn: Button
var ngp_btn: Button
var equip_btn: Button
var weapon_btn: Button
var stage_btn: Button
var controls_btn: Button
var quit_btn: Button
var back_btn: Button
var menu_box: Control
var page_main: VBoxContainer
var page_play: VBoxContainer
var page_option: VBoxContainer
var page_diff: VBoxContainer
var page_mini: VBoxContainer
var music_btn: Button
var style_btn: Button
var fs_btn: Button
var op_btn: Button
var new_btn: Button
var save_btn: Button
var current_page: VBoxContainer
var controls_panel: Control
var device_label: Label
var desc_label: Label
var title_line: ColorRect
var bar_top: ColorRect
var bar_bot: ColorRect
var starting := false


func _ready() -> void:
    Music.play("menu", 2.5)
    UI.add_env(self)
    preload("res://scripts/cinematic.gd").apply(self, "menu", false)
    _build_world()
    _build_shade()
    ui_root = Control.new()
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_root.modulate.a = 0.0
    add_child(ui_root)
    _build_title()
    _build_menu()
    _build_controls_panel()
    _build_footer()
    _build_bars()

    wind_player = AudioStreamPlayer.new()
    wind_player.stream = ParrySfx.wind()
    wind_player.volume_db = -14.0
    add_child(wind_player)
    wind_player.play()

    fade = ColorRect.new()
    fade.color = Color(0, 0, 0, 1)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fade)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(fade, "color:a", 0.0, 2.2)
    tw.tween_property(bar_top, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_property(bar_bot, "position:y", 684.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_property(ui_root, "modulate:a", 1.0, 1.8).set_delay(2.6)
    tw.tween_property(title_line, "size:x", 300.0, 1.4).set_delay(3.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ dunia (lapisan parallax)

func _spr(file: String, pos: Vector2, sc: float) -> Sprite2D:
    var s := Sprite2D.new()
    var tex: Texture2D = load(A + file)
    s.texture = tex
    s.centered = false
    s.position = pos
    s.scale = Vector2(sc, sc)
    s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    return s


func _reg(n: Node2D, par: Vector2) -> void:
    layers.append({"n": n, "b": n.position, "p": par})


func _wind_mat(strength: float, speed: float, freq: float, phase: float) -> ShaderMaterial:
    var sh := Shader.new()
    sh.code = WIND_SHADER
    var m := ShaderMaterial.new()
    m.shader = sh
    m.set_shader_parameter("strength", strength)
    m.set_shader_parameter("speed", speed)
    m.set_shader_parameter("freq", freq)
    m.set_shader_parameter("phase", phase)
    return m


func _mist(y: float, h: float, a: float) -> void:
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
    grad.colors = PackedColorArray([Color(1.0, 0.82, 0.62, 0.0), Color(1.0, 0.82, 0.62, a), Color(1.0, 0.82, 0.62, 0.0)])
    var gt := GradientTexture2D.new()
    gt.gradient = grad
    gt.fill = GradientTexture2D.FILL_LINEAR
    gt.fill_from = Vector2(0.0, 0.0)
    gt.fill_to = Vector2(0.0, 1.0)
    gt.width = 8
    gt.height = 128
    var tr := TextureRect.new()
    tr.texture = gt
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.position = Vector2(-260.0, y)
    tr.size = Vector2(1800.0, h)
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    world.add_child(tr)
    mists.append(tr)


func _build_world() -> void:
    world = Node2D.new()
    add_child(world)
    var sky := _spr("sky.png", Vector2(-210.0, -205.0), 1.0)
    world.add_child(sky)
    _reg(sky, Vector2(4.0, 2.0))
    # matahari rendah: cahaya besar + inti terang (additive, ikut bloom)
    sun_glow = Sprite2D.new()
    sun_glow.texture = UI.radial_texture(Color(1.0, 0.82, 0.5, 0.8), Color(1.0, 0.55, 0.25, 0.0), 0.0, 1.0)
    sun_glow.position = SUN_POS
    sun_glow.scale = Vector2(5.4, 4.0)
    sun_glow.material = UI.additive()
    world.add_child(sun_glow)
    sun_core = Sprite2D.new()
    sun_core.texture = UI.radial_texture(Color(1.0, 0.97, 0.85, 1.0), Color(1.0, 0.8, 0.5, 0.0), 0.0, 0.55)
    sun_core.position = SUN_POS
    sun_core.scale = Vector2(0.9, 0.9)
    sun_core.material = UI.additive()
    world.add_child(sun_core)
    var mt := _spr("mountains.png", Vector2(-260.0, 175.0), 1.0)
    world.add_child(mt)
    _reg(mt, Vector2(8.0, 3.0))
    var hl := _spr("hills.png", Vector2(-260.0, 300.0), 1.0)
    world.add_child(hl)
    _reg(hl, Vector2(12.0, 4.0))
    _mist(350.0, 110.0, 0.40)
    var gr := _spr("ground.png", Vector2(-60.0, 408.0), 1.0)
    world.add_child(gr)
    _reg(gr, Vector2(18.0, 6.0))
    var gf := _spr("grass_far.png", Vector2(-60.0, 395.0), 0.5)
    gf.material = _wind_mat(0.0035, 0.9, 7.0, 0.0)
    world.add_child(gf)
    _reg(gf, Vector2(16.0, 5.0))
    var gm := _spr("grass_mid.png", Vector2(-60.0, 455.0), 0.5)
    gm.material = _wind_mat(0.0055, 1.1, 6.0, 1.3)
    world.add_child(gm)
    _reg(gm, Vector2(22.0, 7.0))
    _add_ambience(26, 22, 0.6, 0.55)
    _build_sword()
    var gn := _spr("grass_near.png", Vector2(-60.0, 470.0), 0.5)
    gn.material = _wind_mat(0.0075, 1.25, 5.0, 2.1)
    world.add_child(gn)
    _reg(gn, Vector2(34.0, 10.0))
    _mist(520.0, 140.0, 0.16)
    _add_ambience(22, 18, 1.5, 1.0)
    for i in range(5):
        var ang := deg_to_rad(158.0 + float(i) * 9.0)
        var w := deg_to_rad(2.4 + float(i % 3))
        var ray := Polygon2D.new()
        ray.polygon = PackedVector2Array([SUN_POS, SUN_POS + Vector2(cos(ang - w), sin(ang - w)) * 1500.0, SUN_POS + Vector2(cos(ang + w), sin(ang + w)) * 1500.0])
        ray.color = Color(1.0, 0.86, 0.6, 0.05)
        ray.material = UI.additive()
        world.add_child(ray)
        rays.append(ray)


func _add_ambience(c: int, d: int, size_mul: float, alpha_mul: float) -> void:
    var amb := Ambience.new()
    amb.count = c
    amb.dust_count = d
    amb.size_mul = size_mul
    amb.alpha_mul = alpha_mul
    world.add_child(amb)


func _build_sword() -> void:
    var box := Node2D.new()
    box.position = SWORD_POS
    box.scale = Vector2(SWORD_SCALE, SWORD_SCALE)
    world.add_child(box)
    var gx: float = MenuArt.SWORD_GROUND_X
    var gy: float = MenuArt.SWORD_GROUND_Y
    var sw := _spr("sword.png", Vector2(-gx, -gy), 0.5)
    box.add_child(sw)
    var rib := Node2D.new()
    rib.set_script(SwordFx)
    rib.set("mode", "ribbon")
    rib.position = Vector2(-gx, -gy)
    box.add_child(rib)
    var gl := Node2D.new()
    gl.set_script(SwordFx)
    gl.set("mode", "glint")
    gl.position = Vector2(-gx, -gy)
    gl.material = UI.additive()
    box.add_child(gl)
    var mound := _spr("mound.png", Vector2(-60.0, -16.0), 0.5)
    box.add_child(mound)
    _reg(box, Vector2(26.0, 8.0))


func _build_shade() -> void:
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.58])
    grad.colors = PackedColorArray([Color(0.015, 0.02, 0.03, 0.8), Color(0.015, 0.02, 0.03, 0.0)])
    var gt := GradientTexture2D.new()
    gt.gradient = grad
    gt.fill_from = Vector2(0.0, 0.0)
    gt.fill_to = Vector2(1.0, 0.0)
    gt.width = 512
    gt.height = 4
    var tr := TextureRect.new()
    tr.texture = gt
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(tr)
    var vr := TextureRect.new()
    vr.texture = UI.radial_texture(Color(0, 0, 0, 0), Color(0.0, 0.01, 0.02, 0.6), 0.5, 1.0)
    vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vr.stretch_mode = TextureRect.STRETCH_SCALE
    vr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(vr)


func _process(delta: float) -> void:
    t += delta
    intro = minf(1.0, intro + delta / INTRO_LEN)
    var m := get_viewport().get_mouse_position()
    var mx := clampf(m.x / 1280.0 - 0.5, -0.5, 0.5)
    var my := clampf(m.y / 720.0 - 0.5, -0.5, 0.5)
    for l in layers:
        var n: Node2D = l["n"]
        var b: Vector2 = l["b"]
        var p: Vector2 = l["p"]
        n.position = b + Vector2(-mx * p.x + sin(t * 0.11) * p.x * 0.25, -my * p.y)
    # kamera: mulai dekat lalu menarik mundur, kemudian dorong maju sangat pelan
    var ease_in := 1.0 - pow(1.0 - intro, 3.0)
    var zoom := lerpf(1.2, 1.0, ease_in) + 0.03 * (1.0 - exp(-maxf(0.0, t - INTRO_LEN) * 0.03))
    world.scale = Vector2(zoom, zoom)
    world.position = CAM_PIVOT * (1.0 - zoom)
    for i in range(rays.size()):
        var r: Polygon2D = rays[i]
        var c := r.color
        c.a = 0.04 + 0.035 * sin(t * 0.7 + float(i) * 1.7)
        r.color = c
    sun_glow.modulate.a = 0.85 + 0.15 * sin(t * 0.8)
    for i in range(mists.size()):
        var tr: TextureRect = mists[i]
        tr.position.x = -260.0 + sin(t * 0.05 + float(i) * 2.0) * 50.0


func _build_title() -> void:
    var tag := UI.label("A  2D  ACTION  ADVENTURE", 14, UI.ACCENT, 7)
    tag.position = Vector2(98, 92)
    ui_root.add_child(tag)
    var l1 := UI.label("THE LAST", 38, UI.SOFT, 18)
    l1.position = Vector2(94, 114)
    ui_root.add_child(l1)
    var l2 := UI.label("FOREST", 104, UI.INK, 8)
    l2.position = Vector2(86, 142)
    ui_root.add_child(l2)
    var edition := UI.label("THE ECLIPSE EDITION", 11, Color("#d9a46d"), 4)
    edition.position = Vector2(100, 292)
    ui_root.add_child(edition)
    title_line = ColorRect.new()
    title_line.color = UI.ACCENT
    title_line.position = Vector2(98, 318)
    title_line.size = Vector2(0, 2)
    ui_root.add_child(title_line)
    var sub := UI.label("Setiap legenda dimulai dari kehancuran.", 14, UI.DIM, 3)
    sub.position = Vector2(98, 334)
    ui_root.add_child(sub)


func _page() -> VBoxContainer:
    var p := VBoxContainer.new()
    p.add_theme_constant_override("separation", 2)
    p.visible = false
    menu_box.add_child(p)
    return p


func _btn(page: VBoxContainer, text: String, handler: Callable, desc: String = "") -> Button:
    var b := UI.menu_button(text)
    b.custom_minimum_size.y = 38.0
    page.add_child(b)
    b.pressed.connect(handler)
    if desc != "":
        _describe(b, desc)
    return b


func _build_menu() -> void:
    menu_box = Control.new()
    menu_box.position = Vector2(96, 372)
    ui_root.add_child(menu_box)
    desc_label = UI.label("", 13, UI.DIM, 2)
    desc_label.position = Vector2(98, 628)
    ui_root.add_child(desc_label)
    page_main = _page()
    page_play = _page()
    page_option = _page()
    page_diff = _page()
    page_mini = _page()

    # ---- halaman utama: sederhana, hanya tiga tombol
    start_btn = _btn(page_main, "MULAI GAME", func(): _show_page(page_play), "Petualangan baru, lanjutkan, simpan, New Game +, atau pilih stage.")
    _btn(page_main, "MINI GAME", func(): _show_page(page_mini), "Tantangan di luar cerita utama.")
    _btn(page_main, "OPTION", func(): _show_page(page_option), "Kontrol permainan dan equipment.")
    quit_btn = _btn(page_main, "KELUAR", func(): get_tree().quit(), "Tutup game.")

    # ---- MULAI GAME
    var has_save := GameState.has_run_save()
    new_btn = _btn(page_play, "PETUALANGAN BARU", func(): _show_page(page_diff), "Pilih tingkat kesulitan, lalu mulai dari Prolog (data skill lama direset).")
    load_btn = _btn(page_play, "LOAD GAME", _load, ("Lanjutkan: " + GameState.save_summary()) if has_save else "Belum ada petualangan tersimpan.")
    load_btn.disabled = not has_save
    save_btn = _btn(page_play, "SAVE GAME", _save_game, "Simpan progres (koin, skill, equipment). Saat bermain, simpan di mana saja lewat menu jeda.")
    save_btn.disabled = not has_save
    ngp_btn = _btn(page_play, "NEW GAME +", _start_ng_plus, "Ulang dari Stage 1 dengan skill & equipment — musuh +60% HP, damage +30%." if GameState.finished else "Tamatkan game (kalahkan Starscourge Radahn) untuk membuka New Game +.")
    ngp_btn.disabled = not GameState.finished
    stage_btn = _btn(page_play, "PILIH STAGE", _open_stage_select, "Ulangi stage mana pun tanpa mulai dari awal." if GameState.finished else "Terbuka setelah game tamat.")
    stage_btn.disabled = not GameState.finished
    _btn(page_play, "KEMBALI", func(): _show_page(page_main), "")

    # ---- PILIH KESULITAN (menambah damage dan kecerdasan musuh)
    var dnames: Array = GameState.DIFF_NAMES
    var ddesc := [
        "Damage musuh -30%, AI lebih lambat bereaksi. Santai menikmati cerita.",
        "Pengalaman standar.",
        "Damage musuh +45%. AI lebih cepat, sering menghindar dan menyerang beruntun.",
        "Damage musuh x2. Deteksi luas, jeda serangan sangat singkat, boss membaca kebiasaanmu.",
        "Damage musuh x3.2 dan AI paling cerdas. Satu kesalahan bisa jadi yang terakhir.",
    ]
    for i in range(dnames.size()):
        var db := _btn(page_diff, String(dnames[i]), _start_diff.bind(i), String(ddesc[i]))
        if i == 3:
            db.add_theme_color_override("font_color", Color("#ffb45c"))
        elif i == 4:
            db.add_theme_color_override("font_color", UI.BAD)
    _btn(page_diff, "KEMBALI", func(): _show_page(page_play), "")

    # ---- MINI GAME (tidak termasuk cerita utama)
    _btn(page_mini, "CHALLENGE: ENDLESS BATTLE", _start_endless, "Bertahan dari gelombang musuh tanpa akhir. Progres cerita tidak berubah.  " + _endless_record())
    _btn(page_mini, "KEMBALI", func(): _show_page(page_main), "")

    # ---- OPTION
    controls_btn = _btn(page_option, "KONTROL", func(): _show_controls(true), "Lihat tombol permainan (keyboard / gamepad).")
    music_btn = _btn(page_option, "MUSIK:  " + Music.level_name(), _cycle_music, "Volume musik latar. Ingin lagu game favoritmu? Taruh file di assets/music/custom/ (lihat README).")
    style_btn = _btn(page_option, "GAYA MUSIK:  " + Music.style_name(), _cycle_style, "Ganti suasana lagu: STANDAR, SPIRIT FOREST, MELANKOLIS, EPIK, JEPANG (koto & shakuhachi), RETRO 8-BIT. Semua orisinal.")
    fs_btn = _btn(page_option, "LAYAR PENUH:  " + Settings.fullscreen_text(), _toggle_fs, "Layar penuh / jendela. Pintasan di mana saja: F11 (atau Alt+Enter).")
    op_btn = _btn(page_option, "OPASITAS UI:  " + Settings.opacity_text(), _cycle_op, "Ketebalan HUD saat bermain, 0% - 100%. Tekan = turun 10% (0% menyembunyikan HUD), panah kiri/kanan = atur 10%. Saat bermain: F10.")
    op_btn.gui_input.connect(func(ev: InputEvent) -> void:
        if ev.is_action_pressed("ui_left"):
            Settings.step_opacity(-1)
            op_btn.accept_event()
        elif ev.is_action_pressed("ui_right"):
            Settings.step_opacity(1)
            op_btn.accept_event()
    )
    if GameState.armor_unlocked:
        equip_btn = _btn(page_option, _equip_text(), _toggle_equip, "Pakai / lepas Starscourge Radahn Set (hanya New Game +).")
    if GameState.weapon_unlocked:
        weapon_btn = _btn(page_option, _weapon_text(), _toggle_weapon, "Pakai / lepas Starscourge Greatsword (hanya New Game +).")
    _btn(page_option, "KEMBALI", func(): _show_page(page_main), "")
    # halaman Option padat: tombol dirapatkan agar tidak menimpa keterangan di bawah
    page_option.add_theme_constant_override("separation", 0)
    for c in page_option.get_children():
        (c as Control).custom_minimum_size.y = 30.0
        (c as Button).add_theme_font_size_override("font_size", 17)
    Settings.changed.connect(func() -> void:
        fs_btn.text = "LAYAR PENUH:  " + Settings.fullscreen_text()
        op_btn.text = "OPASITAS UI:  " + Settings.opacity_text()
    )
    _show_page(page_main)


func _show_page(p: VBoxContainer) -> void:
    current_page = p
    for pg in [page_main, page_play, page_option, page_diff, page_mini]:
        (pg as VBoxContainer).visible = pg == p
    desc_label.text = ""
    for c in p.get_children():
        var b := c as Button
        if b != null and not b.disabled:
            b.grab_focus()
            break


func _unhandled_input(event: InputEvent) -> void:
    if starting or not event.is_action_pressed("ui_cancel"):
        return
    if controls_panel.visible:
        _show_controls(false)
    elif current_page == page_diff:
        _show_page(page_play)
    elif current_page != page_main:
        _show_page(page_main)
    else:
        return
    get_viewport().set_input_as_handled()


func _toggle_fs() -> void:
    Settings.toggle_fullscreen()


func _cycle_op() -> void:
    Settings.cycle_opacity()


func _cycle_music() -> void:
    Music.cycle_level()
    music_btn.text = "MUSIK:  " + Music.level_name()


func _cycle_style() -> void:
    Music.cycle_style()
    style_btn.text = "GAYA MUSIK:  " + Music.style_name()


func _save_game() -> void:
    GameState.save_game()
    desc_label.text = "Progres tersimpan. " + GameState.save_summary()


func _describe(btn: Button, text: String) -> void:
    btn.focus_entered.connect(func(): desc_label.text = text)
    btn.mouse_entered.connect(func(): desc_label.text = text)


func _build_controls_panel() -> void:
    controls_panel = VBoxContainer.new()
    controls_panel.position = Vector2(96, 360)
    controls_panel.add_theme_constant_override("separation", 7)
    controls_panel.visible = false
    ui_root.add_child(controls_panel)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 16)
    head.add_child(UI.label("KONTROL", 14, UI.ACCENT, 7))
    device_label = UI.label(Prompts.device_label(), 11, UI.DIM, 4)
    head.add_child(device_label)
    controls_panel.add_child(head)
    Prompts.mode_changed.connect(func(_p: bool): device_label.text = Prompts.device_label())
    # ikon tombol berganti otomatis antara keyboard dan gamepad
    var rows := [
        ["move", "Bergerak"],
        ["jump", "Lompat"],
        ["attack", "Serang — kombo 3 tebasan (tekan berulang)"],
        ["heavy_attack", "Serangan berat — angkat lalu hantam"],
        ["potion", "Pakai potion"],
        ["heal", "Heal alam (mulai Stage 3)"],
        ["dash", "Dash (terbuka setelah Stage 1)"],
        ["parry", "Parry — tap tepat = tangkisan sempurna lalu serang (riposte)"],
        ["rage", "Rage (setelah kill cukup)"],
        ["skill_tree", "Pohon kemampuan"],
        ["pause", "Jeda"],
        ["nav", "Navigasi menu"],
        ["ui_accept", "Pilih"]
    ]
    for r in rows:
        var h := HBoxContainer.new()
        h.add_theme_constant_override("separation", 10)
        var keys := HBoxContainer.new()
        keys.custom_minimum_size = Vector2(110, 26)
        keys.add_child(UI.glyph(String(r[0])))
        h.add_child(keys)
        var l := UI.label(str(r[1]), 15, UI.SOFT, 1)
        l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(l)
        controls_panel.add_child(h)
    back_btn = UI.menu_button("KEMBALI", 300.0)
    back_btn.pressed.connect(func(): _show_controls(false))
    controls_panel.add_child(back_btn)


func _show_controls(show_it: bool) -> void:
    controls_panel.visible = show_it
    menu_box.visible = not show_it
    desc_label.visible = not show_it
    if show_it:
        back_btn.grab_focus()
    else:
        controls_btn.grab_focus()


func _build_footer() -> void:
    var f := UI.label("THE ECLIPSE EDITION   •   GODOT 4.7", 11, UI.DIM, 3)
    f.position = Vector2(98, 652)
    ui_root.add_child(f)
    var bar := UI.prompt_bar([[["nav"], "NAVIGASI"], [["ui_accept"], "PILIH"]], [], 11)
    bar.anchor_left = 1.0
    bar.anchor_right = 1.0
    bar.offset_left = -96.0
    bar.offset_right = -96.0
    bar.offset_top = 642.0
    bar.offset_bottom = 668.0
    bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    ui_root.add_child(bar)


func _build_bars() -> void:
    bar_top = ColorRect.new()
    bar_top.color = Color.BLACK
    bar_top.size = Vector2(1280, 36)
    bar_top.position = Vector2(0, -36)
    bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bar_top)
    bar_bot = ColorRect.new()
    bar_bot.color = Color.BLACK
    bar_bot.size = Vector2(1280, 36)
    bar_bot.position = Vector2(0, 720)
    bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bar_bot)


func _endless_record() -> String:
    var cfg := ConfigFile.new()
    if cfg.load("user://endless.cfg") == OK:
        return "Rekor: gelombang %d • skor %d" % [int(cfg.get_value("endless", "best_wave", 0)), int(cfg.get_value("endless", "best_score", 0))]
    return "Belum ada rekor."


func _start_endless() -> void:
    if starting:
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.5)
    await tw.finished
    get_tree().change_scene_to_file("res://scenes/endless.tscn")


func _start_diff(d: int) -> void:
    if starting:
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.5)
    await tw.finished
    GameState.reset_run()
    GameState.difficulty = d
    get_tree().change_scene_to_file("res://scenes/prolog.tscn")


func _equip_text() -> String:
    if not GameState.armor_usable():
        return "EQUIPMENT  [NG+ SAJA]"
    return "EQUIPMENT  [%s]" % ("DIPAKAI" if GameState.armor_equipped else "DILEPAS")


func _weapon_text() -> String:
    if not GameState.weapon_usable():
        return "SENJATA  [NG+ SAJA]"
    return "SENJATA  [%s]" % ("DIPAKAI" if GameState.weapon_equipped else "DILEPAS")


func _toggle_weapon() -> void:
    var msg := GameState.toggle_weapon()
    weapon_btn.text = _weapon_text()
    desc_label.text = msg


func _toggle_equip() -> void:
    var msg := GameState.toggle_armor()
    equip_btn.text = _equip_text()
    desc_label.text = msg


func _load() -> void:
    if starting:
        return
    var scene := GameState.continue_run()
    if scene == "":
        desc_label.text = "Tidak ada petualangan yang bisa dilanjutkan."
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.5)
    await tw.finished
    get_tree().change_scene_to_file(scene)


func _start_ng_plus() -> void:
    if starting:
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.5)
    await tw.finished
    GameState.start_new_game_plus()
    get_tree().change_scene_to_file("res://scenes/stage_1.tscn")


func _open_stage_select() -> void:
    if starting:
        return
    starting = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.4)
    await tw.finished
    get_tree().change_scene_to_file("res://scenes/stage_select.tscn")
