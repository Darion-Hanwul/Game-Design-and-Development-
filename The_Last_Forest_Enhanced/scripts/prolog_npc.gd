extends Node2D
# NPC desa: menoleh ke pemain, menampilkan petunjuk [E] saat dekat, dan penanda "!" bila belum diajak bicara.
const Art = preload("res://scripts/npc_art.gd")
const UI = preload("res://scripts/ue_ui.gd")
const REACH := 130.0

var info: Dictionary = {}
var t := 0.0
var facing := -1
var near := false
var talked := false
var talking := false
var bar: Control = null
var sit := false
var sc := 1.0


func setup(d: Dictionary) -> void:
    info = d
    facing = int(d.get("facing", -1))
    sc = float(d.get("scale", 1.0))
    sit = bool(d.get("sit", false))


func _ready() -> void:
    t = randf() * 6.0
    bar = UI.prompt_bar([[["interact"], "BICARA"]], [], 12)
    bar.position = Vector2(-52.0, _top() - 56.0)
    bar.visible = false
    add_child(bar)


func _top() -> float:
    return (-92.0 if sit else -118.0) * sc


func _process(delta: float) -> void:
    t += delta
    near = false
    var pl = get_tree().get_first_node_in_group("player")
    if pl != null and is_instance_valid(pl):
        var dx: float = pl.global_position.x - global_position.x
        near = absf(dx) < REACH and not talking
        if absf(dx) < 320.0:
            facing = 1 if dx > 0.0 else -1
    bar.visible = near
    queue_redraw()


func _draw() -> void:
    Art.draw(self, String(info.get("kind", "keeper")), t, facing, talking, Vector2.ZERO, sc, sit)
    var f := ThemeDB.fallback_font
    var nm := String(info.get("name", ""))
    var ty := _top() - 6.0
    var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
    draw_rect(Rect2(-tw * 0.5 - 8.0, ty - 16.0, tw + 16.0, 22.0), Color(0.03, 0.04, 0.05, 0.72))
    draw_rect(Rect2(-tw * 0.5 - 8.0, ty + 4.0, tw + 16.0, 2.0), UI.ACCENT)
    draw_string(f, Vector2(-tw * 0.5, ty), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.INK)
    # penanda di atas nama
    var my := ty - 34.0 + sin(t * 3.0) * 3.0
    if not talked:
        draw_circle(Vector2(0.0, my), 11.0, Color(0, 0, 0, 0.55))
        draw_circle(Vector2(0.0, my), 9.0, UI.GOLD)
        draw_rect(Rect2(-1.5, my - 5.0, 3.0, 6.0), Color("#3b2a05"))
        draw_rect(Rect2(-1.5, my + 3.0, 3.0, 3.0), Color("#3b2a05"))
    else:
        draw_circle(Vector2(0.0, my), 9.0, Color(0, 0, 0, 0.5))
        draw_polyline(PackedVector2Array([Vector2(-5.0, my), Vector2(-1.5, my + 4.0), Vector2(6.0, my - 5.0)]), UI.GOOD, 2.5, true)
