extends Node
# Musik latar (autoload "Music"): crossfade antar-lagu, volume tersimpan, dan lagu kustom.
#
# Lagu bawaan: assets/music/<nama>.ogg (dibuat orisinal oleh tools/make_music.py).
# LAGU KUSTOM: taruh file di assets/music/custom/ dengan nama yang sama (mis. stage_1.ogg / .mp3 / .wav),
#   maka file itu otomatis dipakai menggantikan lagu bawaan. Nama: menu, prolog, stage_1 ... stage_6, boss_sentinel.
const DIR := "res://assets/music/"
const CUSTOM := "res://assets/music/custom/"
const EXTS := ["ogg", "mp3", "wav"]
const LEVELS := [0.0, 0.35, 0.65, 1.0]
const LEVEL_NAMES := ["MATI", "PELAN", "SEDANG", "KERAS"]
const SETTINGS := "user://settings.cfg"
# GAYA MUSIK: paket lagu orisinal bergaya berbeda (folder assets/music/<paket>/). Lagu kustom tetap paling diutamakan.
const STYLES := ["", "spirit", "melankolis", "epik", "jepang", "retro"]
const STYLE_NAMES := ["STANDAR", "SPIRIT FOREST", "MELANKOLIS", "EPIK", "JEPANG", "RETRO 8-BIT"]

var level := 2
var style := 0
var current := ""
var players: Array = []
var active := 0
var fade_tween: Tween = null


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    for i in range(2):
        var p := AudioStreamPlayer.new()
        p.volume_db = -80.0
        add_child(p)
        players.append(p)
    var cfg := ConfigFile.new()
    if cfg.load(SETTINGS) == OK:
        level = clampi(int(cfg.get_value("audio", "music_level", 2)), 0, 3)
        style = clampi(int(cfg.get_value("audio", "music_style", 0)), 0, STYLES.size() - 1)


func _db() -> float:
    var v: float = LEVELS[level]
    return -80.0 if v <= 0.001 else linear_to_db(v * 0.85)


func play(track: String, fade: float = 1.6) -> void:
    if track == current:
        return
    current = track
    var stream := _load(track)
    var old: AudioStreamPlayer = players[active]
    active = 1 - active
    var nw: AudioStreamPlayer = players[active]
    if fade_tween != null and fade_tween.is_valid():
        fade_tween.kill()
    fade_tween = create_tween().set_parallel(true)
    if stream != null:
        nw.stream = stream
        nw.volume_db = -80.0
        nw.play()
        fade_tween.tween_property(nw, "volume_db", _db(), fade)
    fade_tween.tween_property(old, "volume_db", -80.0, fade)
    fade_tween.chain().tween_callback(func() -> void:
        if old != players[active]:
            old.stop()
    )


func stop(fade: float = 1.2) -> void:
    current = ""
    if fade_tween != null and fade_tween.is_valid():
        fade_tween.kill()
    fade_tween = create_tween().set_parallel(true)
    for p in players:
        fade_tween.tween_property(p, "volume_db", -80.0, fade)


func cycle_level() -> void:
    set_level((level + 1) % LEVELS.size())


func set_level(l: int) -> void:
    level = clampi(l, 0, 3)
    var cfg := ConfigFile.new()
    cfg.load(SETTINGS)
    cfg.set_value("audio", "music_level", level)
    cfg.save(SETTINGS)
    var p: AudioStreamPlayer = players[active]
    if p.playing or current != "":
        create_tween().tween_property(p, "volume_db", _db(), 0.3)


func cycle_style() -> void:
    style = (style + 1) % STYLES.size()
    var cfg := ConfigFile.new()
    cfg.load(SETTINGS)
    cfg.set_value("audio", "music_style", style)
    cfg.save(SETTINGS)
    var again := current
    current = ""
    if again != "":
        play(again, 1.0)


func style_name() -> String:
    return String(STYLE_NAMES[style])


func level_name() -> String:
    return String(LEVEL_NAMES[level])


func _load(track: String) -> AudioStream:
    var path := ""
    for ext in EXTS:
        var c: String = CUSTOM + track + "." + ext
        if ResourceLoader.exists(c):
            path = c
            break
    if path == "" and style > 0:
        for ext in EXTS:
            var sp: String = DIR + String(STYLES[style]) + "/" + track + "." + ext
            if ResourceLoader.exists(sp):
                path = sp
                break
    if path == "":
        for ext in EXTS:
            var d: String = DIR + track + "." + ext
            if ResourceLoader.exists(d):
                path = d
                break
    if path == "":
        return null
    var s = load(path)
    if s is AudioStreamOggVorbis:
        (s as AudioStreamOggVorbis).loop = true
    elif s is AudioStreamMP3:
        (s as AudioStreamMP3).loop = true
    elif s is AudioStreamWAV:
        var w := s as AudioStreamWAV
        w.loop_mode = AudioStreamWAV.LOOP_FORWARD
        w.loop_begin = 0
        w.loop_end = int(w.data.size() / (4 if w.stereo else 2))
    return s as AudioStream
