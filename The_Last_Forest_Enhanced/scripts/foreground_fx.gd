extends Node2D
# Lapisan DEPAN layar (parallax lebih cepat dari dunia): siluet rumput/akar yang bergoyang + partikel suasana
# (daun jatuh, kilau kristal, spora, debu, bara, bintik void). Memberi kesan kedalaman ala game AAA.
const PArt = preload("res://scripts/pickup_art.gd")
const W := 1280.0
const H := 720.0

var theme := "forest"
var t := 0.0
var blades: Array = []
var parts: Array = []
var rng := RandomNumberGenerator.new()

const DARK := {
    "forest": Color(0.02, 0.07, 0.04, 0.95), "cave": Color(0.01, 0.04, 0.08, 0.95), "swamp": Color(0.06, 0.015, 0.07, 0.95),
    "ruins": Color(0.02, 0.03, 0.06, 0.95), "abyss": Color(0.02, 0.01, 0.06, 0.95), "prolog": Color(0.07, 0.02, 0.03, 0.95),
}
const RIM := {
    "forest": Color(0.55, 0.95, 0.5), "cave": Color(0.5, 0.95, 1.0), "swamp": Color(1.0, 0.45, 0.8),
    "ruins": Color(0.6, 0.75, 1.0), "abyss": Color(0.5, 1.0, 0.95), "prolog": Color(1.0, 0.5, 0.35),
}
const COUNT := {"forest": 20, "cave": 34, "swamp": 32, "ruins": 24, "abyss": 30, "prolog": 38}


func _ready() -> void:
    rng.seed = 4242
    for i in range(44):
        blades.append({"x": rng.randf() * W * 1.7, "h": rng.randf_range(30.0, 88.0), "w": rng.randf_range(5.0, 12.0), "ph": rng.randf() * TAU, "lean": rng.randf_range(-0.25, 0.25)})
    for i in range(int(COUNT.get(theme, 24))):
        parts.append(_spawn(true))


func _spawn(init: bool) -> Dictionary:
    var p := {"x": rng.randf() * W, "y": rng.randf() * H if init else -10.0, "s": rng.randf_range(0.6, 1.5), "ph": rng.randf() * TAU, "vx": 0.0, "vy": 0.0}
    match theme:
        "forest":
            p["vx"] = rng.randf_range(-28.0, -8.0)
            p["vy"] = rng.randf_range(22.0, 48.0)
        "swamp", "abyss":
            p["y"] = rng.randf() * H if init else H + 10.0
            p["vy"] = -rng.randf_range(8.0, 24.0)
        "prolog":
            p["y"] = rng.randf() * H if init else H + 10.0
            p["vy"] = -rng.randf_range(30.0, 80.0)
            p["vx"] = rng.randf_range(-10.0, 20.0)
        "ruins":
            p["vx"] = rng.randf_range(6.0, 18.0)
            p["vy"] = rng.randf_range(3.0, 10.0)
        _:
            p["y"] = rng.randf() * H * 0.8
    return p


func _process(delta: float) -> void:
    t += delta
    for i in range(parts.size()):
        var p: Dictionary = parts[i]
        p["x"] = float(p["x"]) + float(p["vx"]) * delta + sin(t * 0.8 + float(p["ph"])) * 6.0 * delta
        p["y"] = float(p["y"]) + float(p["vy"]) * delta
        if float(p["y"]) < -30.0 or float(p["y"]) > H + 30.0 or float(p["x"]) < -30.0 or float(p["x"]) > W + 30.0:
            parts[i] = _spawn(false)
            if theme == "forest" or theme == "ruins":
                parts[i]["x"] = rng.randf() * (W + 200.0)
    queue_redraw()


func _draw() -> void:
    var rim: Color = RIM.get(theme, RIM["forest"])
    var dark: Color = DARK.get(theme, DARK["forest"])
    # partikel suasana
    for p in parts:
        var pos := Vector2(float(p["x"]), float(p["y"]))
        var s: float = float(p["s"])
        var ph: float = float(p["ph"])
        match theme:
            "forest":
                draw_set_transform(pos, t * 1.2 + ph, Vector2(s, s * 0.55))
                draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)]), Color(0.55, 0.8, 0.3, 0.85) if int(ph * 3.0) % 2 == 0 else Color(0.9, 0.6, 0.2, 0.85))
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            "cave":
                var a := maxf(0.0, sin(t * 1.5 + ph * 3.0))
                if a > 0.05:
                    PArt.star4(self, pos, 2.0 + 3.5 * a * s, Color(rim.r, rim.g, rim.b, a * 0.9))
            "ruins":
                draw_circle(pos, 1.4 * s, Color(0.8, 0.88, 1.0, 0.35))
            _:
                PArt.glow(self, pos, 2.0 * s, rim, 0.5 + 0.4 * sin(t * 2.0 + ph))
                draw_circle(pos, 1.6 * s, Color(rim.r, rim.g, rim.b, 0.8))
    # siluet depan: parallax mengikuti kamera, bergoyang tertiup angin
    var cam := get_viewport().get_camera_2d()
    var cx := cam.global_position.x if cam != null else 0.0
    for b in blades:
        var sx := fposmod(float(b["x"]) - cx * 1.5, W * 1.7) - 120.0
        var h: float = float(b["h"])
        var w: float = float(b["w"])
        var sway := sin(t * 1.3 + float(b["ph"])) * 7.0 * (h / 90.0) + sin(t * 0.5 + sx * 0.01) * 4.0
        var tip := Vector2(sx + float(b["lean"]) * h + sway, H - h)
        draw_colored_polygon(PackedVector2Array([Vector2(sx - w, H + 4.0), Vector2(sx + w, H + 4.0), tip]), dark)
        draw_line(Vector2(sx + w * 0.4, H), tip, Color(rim.r, rim.g, rim.b, 0.16), 1.5)
