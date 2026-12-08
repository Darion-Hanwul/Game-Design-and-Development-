extends RefCounted
# Sprite pahlawan (pixel-art, dihasilkan oleh tools/art_hero.py). Dua set: "hero" (katana) dan "hero_star" (Starscourge Greatsword).

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const AD = preload("res://scripts/art_data.gd")

# Animasi & frame yang terakhir digambar (dipakai overlay equipment agar menempel di kepala).
static var last_anim := "idle"
static var last_frame := 0


static func draw_hero(ci: CanvasItem, t: float, facing: int, speed_ratio: float, on_floor: bool, vy: float, attack: float, foot_y: float = 28.0, dashing: bool = false, is_heavy: bool = false, hurt: bool = false, force_anim: String = "", force_frame: int = 0, star: bool = false) -> void:
    var anims: Dictionary = AD.HERO["anims"]
    var anim := "idle"
    var frame := 0
    if force_anim != "" and anims.has(force_anim):
        anim = force_anim
        frame = clampi(force_frame, 0, int(anims[force_anim]) - 1)
    elif hurt:
        anim = "hurt"
    elif attack >= 0.0:
        anim = "heavy" if is_heavy else "attack"
        var n: int = anims[anim]
        frame = mini(int(attack * float(n)), n - 1)
    elif dashing:
        anim = "dash"
    elif not on_floor:
        anim = "jump" if vy < 0.0 else "fall"
    elif speed_ratio > 0.08:
        anim = "run"
        frame = int(t * 13.0) % int(anims["run"])
    else:
        frame = int(t * 7.0) % int(anims["idle"])
    last_anim = anim
    last_frame = frame
    var tx := SpriteAnim.tex("res://assets/%s/%s.png" % ["hero_star" if star else "hero", anim])
    var cell: Vector2 = AD.HERO["cell"]
    var foot: Vector2 = AD.HERO["foot"]
    SpriteAnim.draw_frame(ci, tx, frame, cell, foot, Vector2(0.0, foot_y), facing)
