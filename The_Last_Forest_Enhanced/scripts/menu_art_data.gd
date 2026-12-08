extends RefCounted
# DIHASILKAN OTOMATIS oleh tools/art_menu.py - jangan diedit manual.
# Koordinat logis pada sprite katana menu (piksel logika, titik asal = pojok kiri-atas).
const SWORD_SIZE := Vector2(140, 600)
const SWORD_GROUND_Y := 548.0
const SWORD_GROUND_X := 56.4
const RIBBON_ANCHOR := Vector2(89.1, 128.0)
const TSUBA_POS := Vector2(87.7, 159.0)
const HILT_TOP := Vector2(94.6, 6.0)
const BLADE_AT_300 := Vector2(79.9, 300.0)

# Sumbu tengah katana pada ketinggian y (sama dengan xc() di generator).
static func sword_x(y: float) -> float:
    var bow := 0.0
    if y > 186.0:
        bow = 15.0 * pow((y - 186.0) / 380.0, 2.0)
    return 70.0 + tan(0.045379) * (548.0 - y) - bow
