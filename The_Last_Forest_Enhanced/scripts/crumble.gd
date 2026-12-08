extends StaticBody2D
# Platform rapuh: runtuh 0.55 dtk setelah diinjak, pulih beberapa detik kemudian.
const Earth = preload("res://scripts/earth.gd")

@export var size := Vector2(80.0, 26.0)
@export var theme_name := "cave"
var vis: Node2D
var cs: CollisionShape2D
var state := 0
var timer := 0.0
var home := Vector2.ZERO
var player = null
var cracks: Cracks


# Lapisan retakan: samar saat diam (petunjuk rapuh), makin banyak saat akan runtuh, serpihan saat jatuh.
class Cracks extends Node2D:
    var size := Vector2(80.0, 26.0)
    var progress := 0.0
    var falling := false
    var t := 0.0
    var lines: Array = []

    func _ready() -> void:
        z_index = 1
        var rng := RandomNumberGenerator.new()
        rng.seed = int(size.x * 13.0)
        for i in range(7):
            var x := rng.randf_range(6.0, size.x - 6.0)
            var pts: Array = [Vector2(x, 0.0)]
            var cur := Vector2(x, 0.0)
            for k in range(4):
                cur += Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(5.0, 9.0))
                pts.append(cur)
            lines.append({"pts": pts, "need": float(i) / 7.0})

    func _process(delta: float) -> void:
        t += delta
        queue_redraw()

    func _draw() -> void:
        # penanda halus: garis kuning-retak di tepi atas agar pemain tahu platform ini rapuh
        draw_rect(Rect2(0.0, 0.0, size.x, 2.0), Color(1.0, 0.8, 0.3, 0.28))
        var shown := 0.25 + progress * 0.75
        for ln in lines:
            if float(ln["need"]) > shown:
                continue
            var p: Array = ln["pts"]
            var pts := PackedVector2Array()
            for v in p:
                pts.append(v)
            draw_polyline(pts, Color(0.05, 0.03, 0.05, 0.85), 2.5)
            draw_polyline(pts, Color(1.0, 0.75, 0.4, 0.25 + 0.5 * progress), 1.0)
        if progress > 0.0 and not falling:
            for i in range(4):
                var dx := fmod(float(i) * 23.0 + t * 40.0, size.x)
                draw_rect(Rect2(dx, size.y + fmod(t * 90.0 + float(i) * 17.0, 24.0), 2.0, 2.0), Color(0.7, 0.6, 0.5, 0.7))
        if falling:
            for i in range(8):
                var ph := fmod(t * 1.4 + float(i) * 0.13, 1.0)
                draw_rect(Rect2(float(i) * size.x / 8.0, size.y + ph * 40.0, 4.0, 4.0), Color(0.45, 0.38, 0.32, 1.0 - ph))


func _ready() -> void:
    collision_layer = 1
    collision_mask = 0
    home = position
    cs = CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = size
    cs.shape = rect
    cs.position = size * 0.5
    add_child(cs)
    vis = Earth.new()
    vis.size = size
    vis.floating = true
    vis.with_collision = false
    vis.theme_name = theme_name
    vis.seed_value = int(home.x) % 997
    add_child(vis)
    cracks = Cracks.new()
    cracks.size = size
    add_child(cracks)


func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
    if state == 0:
        if player != null and not player.dead and player.is_on_floor():
            var px: float = player.global_position.x
            var feet: float = player.global_position.y + 28.0
            if px > global_position.x - 4.0 and px < global_position.x + size.x + 4.0 and absf(feet - global_position.y) < 6.0:
                state = 1
                timer = 0.55
    elif state == 1:
        timer -= delta
        vis.position = Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0))
        cracks.position = vis.position
        cracks.progress = 1.0 - timer / 0.55
        if timer <= 0.0:
            state = 2
            timer = 3.2
            cs.set_deferred("disabled", true)
            vis.position = Vector2.ZERO
            cracks.position = Vector2.ZERO
            cracks.falling = true
    else:
        timer -= delta
        position.y += 380.0 * delta
        vis.modulate.a = clampf(timer / 2.0, 0.0, 1.0)
        cracks.modulate.a = vis.modulate.a
        if timer <= 0.0:
            position = home
            vis.modulate.a = 1.0
            cracks.modulate.a = 1.0
            cracks.falling = false
            cracks.progress = 0.0
            cs.set_deferred("disabled", false)
            state = 0
