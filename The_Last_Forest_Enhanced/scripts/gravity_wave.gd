extends Node2D
# Gelombang gravitasi Starscourge Greatsword: melaju ke depan, melukai tiap musuh/boss yang dilewati satu kali.

var dir := 1
var dmg := 60
var speed := 640.0
var life := 0.9
var t := 0.0
var hit_ids: Array = []


func _ready() -> void:
    z_index = 8


func _process(delta: float) -> void:
    t += delta
    position.x += float(dir) * speed * delta * (1.0 - 0.4 * t / life)
    _damage()
    queue_redraw()
    if t >= life:
        queue_free()


func _damage() -> void:
    for e in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(e) or not e.has_method("take_damage"):
            continue
        var id := e.get_instance_id()
        if hit_ids.has(id):
            continue
        var d: Vector2 = e.global_position - global_position
        if absf(d.x) < 60.0 and absf(d.y) < 120.0:
            hit_ids.append(id)
            e.take_damage(dmg, global_position.x - float(dir) * 40.0)
    for b in get_tree().get_nodes_in_group("final_boss"):
        if not is_instance_valid(b) or not b.has_method("hit_test"):
            continue
        var bid := b.get_instance_id()
        if hit_ids.has(bid):
            continue
        if b.has_method("is_skill_immune") and b.is_skill_immune():
            continue
        if b.hit_test(global_position, dir, 70.0):
            hit_ids.append(bid)
            b.take_damage(dmg, global_position.x - float(dir) * 40.0)


func _draw() -> void:
    var f := float(dir)
    var a := clampf(1.0 - t / life, 0.0, 1.0)
    var n := 18
    for layer in range(3):
        var outer := PackedVector2Array()
        var inner := PackedVector2Array()
        var grow := 1.0 + 0.25 * float(2 - layer)
        for i in range(n + 1):
            var k := float(i) / float(n)
            var ang := lerpf(-1.15, 1.15, k)
            var wob := sin(t * 30.0 + k * 9.0) * 2.0
            outer.append(Vector2(cos(ang) * 74.0 * grow * f, sin(ang) * 92.0 * grow + wob))
            inner.append(Vector2((cos(ang) * 40.0 * grow - 22.0) * f, sin(ang) * 86.0 * grow))
        var poly := PackedVector2Array()
        poly.append_array(outer)
        for j in range(inner.size() - 1, -1, -1):
            poly.append(inner[j])
        var col := Color(0.7, 0.45, 1.0, a * 0.30)
        if layer == 1:
            col = Color(1.0, 0.72, 0.3, a * 0.85)
        elif layer == 2:
            col = Color(1.0, 0.96, 0.85, a)
        draw_colored_polygon(poly, col)
    for i in range(7):
        var px := -float(i) * 18.0 * f - 20.0 * f
        var py := sin(t * 12.0 + float(i) * 1.7) * 40.0
        draw_circle(Vector2(px, py), 2.6 - float(i) * 0.25, Color(1.0, 0.7, 0.3, a * 0.8))
