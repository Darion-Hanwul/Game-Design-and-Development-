extends RefCounted
# Pembantu menggambar frame sprite-sheet horizontal (menghadap kanan secara bawaan).

static var _cache := {}


static func tex(path: String) -> Texture2D:
    if not _cache.has(path):
        _cache[path] = load(path)
    return _cache[path]


const ART_K := 2   # tekstur hero/musuh berukuran 2x ukuran logika


static func draw_frame(ci: CanvasItem, t: Texture2D, frame: int, cell: Vector2, foot: Vector2, feet_pos: Vector2, facing: int, mod: Color = Color.WHITE) -> void:
    ci.draw_set_transform(feet_pos, 0.0, Vector2(float(facing), 1.0))
    ci.draw_texture_rect_region(t, Rect2(-foot, cell), Rect2(Vector2(float(frame) * cell.x * ART_K, 0.0), cell * float(ART_K)), mod)
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Menggambar satu bagian rig (tekstur 2x) dengan pivot, posisi, rotasi, dan skala (dalam satuan logika).
static func draw_part(ci: CanvasItem, t: Texture2D, pivot: Vector2, pos: Vector2, rot: float, mod: Color = Color.WHITE, scl: Vector2 = Vector2.ONE) -> void:
    ci.draw_set_transform(pos, rot, scl)
    ci.draw_texture_rect(t, Rect2(-pivot, t.get_size() / float(ART_K)), false, mod)
    ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
