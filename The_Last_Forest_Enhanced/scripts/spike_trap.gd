extends Area2D
# Jebakan duri: pelat logam berpaku dengan duri berfacet, kilau ujung, dan noda darah.
# Titik asal = tengah area (permukaan tanah berada di y = +14).
const PArt = preload("res://scripts/pickup_art.gd")

var theme_name := "forest"
var dark := false
var damage := 20
var t := 0.0
var near := 0.0
var player = null
var pal: Dictionary = {}


func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    var cs := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(62, 28)
    cs.shape = shape
    add_child(cs)
    body_entered.connect(func(body: Node2D) -> void:
        if body.is_in_group("player"):
            body.take_damage(damage)
    )
    z_index = 1
    t = randf() * 6.0
    pal = {"base": Color("#4a4458"), "light": Color("#8d89a1"), "tip": Color("#eef1f8"), "glow": Color(0.8, 0.85, 1.0), "plate": Color("#2b2833"), "blood": Color("#8a1c1c")}
    if dark:
        pal = {"base": Color("#2c3550"), "light": Color("#6f86ad"), "tip": Color("#c3d8f5"), "glow": Color(0.55, 0.75, 1.0), "plate": Color("#1b2236"), "blood": Color("#7a1c2c")}
    if theme_name == "cave":
        pal = {"base": Color("#1f4a66"), "light": Color("#3f90b8"), "tip": Color("#c4fbff"), "glow": Color(0.5, 0.97, 1.0), "plate": Color("#142b3c"), "blood": Color("#2a7a9a")}
    elif theme_name == "swamp":
        pal = {"base": Color("#3a1530"), "light": Color("#8a2f66"), "tip": Color("#ffb0c4"), "glow": Color(1.0, 0.42, 0.6), "plate": Color("#220c1c"), "blood": Color("#b0204a")}


func _process(delta: float) -> void:
    t += delta
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
    var target := 0.0
    if player != null and not player.dead:
        var dx: float = absf(player.global_position.x - global_position.x)
        var dy: float = player.global_position.y - global_position.y
        if dx < 130.0 and dy > -90.0:
            target = 1.0 - dx / 130.0
    near = move_toward(near, target, delta * 3.0)
    queue_redraw()


func _draw() -> void:
    var base: Color = pal["base"]
    var light: Color = pal["light"]
    var tip: Color = pal["tip"]
    var glow: Color = pal["glow"]
    var plate: Color = pal["plate"]
    var blood: Color = pal["blood"]
    var gy := 14.0   # permukaan tanah
    # bayangan di tanah dan remah tanah di sekitar pelat
    draw_colored_polygon(PArt.ellipse(Vector2(0.0, gy + 1.0), 40.0, 5.0, 20), Color(0, 0, 0, 0.35))
    # pelat dasar berpaku
    draw_rect(Rect2(-35.0, gy - 6.0, 70.0, 9.0), Color(0.02, 0.02, 0.03, 0.9))
    draw_rect(Rect2(-34.0, gy - 5.0, 68.0, 7.0), plate)
    draw_rect(Rect2(-34.0, gy - 5.0, 68.0, 2.0), plate.lightened(0.25))
    for bx in [-29.0, 29.0]:
        draw_circle(Vector2(bx, gy - 1.5), 2.2, Color("#0b0d12"))
        draw_circle(Vector2(bx, gy - 1.8), 1.6, plate.lightened(0.45))
        draw_rect(Rect2(bx - 0.5, gy - 2.5, 1.0, 1.0), Color(1, 1, 1, 0.6))
    # duri: 5 buah, tinggi bervariasi, tiap duri berfacet (sisi terang & gelap)
    var heights := [24.0, 33.0, 40.0, 31.0, 26.0]
    for i in range(5):
        var cx := -24.0 + float(i) * 12.0
        var h: float = float(heights[i]) + near * 3.0 * sin(t * 14.0 + float(i))
        var top := Vector2(cx + sin(float(i)) * 0.6, gy - 5.0 - h)
        var l := Vector2(cx - 6.0, gy - 5.0)
        var r := Vector2(cx + 6.0, gy - 5.0)
        var m := Vector2(cx, gy - 5.0)
        draw_colored_polygon(PackedVector2Array([l, top, m]), light)
        draw_colored_polygon(PackedVector2Array([m, top, r]), base)
        draw_polyline(PackedVector2Array([l, top, r]), Color("#0b0d18"), 1.5, true)
        draw_line(top + Vector2(0.0, 3.0), m + Vector2(-0.5, -2.0), Color(1, 1, 1, 0.25), 1.0)
        # ujung logam mengkilap + noda darah
        draw_colored_polygon(PackedVector2Array([top + Vector2(-2.2, 8.0), top, top + Vector2(2.2, 8.0)]), tip)
        if i % 2 == 0 and theme_name != "cave":
            draw_colored_polygon(PackedVector2Array([top + Vector2(-1.6, 6.0), top + Vector2(0.0, 2.0), top + Vector2(1.6, 6.0), top + Vector2(0.0, 10.0)]), blood)
        # kilau berkedip di ujung (lebih sering saat pemain mendekat)
        var tw := maxf(0.0, sin(t * (2.0 + near * 5.0) + float(i) * 1.9))
        if tw > 0.8:
            PArt.star4(self, top + Vector2(0.0, 2.0), 3.0 + tw * 2.5, Color(glow.r, glow.g, glow.b, tw))
    # cahaya lembut di ujung (tema cave & swamp berpendar)
    if theme_name == "cave" or theme_name == "swamp":
        PArt.glow(self, Vector2(0.0, gy - 26.0), 20.0, glow, 0.5 + 0.2 * sin(t * 3.0) + near * 0.5)
    # tanda bahaya: kilatan merah tipis saat pemain dekat
    if near > 0.05:
        draw_rect(Rect2(-35.0, gy - 7.0, 70.0, 2.0), Color(1.0, 0.25, 0.2, 0.55 * near))
