extends Node2D
# Panah (archer) dan bola sihir (mage). Bisa di-PARRY: proyektil dipantulkan balik dan melukai musuh.
const PArt = preload("res://scripts/pickup_art.gd")

var kind := "arrow"      # "arrow" | "orb"
var damage := 15
var velocity := Vector2.ZERO
var homing := 0.0        # orb: sedikit membelok mengikuti pemain (rad/detik)
var friendly := false    # true setelah dipantulkan
var life := 0.0
var player = null
var trail: Array = []
var done := false


func _ready() -> void:
    z_index = 6
    add_to_group("enemy_projectiles")


func _physics_process(delta: float) -> void:
    if done:
        return
    life += delta
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
    if homing > 0.0 and not friendly and player != null and is_instance_valid(player):
        var want: float = ((player.global_position + Vector2(0.0, -26.0)) - global_position).angle()
        var cur := velocity.angle()
        velocity = Vector2.from_angle(cur + clampf(angle_difference(cur, want), -homing * delta, homing * delta)) * velocity.length()
    var prev := global_position
    global_position += velocity * delta
    trail.append(global_position)
    if trail.size() > 9:
        trail.pop_front()
    # menabrak tanah / dinding
    var q := PhysicsRayQueryParameters2D.create(prev, global_position, 1)
    var hit := get_world_2d().direct_space_state.intersect_ray(q)
    if not hit.is_empty() and not (hit["collider"] is CharacterBody2D):
        _burst()
        return
    if life > 4.0 or global_position.y > 700.0 or global_position.y < -200.0:
        queue_free()
        return
    if friendly:
        for e in get_tree().get_nodes_in_group("enemies"):
            if is_instance_valid(e) and e.has_method("take_damage") and (e as Node2D).global_position.distance_to(global_position + Vector2(0.0, 20.0)) < 46.0:
                e.take_damage(damage, global_position.x)
                _burst()
                return
    elif player != null and is_instance_valid(player):
        var c: Vector2 = player.global_position + Vector2(0.0, -24.0)
        if c.distance_to(global_position) < (20.0 if kind == "arrow" else 24.0):
            done = true
            player.take_damage(damage, global_position.x - signf(velocity.x) * 30.0, self)
            if not friendly:
                _burst()
    queue_redraw()


# Dipanggil pemain saat PERFECT PARRY: pantulkan balik, damage berlipat.
func on_parried(_by: Node) -> void:
    friendly = true
    done = false
    homing = 0.0
    velocity = -velocity * 1.35
    damage = damage * 3
    life = 0.0


func _burst() -> void:
    done = true
    var puff = load("res://scripts/fx_puff.gd")
    if puff != null:
        var fx = puff.new()
        fx.position = global_position
        fx.set("color", Color("#8fe9ff") if kind == "orb" else Color("#d9c9a0"))
        get_parent().add_child.call_deferred(fx)
    queue_free()


func _draw() -> void:
    var tint := Color("#ffe28a") if friendly else (Color("#8fe9ff") if kind == "orb" else Color("#e0463c"))
    if kind == "arrow":
        draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
        draw_line(Vector2(-40.0, 0.0), Vector2(-16.0, 0.0), Color(1, 1, 1, 0.18), 3.0)
        draw_line(Vector2(-18.0, 0.0), Vector2(8.0, 0.0), Color("#c9a36a"), 2.6)
        draw_colored_polygon(PackedVector2Array([Vector2(8.0, -4.0), Vector2(17.0, 0.0), Vector2(8.0, 4.0)]), Color("#d9dde3"))
        draw_colored_polygon(PackedVector2Array([Vector2(-18.0, 0.0), Vector2(-26.0, -5.0), Vector2(-14.0, 0.0)]), tint)
        draw_colored_polygon(PackedVector2Array([Vector2(-18.0, 0.0), Vector2(-26.0, 5.0), Vector2(-14.0, 0.0)]), tint)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    else:
        for i in range(trail.size()):
            var k := float(i) / float(maxi(trail.size(), 1))
            draw_circle(to_local(trail[i]), 3.0 + 6.0 * k, Color(tint.r, tint.g, tint.b, 0.1 + 0.25 * k))
        var pulse := 0.8 + 0.2 * sin(life * 18.0)
        PArt.glow(self, Vector2.ZERO, 11.0 * pulse, tint, 1.0)
        draw_circle(Vector2.ZERO, 10.0 * pulse, Color(tint.r, tint.g, tint.b, 0.85))
        draw_circle(Vector2.ZERO, 5.5, Color("#f2ffff"))
        PArt.sparkles(self, Vector2.ZERO, 12.0, life, tint, 3)
