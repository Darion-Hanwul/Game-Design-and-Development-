extends Node2D
# Bahaya lingkungan: stalaktit jatuh, semburan uap/api, kolam racun.
const PuffFx = preload("res://scripts/fx_puff.gd")
const PArt = preload("res://scripts/pickup_art.gd")

@export var kind := "stalactite"
@export var theme_name := "cave"
@export var length := 160.0
@export var width := 70.0
@export var surf_y := 470.0
var t := 0.0
var state := 0
var timer := 0.0
var fall_y := 0.0
var fall_v := 0.0
var tick := 0.0
var player = null


func _ready() -> void:
    z_index = 1 if kind != "pool" else 2
    t = randf() * 3.0


func _process(delta: float) -> void:
    t += delta
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player")
    if player != null and not player.dead:
        match kind:
            "stalactite":
                _stalactite(delta)
            "vent":
                _vent(delta)
            "pool":
                _pool(delta)
    queue_redraw()


func _prect() -> Rect2:
    return Rect2(player.global_position.x - 13.0, player.global_position.y - 28.0, 26.0, 56.0)


func _stalactite(delta: float) -> void:
    var tip_y := length
    if state == 0:
        if absf(player.global_position.x - global_position.x) < 80.0 and player.global_position.y > surf_y - 130.0:
            state = 1
            timer = 0.55
    elif state == 1:
        timer -= delta
        if timer <= 0.0:
            state = 2
            fall_y = 0.0
    elif state == 2:
        fall_v += 2400.0 * delta
        fall_y += fall_v * delta
        var top := global_position.y + fall_y
        if _prect().intersects(Rect2(global_position.x - 14.0, top, 28.0, tip_y)):
            player.take_damage(22, global_position.x)
            _shatter()
        elif top + tip_y >= surf_y:
            _shatter()


func _shatter() -> void:
    state = 3
    var fx := Node2D.new()
    fx.set_script(PuffFx)
    fx.set("color", Color("#9fe8ff") if theme_name == "cave" else Color("#c48aff"))
    fx.position = Vector2(global_position.x, surf_y - 10.0)
    get_parent().add_child(fx)
    queue_free()


func _vent(_delta: float) -> void:
    var c := fmod(t, 4.0)
    if c > 3.1 and c < 3.9:
        var r := Rect2(global_position.x - 24.0, surf_y - 170.0, 48.0, 170.0)
        if _prect().intersects(r):
            player.take_damage(16, global_position.x)


func _pool(delta: float) -> void:
    var r := Rect2(global_position.x, surf_y, width, 60.0)
    tick -= delta
    if _prect().intersects(r) and tick <= 0.0:
        tick = 0.6
        player.take_damage(8)


func _draw() -> void:
    match kind:
        "stalactite":
            _draw_stal()
        "vent":
            _draw_vent()
        "pool":
            _draw_pool()


func _draw_stal() -> void:
    var cave := theme_name == "cave"
    var dark := Color("#17283f") if cave else Color("#2a1830")
    var mid := Color("#2c4c70") if cave else Color("#4a2a58")
    var lite := Color("#4f86b8") if cave else Color("#8a4fa8")
    var rim := Color("#7fe8ff") if cave else Color("#d28aff")
    var o := Vector2.ZERO
    if state == 1:
        o = Vector2(randf_range(-2.0, 2.0), 0.0)
    elif state == 2:
        o = Vector2(0.0, fall_y)
    elif state == 3:
        return
    var w := 22.0
    # pangkal batu di langit-langit (hanya saat masih menempel)
    if state < 2:
        draw_colored_polygon(PackedVector2Array([o + Vector2(-w - 10.0, -6.0), o + Vector2(w + 10.0, -6.0), o + Vector2(w + 2.0, 12.0), o + Vector2(-w - 2.0, 12.0)]), dark)
        draw_line(o + Vector2(-w - 6.0, 10.0), o + Vector2(w + 6.0, 10.0), rim.darkened(0.3), 1.5)
    # badan berfacet: sisi gelap, sisi terang, punggung
    var tip := o + Vector2(0.0, length)
    draw_colored_polygon(PackedVector2Array([o + Vector2(-w, 0.0), o + Vector2(w, 0.0), o + Vector2(3.0, length * 0.7), tip, o + Vector2(-5.0, length * 0.6)]), dark)
    draw_colored_polygon(PackedVector2Array([o + Vector2(-w * 0.35, 0.0), o + Vector2(w, 0.0), o + Vector2(3.0, length * 0.7), tip]), mid)
    draw_colored_polygon(PackedVector2Array([o + Vector2(w * 0.25, 0.0), o + Vector2(w, 0.0), o + Vector2(3.0, length * 0.7), tip]), lite)
    draw_polyline(PackedVector2Array([o + Vector2(-w, 0.0), o + Vector2(-5.0, length * 0.6), tip, o + Vector2(3.0, length * 0.7), o + Vector2(w, 0.0)]), Color("#0a1220"), 1.5, true)
    draw_line(o + Vector2(w - 3.0, 4.0), tip + Vector2(1.0, -6.0), rim, 2.0)
    for k in range(3):
        var ky := length * (0.2 + float(k) * 0.22)
        draw_line(o + Vector2(-w * 0.5 + float(k) * 3.0, ky), o + Vector2(w * 0.5, ky + 6.0), dark.darkened(0.3), 1.5)
    # ujung bercahaya
    PArt.glow(self, tip + Vector2(0.0, -6.0), 7.0, rim, 0.5)
    if state == 0:
        # tetesan air menetes dari ujung
        var ph := fmod(t * 0.8, 1.0)
        draw_circle(tip + Vector2(0.0, 4.0 + ph * 30.0), 2.2 * (1.0 - ph * 0.5), Color(rim.r, rim.g, rim.b, 0.8 * (1.0 - ph)))
    elif state == 1:
        # bergetar, debu berjatuhan, dan tanda target merah di tanah
        for i in range(5):
            var dx := sin(float(i) * 2.3 + t * 20.0) * 18.0
            var dy := fmod(t * 120.0 + float(i) * 23.0, 60.0)
            draw_rect(Rect2(dx, 14.0 + dy, 2.0, 2.0), Color(0.75, 0.8, 0.9, 0.7))
        draw_circle(tip, 6.0, Color(1.0, 0.3, 0.3, 0.6))
        var gy := surf_y - global_position.y
        var pulse := 0.4 + 0.4 * sin(t * 24.0)
        draw_colored_polygon(PArt.ellipse(Vector2(0.0, gy), 34.0, 6.0, 20), Color(1.0, 0.2, 0.2, 0.25 + 0.25 * pulse))
        draw_polyline(PArt.closed(PArt.ellipse(Vector2(0.0, gy), 34.0, 6.0, 20)), Color(1.0, 0.35, 0.3, 0.8), 1.5, true)
    elif state == 2:
        for i in range(4):
            draw_line(o + Vector2(-12.0 + float(i) * 8.0, -20.0 - float(i) * 6.0), o + Vector2(-12.0 + float(i) * 8.0, -70.0), Color(1, 1, 1, 0.18), 2.0)


func _draw_vent() -> void:
    var cave := theme_name == "cave"
    var c := fmod(t, 4.0)
    var base := Vector2(0.0, surf_y - global_position.y)
    var col := Color("#bfeeff") if cave else Color("#ff7a3a")
    var hot := Color("#ffffff") if cave else Color("#ffe08a")
    var charging := c > 2.2 and c <= 3.1
    var firing := c > 3.1 and c < 3.9
    var shake := Vector2(randf_range(-1.2, 1.2), 0.0) if charging else Vector2.ZERO
    # bekas hangus / embun di tanah
    draw_colored_polygon(PArt.ellipse(base + Vector2(0.0, 1.0), 40.0, 6.0, 20), Color(0, 0, 0, 0.35))
    # corong batu: trapesium berlapis + jeruji
    var b := base + shake
    draw_colored_polygon(PackedVector2Array([b + Vector2(-26.0, 2.0), b + Vector2(-18.0, -12.0), b + Vector2(18.0, -12.0), b + Vector2(26.0, 2.0)]), Color("#242c3b") if cave else Color("#2e1620"))
    draw_colored_polygon(PackedVector2Array([b + Vector2(-8.0, 2.0), b + Vector2(-4.0, -12.0), b + Vector2(18.0, -12.0), b + Vector2(26.0, 2.0)]), Color("#33405a") if cave else Color("#45202c"))
    draw_polyline(PackedVector2Array([b + Vector2(-26.0, 2.0), b + Vector2(-18.0, -12.0), b + Vector2(18.0, -12.0), b + Vector2(26.0, 2.0)]), Color("#0b0d18"), 1.5, true)
    draw_rect(Rect2(b.x - 19.0, b.y - 14.0, 38.0, 3.0), Color("#5a6a88") if cave else Color("#7a4a40"))
    # lubang menyala + retakan bercahaya
    var glow_a := 0.0
    if charging:
        glow_a = (c - 2.2) / 0.9
    elif firing:
        glow_a = 1.0
    draw_rect(Rect2(b.x - 12.0, b.y - 13.0, 24.0, 4.0), Color(0.05, 0.05, 0.08))
    if glow_a > 0.0:
        draw_rect(Rect2(b.x - 12.0, b.y - 13.0, 24.0, 4.0), Color(col.r, col.g, col.b, 0.4 + 0.6 * glow_a))
        PArt.glow(self, b + Vector2(0.0, -12.0), 14.0, col, glow_a)
        draw_line(b + Vector2(-20.0, -2.0), b + Vector2(-14.0, -8.0), Color(col.r, col.g, col.b, glow_a), 1.5)
        draw_line(b + Vector2(20.0, -2.0), b + Vector2(15.0, -9.0), Color(col.r, col.g, col.b, glow_a), 1.5)
    # peringatan: cincin berdenyut di tanah sebelum menyembur
    if charging:
        var k := (c - 2.2) / 0.9
        draw_polyline(PArt.closed(PArt.ellipse(base, 18.0 + 24.0 * k, 4.0 + 3.0 * k, 24)), Color(1.0, 0.3, 0.25, 0.3 + 0.5 * k), 2.0, true)
        for i in range(4):
            draw_circle(b + Vector2(sin(t * 9.0 + float(i) * 1.6) * 8.0, -14.0 - fmod(t * 50.0 + float(i) * 11.0, 22.0)), 1.8, Color(col.r, col.g, col.b, 0.6))
    # semburan: beberapa lapisan lidah api/uap yang meliuk + partikel
    if firing:
        var k2 := 1.0 - (c - 3.1) / 0.8
        var jet_h := 170.0
        for layer in range(3):
            var lw := 24.0 - float(layer) * 7.0
            var alpha := (0.32 + 0.2 * float(layer)) * (0.4 + k2)
            var pts := PackedVector2Array()
            for i in range(9):
                var f := float(i) / 8.0
                var wob := sin(t * 14.0 + f * 7.0 + float(layer) * 1.3) * (3.0 + f * 7.0)
                pts.append(b + Vector2(-lw * (1.0 - f * 0.25) + wob, -12.0 - f * jet_h * (1.0 - layer * 0.06)))
            for i in range(8, -1, -1):
                var f2 := float(i) / 8.0
                var wob2 := sin(t * 14.0 + f2 * 7.0 + float(layer) * 1.3) * (3.0 + f2 * 7.0)
                pts.append(b + Vector2(lw * (1.0 - f2 * 0.25) + wob2, -12.0 - f2 * jet_h * (1.0 - layer * 0.06)))
            var jc := col if layer < 2 else hot
            draw_colored_polygon(pts, Color(jc.r, jc.g, jc.b, alpha))
        for i in range(10):
            var ph := fmod(t * 1.6 + float(i) * 0.1, 1.0)
            draw_circle(b + Vector2(sin(float(i) * 3.1 + t * 6.0) * 22.0 * ph, -14.0 - ph * jet_h), 2.4 * (1.0 - ph * 0.5), Color(hot.r, hot.g, hot.b, 0.8 * (1.0 - ph)))


func _draw_pool() -> void:
    var base_y := surf_y - global_position.y
    var swamp := theme_name == "swamp"
    var top: Color = Color(0.85, 0.4, 1.0, 0.92) if swamp else Color(0.75, 1.0, 0.4, 0.92)
    var mid: Color = Color(0.55, 0.2, 0.8, 0.9) if swamp else Color(0.4, 0.85, 0.2, 0.9)
    var deep: Color = Color(0.22, 0.06, 0.4, 0.95) if swamp else Color(0.12, 0.45, 0.1, 0.95)
    # cekungan batu di sisi kiri-kanan
    draw_rect(Rect2(-6.0, base_y - 4.0, 8.0, 70.0), Color("#2a2234"))
    draw_rect(Rect2(width - 2.0, base_y - 4.0, 8.0, 70.0), Color("#2a2234"))
    draw_rect(Rect2(-6.0, base_y - 4.0, 8.0, 3.0), Color("#6a5a7a"))
    draw_rect(Rect2(width - 2.0, base_y - 4.0, 8.0, 3.0), Color("#6a5a7a"))
    # badan cairan berlapis: terang di permukaan, gelap di dasar
    draw_rect(Rect2(0.0, base_y, width, 60.0), deep)
    draw_rect(Rect2(0.0, base_y, width, 38.0), mid)
    draw_rect(Rect2(0.0, base_y, width, 16.0), top.darkened(0.15))
    # permukaan bergelombang
    var surf := PackedVector2Array()
    var x := 0.0
    while x <= width:
        surf.append(Vector2(x, base_y - 3.0 + sin(t * 2.6 + x * 0.09) * 2.4 + sin(t * 1.3 + x * 0.04) * 1.5))
        x += 6.0
    surf.append(Vector2(width, base_y + 8.0))
    surf.append(Vector2(0.0, base_y + 8.0))
    draw_colored_polygon(surf, top)
    for i in range(surf.size() - 3):
        draw_line(surf[i], surf[i + 1], Color(1, 1, 1, 0.55), 1.5)
    # pendar beracun di atas permukaan
    for i in range(4):
        draw_rect(Rect2(0.0, base_y - 4.0 - float(i) * 7.0, width, 7.0), Color(top.r, top.g, top.b, 0.07 - float(i) * 0.015))
    # gelembung naik, pecah, dan uap tipis
    for i in range(int(width / 40.0)):
        var ph := fmod(t * 0.5 + float(i) * 0.27, 1.0)
        var bx := 20.0 + float(i) * 40.0 + sin(t + float(i)) * 6.0
        var by := base_y + 40.0 - ph * 42.0
        draw_circle(Vector2(bx, by), 2.0 + ph * 3.0, Color(0.95, 1.0, 0.7, 0.55))
        draw_arc(Vector2(bx, by), 2.0 + ph * 3.0, 0.0, TAU, 10, Color(1, 1, 1, 0.5), 1.0)
        if ph > 0.92:
            PArt.star4(self, Vector2(bx, base_y - 4.0), 4.0, Color(top.r, top.g, top.b, 0.9))
    # tengkorak kecil sebagai peringatan di tepi
    if width > 90.0:
        var sx := width * 0.5
        draw_circle(Vector2(sx, base_y + 22.0), 5.0, Color(0.85, 0.85, 0.8, 0.45))
        draw_rect(Rect2(sx - 3.0, base_y + 20.0, 2.0, 2.0), Color(0.1, 0.1, 0.1, 0.7))
        draw_rect(Rect2(sx + 1.0, base_y + 20.0, 2.0, 2.0), Color(0.1, 0.1, 0.1, 0.7))
