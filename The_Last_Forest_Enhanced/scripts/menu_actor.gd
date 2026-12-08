extends Node2D
# Tokoh hiasan untuk menu utama.

const HeroArt = preload("res://scripts/hero_art.gd")
const EnemyArt = preload("res://scripts/enemy_art.gd")

@export var kind := "hero"
@export var facing := 1
@export var seed_id := 0
var t := 0.0


func _ready() -> void:
    t = float(seed_id) * 0.7


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _draw() -> void:
    if kind == "hero":
        HeroArt.draw_hero(self, t, facing, 0.0, true, 0.0, -1.0, 0.0)
    else:
        EnemyArt.draw_enemy(self, kind, "forest", "idle", t, facing, 0.0)
