extends Area2D
const Art = preload("res://scripts/pickup_art.gd")
var kind := "coin"
var bob := 0.0
var age := 0.0
var phase := 0.0
var collected := false


# Ledakan kecil saat pickup diambil.
class Burst extends Node2D:
    const PArt = preload("res://scripts/pickup_art.gd")
    var kind := "coin"
    var life := 0.0
    var parts: Array = []

    func _ready() -> void:
        var rng := RandomNumberGenerator.new()
        rng.randomize()
        for i in range(10):
            var a := rng.randf() * TAU
            parts.append({"v": Vector2(cos(a), sin(a)) * rng.randf_range(50.0, 130.0), "s": rng.randf_range(2.0, 4.5)})
        z_index = 20

    func _process(delta: float) -> void:
        life += delta
        if life > 0.55:
            queue_free()
        queue_redraw()

    func _draw() -> void:
        var k := life / 0.55
        var col := Color(1.0, 0.85, 0.3) if kind == "coin" else (Color(1.0, 0.4, 0.55) if kind == "potion" else Color(0.5, 1.0, 0.9))
        draw_arc(Vector2.ZERO, 8.0 + k * 34.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.8 * (1.0 - k)), 2.5, true)
        for p in parts:
            var pos: Vector2 = p["v"] * life + Vector2(0.0, 60.0 * life * life)
            PArt.star4(self, pos, float(p["s"]) * (1.0 - k) + 0.5, Color(col.r, col.g, col.b, 1.0 - k))


func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    bob = randf() * TAU
    phase = randf() * TAU
    var shape := CollisionShape2D.new()
    var circle := CircleShape2D.new()
    circle.radius = 20
    shape.shape = circle
    add_child(shape)
    body_entered.connect(_on_body_entered)
    var lc := Color(1.0, 0.82, 0.3) if kind == "coin" else (Color(1.0, 0.35, 0.5) if kind == "potion" else Color(0.5, 1.0, 0.9))
    preload("res://scripts/cinematic.gd").blob(self, Vector2.ZERO, lc, 54.0 if kind != "potion" else 64.0, 0.45, 0.0, 0.2)


func _process(delta: float) -> void:
    bob += delta * 3.0
    age += delta
    if kind == "coin":
        var radius := GameState.perk("magnet")
        if radius > 0.0:
            var pl = get_tree().get_first_node_in_group("player")
            if pl != null and is_instance_valid(pl):
                var target: Vector2 = pl.global_position + Vector2(0.0, -20.0)
                if global_position.distance_to(target) < radius:
                    global_position = global_position.move_toward(target, 520.0 * delta)
    queue_redraw()


func _on_body_entered(body: Node2D) -> void:
    if collected:
        return
    if body.is_in_group("player"):
        collected = true
        if kind == "coin":
            body.collect_coin(1)
        elif kind == "potion":
            GameState.potions += 1
            body.potion_changed.emit(GameState.potions)
        elif kind == "dash":
            GameState.dash_unlocked = true
        var fx := Burst.new()
        fx.kind = kind
        fx.position = position
        get_parent().add_child.call_deferred(fx)
        queue_free()


func _draw() -> void:
    var y := sin(bob) * 4.0
    # bayangan lembut di bawah pickup
    draw_set_transform(Vector2(0.0, 24.0), 0.0, Vector2(1.0, 0.25))
    draw_circle(Vector2.ZERO, 11.0 - sin(bob) * 1.5, Color(0, 0, 0, 0.22))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    var c := Vector2(0.0, y)
    if kind == "coin":
        Art.draw_coin(self, c, 12.0, age + phase)
    elif kind == "potion":
        Art.draw_potion(self, c + Vector2(0.0, 1.0), 17.0, age + phase)
    else:
        Art.draw_dash(self, c, 14.0, age + phase)
