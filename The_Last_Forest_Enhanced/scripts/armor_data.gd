extends RefCounted
# Posisi wajah hero per frame (relatif ke telapak kaki, satuan logika). DIHASILKAN oleh tools/art_hero.py (export_all).
# Dipakai untuk menempelkan helm Starscourge Radahn tepat di kepala pada semua animasi.

const HEAD := {
    "idle": [Vector2(1.6, -52.2), Vector2(1.6, -52.3), Vector2(1.6, -52.3), Vector2(1.6, -52.2), Vector2(1.6, -52.1), Vector2(1.6, -52.1)],
    "run": [Vector2(4.6, -52.2), Vector2(4.6, -53.6), Vector2(4.6, -54.2), Vector2(4.6, -53.6), Vector2(4.6, -52.2), Vector2(4.6, -53.6), Vector2(4.6, -54.2), Vector2(4.6, -53.6)],
    "jump": [Vector2(2.8, -54.2)],
    "fall": [Vector2(1.6, -52.2)],
    "attack": [Vector2(-0.8, -50.2), Vector2(0.1, -49.9), Vector2(1.0, -49.6), Vector2(5.2, -49.0), Vector2(7.0, -48.3), Vector2(7.6, -48.3), Vector2(3.4, -50.9)],
    "attack2": [Vector2(4.0, -48.3), Vector2(4.3, -47.7), Vector2(4.6, -47.0), Vector2(7.0, -47.0), Vector2(6.4, -48.0), Vector2(5.2, -49.0), Vector2(2.8, -50.9)],
    "attack3": [Vector2(-3.8, -47.7), Vector2(-4.4, -47.3), Vector2(-5.0, -47.0), Vector2(1.6, -46.4), Vector2(8.8, -45.7), Vector2(10.6, -45.1), Vector2(10.6, -45.1), Vector2(7.0, -47.7), Vector2(3.4, -50.9)],
    "heavy": [Vector2(-0.2, -50.9), Vector2(-2.0, -49.6), Vector2(-4.4, -47.7), Vector2(-5.6, -46.7), Vector2(2.2, -46.4), Vector2(8.2, -44.4), Vector2(11.2, -41.8), Vector2(11.8, -41.2), Vector2(7.0, -47.0), Vector2(3.4, -50.2)],
    "riposte": [Vector2(-2.0, -47.7), Vector2(-3.2, -47.0), Vector2(11.8, -45.7), Vector2(13.0, -45.2), Vector2(10.0, -46.4), Vector2(6.4, -47.7), Vector2(4.6, -49.6), Vector2(2.8, -50.9)],
    "dash": [Vector2(13.6, -43.7)],
    "parry": [Vector2(1.6, -52.2), Vector2(0.1, -50.9), Vector2(-1.4, -49.6), Vector2(-0.5, -49.2), Vector2(0.4, -48.8), Vector2(4.5, -48.2), Vector2(5.8, -48.0), Vector2(6.7, -47.8), Vector2(7.6, -47.7), Vector2(6.4, -48.6), Vector2(4.0, -50.2), Vector2(2.8, -51.2)],
    "parry2": [Vector2(1.6, -52.2), Vector2(0.1, -50.9), Vector2(-1.4, -49.6), Vector2(-0.5, -49.2), Vector2(0.4, -48.8), Vector2(3.5, -47.5), Vector2(4.6, -47.0), Vector2(5.8, -47.4), Vector2(7.0, -47.8), Vector2(5.9, -48.7), Vector2(3.9, -50.3), Vector2(2.8, -51.2)],
    "guard": [Vector2(0.4, -48.8), Vector2(0.4, -48.4), Vector2(0.4, -48.8), Vector2(0.4, -49.3)],
    "hurt": [Vector2(-5.0, -53.2)]
}

static func head_at(anim: String, frame: int) -> Vector2:
    var arr: Array = HEAD.get(anim, HEAD["idle"])
    return arr[clampi(frame, 0, arr.size() - 1)]
