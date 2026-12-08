extends RefCounted
# STARSCOURGE RADAHN SET — equipment hadiah mengalahkan last boss, dipakai di New Game+.
# Digambar sebagai overlay di atas sprite hero:
#   draw_back()  : jubah merah gelap (di belakang tubuh)
#   draw_front() : zirah dada emas, pelindung bahu berduri, helm singa bertanduk dengan surai merah (sprite rad_head.png),
#                  dan percikan cahaya bintang.
# Posisi helm mengikuti posisi wajah hero pada tiap frame (lihat armor_data.gd).

const SpriteAnim = preload("res://scripts/sprite_anim.gd")
const ArmorData = preload("res://scripts/armor_data.gd")

const HELM_SCALE := 0.235
const HELM_PIVOT := Vector2(70.0, 122.0)    # pangkal leher pada tekstur helm (satuan logika)
const HELM_CENTER := Vector2(80.0, 66.0)    # pusat kubah helm pada tekstur (satuan logika)

const GOLD := Color(0.77, 0.59, 0.27)
const GOLD_D := Color(0.50, 0.34, 0.13)
const GOLD_L := Color(0.91, 0.77, 0.44)
const OUTLINE := Color(0.19, 0.11, 0.07)
const CRIMSON := Color(0.36, 0.06, 0.09)
const CRIMSON_L := Color(0.58, 0.10, 0.12)


static func _pts(facing: int, list: Array, origin: Vector2 = Vector2.ZERO) -> PackedVector2Array:
    var out := PackedVector2Array()
    for p in list:
        var v: Vector2 = p
        out.append(Vector2((origin.x + v.x) * float(facing), origin.y + v.y))
    return out


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: bool = true) -> void:
    ci.draw_colored_polygon(pts, fill)
    if outline:
        var closed := PackedVector2Array(pts)
        closed.append(pts[0])
        ci.draw_polyline(closed, OUTLINE, 1.2)


# Jubah di belakang tubuh (dipanggil SEBELUM menggambar sprite hero).
static func draw_back(ci: CanvasItem, t: float, facing: int, run_ratio: float) -> void:
    var sway := sin(t * 3.0) * 2.0 + run_ratio * 7.0
    var flap := sin(t * 5.0 + 1.0) * 1.5
    var cape: Array = [
        Vector2(-1.4, -15.0), Vector2(4.6, -15.0), Vector2(-4.4, 16.0),
        Vector2(-18.4 - sway, 26.0 + flap), Vector2(-24.4 - sway * 1.3, 6.0)
    ]
    _poly(ci, _pts(facing, cape), CRIMSON)
    var inner: Array = [Vector2(-1.0, -13.0), Vector2(2.0, -13.0), Vector2(-5.0, 14.0), Vector2(-14.0 - sway * 0.7, 20.0)]
    ci.draw_colored_polygon(_pts(facing, inner), CRIMSON_L)


# Zirah + helm (dipanggil SETELAH menggambar sprite hero).
static func draw_front(ci: CanvasItem, anim: String, frame: int, t: float, facing: int, run_ratio: float, foot_y: float = 28.0) -> void:
    var f := ArmorData.head_at(anim, frame)
    var face := Vector2(f.x, f.y + foot_y)       # pusat wajah (menghadap kanan; dicerminkan lewat _pts)
    var fa := float(facing)

    # --- zirah dada
    var chest: Array = [Vector2(-7, 9), Vector2(6, 9), Vector2(8, 18), Vector2(5, 30), Vector2(-5, 30), Vector2(-8, 18)]
    _poly(ci, _pts(facing, chest, face + Vector2(-1.0, 0.0)), GOLD)
    var shine: Array = [Vector2(-4, 11), Vector2(0, 11), Vector2(0, 28), Vector2(-3, 28), Vector2(-5, 18)]
    ci.draw_colored_polygon(_pts(facing, shine, face + Vector2(-1.0, 0.0)), GOLD_L)
    # sabuk
    var belt: Array = [Vector2(-7, 29), Vector2(6, 29), Vector2(6, 32), Vector2(-7, 32)]
    _poly(ci, _pts(facing, belt, face + Vector2(-1.0, 0.0)), GOLD_D)
    # medali singa di dada
    var med := Vector2((face.x - 1.0) * fa, face.y + 17.0)
    ci.draw_circle(med, 5.0, OUTLINE)
    ci.draw_circle(med, 4.0, Color(0.59, 0.10, 0.12))
    ci.draw_circle(med + Vector2(-1.0, -1.2), 1.3, Color(1.0, 0.75, 0.55, 0.9))

    # --- pelindung bahu berduri
    var sh := Vector2((face.x - 4.0) * fa, face.y + 14.0)
    for ang in [-2.4, -1.9, -1.4]:
        var a: float = ang
        var tip := sh + Vector2(cos(a + 0.35) * fa, sin(a + 0.35)) * 7.8 + Vector2(0.0, -2.0)
        var b1 := sh + Vector2(cos(a) * fa, sin(a)) * 7.0
        var b2 := sh + Vector2(cos(a - 0.3) * fa, sin(a - 0.3)) * 5.0
        _poly(ci, PackedVector2Array([b1, tip, b2]), GOLD_D)
    ci.draw_set_transform(sh, 0.0, Vector2(1.0, 0.8))
    ci.draw_circle(Vector2.ZERO, 7.4, OUTLINE)
    ci.draw_circle(Vector2.ZERO, 6.4, GOLD)
    ci.draw_circle(Vector2(-1.2, -1.2), 3.0, GOLD_L)
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    ci.draw_circle(sh, 1.9, Color(0.59, 0.10, 0.12))

    # --- helm singa (sprite rad_head) + surai yang bergoyang
    var tex: Texture2D = SpriteAnim.tex("res://assets/bosses/rad_head.png")
    var off: Vector2 = HELM_CENTER - HELM_PIVOT
    var pivot_local := Vector2(face.x - off.x * HELM_SCALE, face.y - 3.0 - off.y * HELM_SCALE)
    var mane_rot := sin(t * 5.5) * 0.05 + run_ratio * 0.14
    SpriteAnim.draw_part(ci, tex, HELM_PIVOT, Vector2(pivot_local.x * fa, pivot_local.y), mane_rot * fa, Color.WHITE, Vector2(fa * HELM_SCALE, HELM_SCALE))

    # --- percikan cahaya bintang di sekitar pemakai
    for i in range(4):
        var ang2 := t * (0.9 + float(i) * 0.23) + float(i) * 1.7
        var pos := Vector2(sin(ang2) * (16.0 + float(i) * 2.0), -10.0 + cos(ang2 * 1.3) * 26.0)
        ci.draw_circle(pos, 1.1 + 0.5 * absf(sin(t * 4.0 + float(i))), Color(1.0, 0.85, 0.45, 0.55))
