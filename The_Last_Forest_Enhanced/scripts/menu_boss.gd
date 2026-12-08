extends Node2D
# Hiasan menu utama: Starscourge Radahn di atas Maliketh (sprite rig resolusi tinggi), menghadap pahlawan.

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const AD = preload("res://scripts/art_data.gd")
const S := 0.62
var t := 0.0


func _process(delta: float) -> void:
    t += delta
    queue_redraw()


func _p(part_name: String, pivot: Vector2, pos: Vector2, rot: float, mod: Color = Color.WHITE) -> void:
    var tex: Texture2D = SpriteAnim.tex("res://assets/bosses/%s.png" % part_name)
    # menghadap KIRI: cermin horizontal
    SpriteAnim.draw_part(self, tex, pivot, Vector2(-pos.x, pos.y) * S, -rot, mod, Vector2(-S, S))


func _draw() -> void:
    var M: Dictionary = AD.BOSS2["mal"]
    var R: Dictionary = AD.BOSS2["rad"]
    var bob := sin(t * 1.3) * 2.0
    var origin := Vector2(-220.0, -300.0 + bob)
    var anchor: Vector2 = M["leg_anchor"]
    var lf: Vector2 = M["leg_f"]
    var lb: Vector2 = M["leg_b"]
    draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.12))
    draw_circle(Vector2.ZERO, 190.0, Color(0, 0, 0, 0.4))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    _p("mal_leg_b", anchor, origin + lb + Vector2(-22, 0), 0.1, Color(0.6, 0.58, 0.68))
    _p("mal_leg_f", anchor, origin + lf + Vector2(-20, 0), -0.12, Color(0.6, 0.58, 0.68))
    _p("mal_body", Vector2.ZERO, origin, 0.0)
    _p("mal_leg_b", anchor, origin + lb, -0.05)
    _p("mal_leg_f", anchor, origin + lf, 0.1)
    var mp: Vector2 = M["mane_pos"]
    _p("mal_mane", Vector2(M["mane_anchor"]), origin + mp, sin(t * 2.4) * 0.08)
    var saddle: Vector2 = origin + Vector2(M["saddle"])
    var piv: Vector2 = R["torso_pivot"]
    var sway := sin(t * 1.4) * 0.02
    var ap: Vector2 = R["arm_pivot"]
    var hp: Vector2 = R["hand"]
    var sp: Vector2 = R["sword_pivot"]
    # lengan belakang + pedang terangkat
    var shb: Vector2 = saddle + (Vector2(R["sh_b"]) - piv).rotated(sway)
    var aab := -1.6 + sin(t * 1.2) * 0.04
    _p("rad_arm", ap, shb, aab)
    _p("rad_sword", sp, shb + (hp - ap).rotated(aab), -0.35 + sin(t * 1.2) * 0.05)
    _p("rad_torso", piv, saddle, sway)
    _p("rad_head", Vector2(R["head_pivot"]), saddle + (Vector2(R["neck"]) - piv).rotated(sway), sway * 0.6)
    var shf: Vector2 = saddle + (Vector2(R["sh_f"]) - piv).rotated(sway)
    var aaf := 0.55 + sin(t * 1.2 + 0.6) * 0.04
    _p("rad_arm", ap, shf, aaf)
    _p("rad_sword", sp, shf + (hp - ap).rotated(aaf), 0.95 + sin(t * 1.2 + 0.6) * 0.04)
