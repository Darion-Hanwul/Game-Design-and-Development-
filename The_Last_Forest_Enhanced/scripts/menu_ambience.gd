extends Node2D
# Kelopak/daun yang tertiup angin dan debu cahaya melayang (menu utama).

@export var count := 40
@export var dust_count := 40
@export var size_mul := 1.0
@export var alpha_mul := 1.0
const PALETTE := ["#f6c9d0", "#e9b25c", "#fff1dc", "#d98a4a", "#f2d9a0"]
var petals: Array = []
var dust: Array = []
var t := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
    rng.seed = 12 + count
    for i in range(count):
        petals.append(_new_petal(true))
    for i in range(dust_count):
        dust.append({"p": Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(120.0, 640.0)), "ph": rng.randf() * TAU, "sp": rng.randf_range(0.3, 0.9), "r": rng.randf_range(1.2, 3.2)})


func _new_petal(anywhere: bool) -> Dictionary:
    var x := rng.randf_range(0.0, 1300.0) if anywhere else rng.randf_range(1300.0, 1700.0)
    return {
        "p": Vector2(x, rng.randf_range(90.0, 640.0)),
        "v": rng.randf_range(55.0, 150.0),
        "ph": rng.randf() * TAU,
        "rot": rng.randf() * TAU,
        "spin": rng.randf_range(-3.0, 3.0),
        "flip": rng.randf_range(1.5, 4.0),
        "s": rng.randf_range(3.0, 6.0),
        "c": Color(PALETTE[rng.randi() % PALETTE.size()])
    }


func _process(delta: float) -> void:
    t += delta
    for i in range(petals.size()):
        var d: Dictionary = petals[i]
        var p: Vector2 = d["p"]
        var ph: float = d["ph"]
        p.x -= float(d["v"]) * delta
        p.y += (sin(t * 1.3 + ph) * 22.0 + 8.0) * delta
        d["p"] = p
        d["rot"] = float(d["rot"]) + float(d["spin"]) * delta
        if p.x < -40.0 or p.y > 700.0:
            petals[i] = _new_petal(false)
    for dd in dust:
        var p2: Vector2 = dd["p"]
        p2.x -= 14.0 * float(dd["sp"]) * delta
        p2.y += sin(t * float(dd["sp"]) + float(dd["ph"])) * 6.0 * delta
        if p2.x < -10.0:
            p2.x = 1290.0
        dd["p"] = p2
    queue_redraw()


func _draw() -> void:
    for dd in dust:
        var p: Vector2 = dd["p"]
        var tw := 0.4 + 0.6 * pow(sin(t * float(dd["sp"]) * 1.7 + float(dd["ph"])), 2.0)
        var r: float = float(dd["r"]) * size_mul
        draw_circle(p, r * 2.6, Color(1.0, 0.88, 0.62, 0.07 * tw * alpha_mul))
        draw_circle(p, r * 0.7, Color(1.0, 0.95, 0.8, 0.55 * tw * alpha_mul))
    for d in petals:
        var p: Vector2 = d["p"]
        var s: float = float(d["s"]) * size_mul
        var rot: float = d["rot"]
        var fl := 0.3 + 0.7 * absf(sin(t * float(d["flip"]) + float(d["ph"])))
        var base: Array = [Vector2(-s, 0.0), Vector2(0.0, -s * 0.5 * fl), Vector2(s, 0.0), Vector2(0.0, s * 0.5 * fl)]
        var pts := PackedVector2Array()
        for b in base:
            var v: Vector2 = b
            pts.append(p + v.rotated(rot))
        var c: Color = d["c"]
        draw_colored_polygon(pts, Color(c.r, c.g, c.b, 0.9 * alpha_mul))
