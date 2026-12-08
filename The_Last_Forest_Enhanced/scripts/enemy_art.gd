extends RefCounted
# Sprite musuh (pixel-art). Varian warna: forest / crystal / corrupt.

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const AD = preload("res://scripts/art_data.gd")


static func draw_enemy(ci: CanvasItem, kind: String, variant: String, anim: String, t: float, facing: int, foot_y: float, progress: float = -1.0) -> void:
    if not AD.ENEMY.has(kind):
        kind = "slime"
    var info: Dictionary = AD.ENEMY[kind]
    var anims: Dictionary = info["anims"]
    if not anims.has(anim):
        anim = "idle"
    var n: int = anims[anim]
    var frame := 0
    if progress >= 0.0:
        frame = mini(int(progress * float(n)), n - 1)
    elif n > 1:
        var fps := 6.0 if anim == "idle" else (14.0 if kind == "wolf" else 10.0)
        frame = int(t * fps) % n
    var tx := SpriteAnim.tex("res://assets/enemies/%s_%s_%s.png" % [kind, variant, anim])
    var cell: Vector2 = info["cell"]
    var foot: Vector2 = info["foot"]
    SpriteAnim.draw_frame(ci, tx, frame, cell, foot, Vector2(0.0, foot_y), facing)
