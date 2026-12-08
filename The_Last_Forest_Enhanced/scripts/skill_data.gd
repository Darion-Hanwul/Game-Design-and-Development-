extends RefCounted
# Data pohon kemampuan. 7 jalur x 20 node = 140 node + 3 jalur BINTANG (H 20, I 10, J 10 = 40 node, dibuka setelah Radahn tumbang, aktif di NG+).
# Jalur G (PEMECAH) khusus untuk menghancurkan perisai The Hollow King (kebal terhadap skill lain).
# minor = lingkaran biru, notable = berlian hijau, key = kotak merah (kemampuan paling kuat).
# Setiap node spesial (notable/key) punya kemampuan UNIK; node minor memberi bonus kecil bertema jalur.

const U := 62.0        # jarak antar node sepanjang jalur
const V := 50.0        # jarak samping
const BASE := 96.0     # jarak node pertama dari titik awal
const COST := {"minor": 1, "notable": 3, "key": 7}

# [u, v, slot induk (-1 = titik awal), peran]
const TEMPLATE := [
    [1.0, 0.0, -1, "m"], [2.0, 0.0, 0, "m"], [3.0, 0.0, 1, "n0"], [4.0, 0.0, 2, "m"],
    [5.0, 0.0, 3, "m"], [6.0, 0.0, 4, "n1"], [7.0, 0.0, 5, "m"], [8.0, 0.0, 6, "k"],
    [2.5, -1.1, 1, "m"], [3.4, -1.5, 8, "n2"], [4.4, -1.6, 9, "m"], [5.4, -1.5, 10, "n3"],
    [2.5, 1.1, 1, "m"], [3.4, 1.5, 12, "n4"], [4.4, 1.6, 13, "m"], [5.4, 1.5, 14, "n5"],
    [6.4, -1.1, 11, "m"], [6.4, 1.1, 15, "m"], [7.3, -0.9, 16, "m"], [7.3, 0.9, 17, "m"]
]

const BRANCHES := [
    {
        "letter": "A", "name": "PEDANG", "color": Color("#ff7a6b"),
        "minors": [
            {"name": "Ketajaman", "desc": "+3% damage semua serangan.", "fx": {"dmg_pct": 0.03}},
            {"name": "Ketepatan", "desc": "+1.5% peluang serangan kritis.", "fx": {"crit_chance": 0.015}},
            {"name": "Ayunan Cepat", "desc": "Cooldown serangan -2%.", "fx": {"atk_speed": 0.02}}
        ],
        "notables": [
            {"name": "Tebasan Tajam", "desc": "+15% damage serangan biasa (J).", "fx": {"normal_dmg": 0.15}},
            {"name": "Palu Kristal", "desc": "+20% damage serangan berat (I).", "fx": {"heavy_dmg": 0.20}},
            {"name": "Mata Elang", "desc": "+10% peluang serangan kritis.", "fx": {"crit_chance": 0.10}},
            {"name": "Titik Lemah", "desc": "Damage kritis +50%.", "fx": {"crit_dmg": 0.5}},
            {"name": "Jangkauan Bilah", "desc": "Jangkauan serangan +15%.", "fx": {"range_pct": 0.15}},
            {"name": "Eksekutor", "desc": "+40% damage ke musuh dengan HP di bawah 30%.", "fx": {"execute": 0.4}}
        ],
        "key": {"name": "Pedang Berdarah", "desc": "Damage serangan berat +60%, tetapi cooldown serangan berat +30%.", "fx": {"heavy_dmg": 0.6, "heavy_cd": 0.3}}
    },
    {
        "letter": "B", "name": "BAJA", "color": Color("#7fb8ff"),
        "minors": [
            {"name": "Kulit Kayu", "desc": "+4 HP maksimum.", "fx": {"hp_flat": 4.0}},
            {"name": "Lapisan Lumut", "desc": "Damage yang diterima -1%.", "fx": {"dmg_red": 0.01}},
            {"name": "Akar Kokoh", "desc": "Dorongan serangan musuh -2%.", "fx": {"knock_resist": 0.02}}
        ],
        "notables": [
            {"name": "Kulit Baja", "desc": "Damage yang diterima -10%.", "fx": {"dmg_red": 0.10}},
            {"name": "Refleks", "desc": "Waktu kebal setelah terkena serangan +0.3 detik.", "fx": {"iframes": 0.3}},
            {"name": "Duri Hutan", "desc": "Musuh dekat yang memukulmu menerima 12 damage balasan.", "fx": {"thorns": 12.0}},
            {"name": "Perisai Akar", "desc": "Menahan 1 serangan penuh setiap 20 detik.", "fx": {"shield": 1.0}},
            {"name": "Tubuh Teguh", "desc": "+30 HP maksimum.", "fx": {"hp_flat": 30.0}},
            {"name": "Kebal Dorongan", "desc": "Dorongan serangan musuh -50%.", "fx": {"knock_resist": 0.5}}
        ],
        "key": {"name": "Hidup Kedua", "desc": "Sekali per stage, bangkit kembali dengan 50% HP saat HP habis.", "fx": {"revive": 1.0}}
    },
    {
        "letter": "C", "name": "PEMULIHAN", "color": Color("#8fe3a0"),
        "minors": [
            {"name": "Embun Pagi", "desc": "+0.15 HP/detik regenerasi di luar battle.", "fx": {"regen_flat": 0.15}},
            {"name": "Getah Penyembuh", "desc": "+1 HP setiap musuh dikalahkan.", "fx": {"kill_heal": 1.0}},
            {"name": "Napas Dalam", "desc": "Regenerasi mulai 0.1 detik lebih cepat.", "fx": {"regen_delay": 0.1}}
        ],
        "notables": [
            {"name": "Napas Hutan", "desc": "Auto heal mulai 1 detik lebih cepat setelah battle selesai.", "fx": {"regen_delay": 1.0}},
            {"name": "Ramuan Kuat", "desc": "Potion memulihkan +20 HP.", "fx": {"potion_heal": 20.0}},
            {"name": "Penyerap Nyawa", "desc": "4% damage yang kamu berikan menjadi HP.", "fx": {"lifesteal": 0.04}},
            {"name": "Panen Nyawa", "desc": "+5 HP setiap musuh dikalahkan.", "fx": {"kill_heal": 5.0}},
            {"name": "Tas Obat", "desc": "Mulai tiap stage dengan minimal 3 potion.", "fx": {"start_potion": 1.0}},
            {"name": "Akar Penyembuh", "desc": "Auto heal di luar battle 2x lebih cepat.", "fx": {"regen_mult": 1.0}}
        ],
        "key": {"name": "Berkah Hutan", "desc": "Auto heal tetap bekerja 35% kekuatan saat sedang battle.", "fx": {"combat_regen": 0.35}}
    },
    {
        "letter": "D", "name": "ANGIN", "color": Color("#ffd166"),
        "minors": [
            {"name": "Langkah Ringan", "desc": "+1.5% kecepatan lari.", "fx": {"speed_pct": 0.015}},
            {"name": "Otot Lentur", "desc": "+1.5% tinggi lompatan.", "fx": {"jump_pct": 0.015}},
            {"name": "Napas Panjang", "desc": "Cooldown dash -1.5%.", "fx": {"dash_cd": 0.015}}
        ],
        "notables": [
            {"name": "Lompatan Tinggi", "desc": "Lompatan +12% lebih tinggi.", "fx": {"jump_pct": 0.12}},
            {"name": "Lompat Ganda", "desc": "Bisa melompat sekali lagi di udara.", "fx": {"double_jump": 1.0}},
            {"name": "Dash Kilat", "desc": "Cooldown dash -35%.", "fx": {"dash_cd": 0.35}},
            {"name": "Dash Jauh", "desc": "Jarak dash +40%.", "fx": {"dash_len": 0.4}},
            {"name": "Bayangan", "desc": "Kebal selama melakukan dash.", "fx": {"dash_iframes": 1.0}},
            {"name": "Dash Menebas", "desc": "Dash melukai musuh yang dilewati (20 damage).", "fx": {"dash_damage": 20.0}}
        ],
        "key": {"name": "Penguasa Angin", "desc": "+20% kecepatan lari.", "fx": {"speed_pct": 0.20}}
    },
    {
        "letter": "E", "name": "AMARAH", "color": Color("#ff9b3d"),
        "minors": [
            {"name": "Bara Kecil", "desc": "Durasi Rage +0.3 detik.", "fx": {"rage_time": 0.3}},
            {"name": "Api Dalam", "desc": "Damage saat Rage +3%.", "fx": {"rage_dmg": 0.03}},
            {"name": "Amarah Dingin", "desc": "+1% lifesteal saat Rage.", "fx": {"rage_lifesteal": 0.01}}
        ],
        "notables": [
            {"name": "Amarah Cepat", "desc": "Rage butuh 1 kill lebih sedikit.", "fx": {"rage_need": 1.0}},
            {"name": "Amarah Membara", "desc": "Damage saat Rage +40%.", "fx": {"rage_dmg": 0.4}},
            {"name": "Haus Darah", "desc": "+8% lifesteal saat Rage.", "fx": {"rage_lifesteal": 0.08}},
            {"name": "Kaki Murka", "desc": "+25% kecepatan lari saat Rage.", "fx": {"rage_speed": 0.25}},
            {"name": "Bara Awal", "desc": "Mulai tiap stage dengan 2 kill Rage.", "fx": {"rage_start": 2.0}},
            {"name": "Rage Panjang", "desc": "Durasi Rage +4 detik.", "fx": {"rage_time": 4.0}}
        ],
        "key": {"name": "Raja Murka", "desc": "Setiap musuh dikalahkan saat Rage menambah 1.5 detik durasi.", "fx": {"rage_extend": 1.5}}
    },
    {
        "letter": "F", "name": "REZEKI", "color": Color("#f4d35e"),
        "minors": [
            {"name": "Keberuntungan", "desc": "+3% koin yang didapat.", "fx": {"coin_pct": 0.03}},
            {"name": "Mata Jeli", "desc": "+1% peluang musuh menjatuhkan potion.", "fx": {"potion_drop": 0.01}},
            {"name": "Tangan Panjang", "desc": "Radius magnet koin +8.", "fx": {"magnet": 8.0}}
        ],
        "notables": [
            {"name": "Magnet Koin", "desc": "Radius magnet koin +120.", "fx": {"magnet": 120.0}},
            {"name": "Rezeki Ganda", "desc": "20% peluang musuh menjatuhkan 2 koin.", "fx": {"coin_double": 0.2}},
            {"name": "Penjarah", "desc": "Musuh selalu menjatuhkan koin.", "fx": {"coin_guarantee": 1.0}},
            {"name": "Penemu Ramuan", "desc": "+20% peluang musuh menjatuhkan potion.", "fx": {"potion_drop": 0.2}},
            {"name": "Bekal Awal", "desc": "+5 koin di awal setiap stage.", "fx": {"start_coins": 5.0}},
            {"name": "Pemburu Harta", "desc": "+25% koin yang didapat.", "fx": {"coin_pct": 0.25}}
        ],
        "key": {"name": "Raja Harta", "desc": "+50% koin, tetapi HP maksimum -10%.", "fx": {"coin_pct": 0.5, "hp_pct": -0.1}}
    },
    {
        "letter": "G", "name": "PEMECAH", "color": Color("#52fff0"),
        "minors": [
            {"name": "Retakan Kecil", "desc": "+4% damage ke perisai The Hollow King.", "fx": {"shield_break": 0.04}},
            {"name": "Ketukan Kristal", "desc": "+3% damage ke perisai The Hollow King.", "fx": {"shield_break": 0.03}},
            {"name": "Gema Retak", "desc": "Boss terjatuh +0.1 detik saat perisai pecah.", "fx": {"shield_stun": 0.1}}
        ],
        "notables": [
            {"name": "Penembus Perisai", "desc": "Serangan kini melukai perisai The Hollow King sebesar 50% damage dasar.", "fx": {"shield_break": 0.5}},
            {"name": "Palu Pemecah", "desc": "Serangan berat (I) +80% damage ke perisai The Hollow King.", "fx": {"shield_break_heavy": 0.8}},
            {"name": "Resonansi Kristal", "desc": "Boss terjatuh +1.5 detik saat perisai pecah.", "fx": {"shield_stun": 1.5}},
            {"name": "Tembus Perisai", "desc": "10% damage ke perisai ikut melukai HP The Hollow King.", "fx": {"shield_pierce": 0.10}},
            {"name": "Perisai Rapuh", "desc": "Perisai Fase 2 The Hollow King 30% lebih kecil.", "fx": {"shield_p2_reduce": 0.3}},
            {"name": "Retakan Beruntun", "desc": "15% peluang damage ke perisai berlipat 2x.", "fx": {"shield_crit": 0.15}}
        ],
        "key": {"name": "Pemecah Raja", "desc": "Damage ke perisai The Hollow King +100%.", "fx": {"shield_break": 1.0}}
    },
    {
        "letter": "H", "name": "GERHANA", "color": Color("#d9a6ff"), "size": 20, "ngp": true,
        "minors": [
            {"name": "Rune Fragmen", "desc": "+3% damage semua serangan.", "fx": {"dmg_pct": 0.03}},
            {"name": "Berkat Erdtree", "desc": "+0.2 HP/detik regenerasi di luar battle.", "fx": {"regen_flat": 0.2}},
            {"name": "Debu Bintang", "desc": "+4% damage serangan berat.", "fx": {"heavy_dmg": 0.04}}
        ],
        "notables": [
            {"name": "Langkah Anjing Pemburu", "desc": "Elden Ring: dash kebal sesaat (i-frame) dan cooldown dash -20%.", "fx": {"dash_iframes": 1.0, "dash_cd": 0.2}},
            {"name": "Api Redmanes", "desc": "Elden Ring: serangan berat membakar musuh, 12 damage tiap 0.5 detik selama 3 detik.", "fx": {"burn": 12.0}},
            {"name": "Hentakan Gravitasi", "desc": "Elden Ring: hantaman berat menciptakan guncangan 80 damage dan menarik musuh sekitar.", "fx": {"quake": 80.0}},
            {"name": "Sumpah Emas", "desc": "Elden Ring: setelah memakai potion, damage +30% selama 12 detik.", "fx": {"vow_dmg": 0.3}},
            {"name": "Seruan Starcaller", "desc": "Elden Ring: 30% peluang musuh yang tewas melepas gelombang gravitasi.", "fx": {"kill_wave": 0.3}},
            {"name": "Sambaran Petir", "desc": "Elden Ring: dash menyambar musuh dengan petir, 45 damage.", "fx": {"dash_damage": 45.0}}
        ],
        "key": {"name": "Great Rune Starscourge", "desc": "Elden Ring: +35% damage, +20% HP maks; serangan berat dan tebasan ketiga melepas gelombang gravitasi.", "fx": {"dmg_pct": 0.35, "hp_pct": 0.2, "wave_combo": 1.0}}
    },
    {
        "letter": "I", "name": "SAMURAI", "color": Color("#f2efe6"), "size": 10, "ngp": true,
        "minors": [
            {"name": "Tekad Samurai", "desc": "+1 HP setiap musuh dikalahkan.", "fx": {"kill_heal": 1.0}},
            {"name": "Katana Terasah", "desc": "+3% damage serangan biasa (kombo).", "fx": {"normal_dmg": 0.03}},
            {"name": "Langkah Angin", "desc": "+2% kecepatan lari.", "fx": {"speed_pct": 0.02}}
        ],
        "notables": [
            {"name": "Resolve Tangkisan", "desc": "Ghost of Tsushima: setiap perfect parry memulihkan 8 HP.", "fx": {"parry_heal": 8.0}},
            {"name": "Standoff", "desc": "Ghost of Tsushima: setelah mengalahkan musuh, damage +35% selama 4 detik.", "fx": {"chain_dmg": 0.35}},
            {"name": "Sikap Angin", "desc": "Ghost of Tsushima: kecepatan serang +15% dan kecepatan lari +10%.", "fx": {"atk_speed": 0.15, "speed_pct": 0.10}}
        ],
        "key": {"name": "Hantu Tsushima", "desc": "Ghost of Tsushima: jendela perfect parry +0.10 detik dan riposte +100% damage.", "fx": {"perfect_window": 0.10, "riposte_mult": 1.0}}
    },
    {
        "letter": "J", "name": "SHINOBI", "color": Color("#ff4d6d"), "size": 10, "ngp": true,
        "minors": [
            {"name": "Postur Tegas", "desc": "+2% ketahanan terpental.", "fx": {"knock_resist": 0.02}},
            {"name": "Pedang Shinobi", "desc": "+1.5% peluang serangan kritis.", "fx": {"crit_chance": 0.015}},
            {"name": "Langkah Bayangan", "desc": "Cooldown dash -1.5%.", "fx": {"dash_cd": 0.015}}
        ],
        "notables": [
            {"name": "Deflect Presisi", "desc": "Sekiro: jendela perfect parry +0.06 detik.", "fx": {"perfect_window": 0.06}},
            {"name": "Mikiri Counter", "desc": "Sekiro: dash kebal sesaat dan menusuk musuh, 30 damage.", "fx": {"dash_iframes": 1.0, "dash_damage": 30.0}},
            {"name": "Petasan Shinobi", "desc": "Sekiro: perfect parry meledakkan petasan, 40 damage ke musuh dalam 220 px.", "fx": {"parry_shock": 40.0}}
        ],
        "key": {"name": "Deathblow Shinobi", "desc": "Sekiro: riposte menghabisi musuh biasa dengan telak (damage x6). Boss tidak terpengaruh.", "fx": {"deathblow": 5.0}}
    }
]

static var _nodes: Array = []
static var _index: Dictionary = {}


static func get_nodes() -> Array:
    if _nodes.is_empty():
        _build()
    return _nodes


static func node_by_id(id: String) -> Dictionary:
    if _nodes.is_empty():
        _build()
    return _index.get(id, {})


static func _build() -> void:
    _nodes = []
    _index = {}
    for b in range(BRANCHES.size()):
        var br: Dictionary = BRANCHES[b]
        var theta := deg_to_rad(-90.0 + (float(b) - float(BRANCHES.size() - 1) * 0.5) * 37.0)
        var dir := Vector2(cos(theta), sin(theta))
        var perp := Vector2(-sin(theta), cos(theta))
        var letter: String = br["letter"]
        var minor_count := 0
        var minors: Array = br["minors"]
        var notables: Array = br["notables"]
        var count: int = int(br.get("size", TEMPLATE.size()))
        var ngp: bool = bool(br.get("ngp", false))
        for i in range(count):
            var t: Array = TEMPLATE[i]
            var role: String = t[3]
            var parent_slot: int = t[2]
            var node := {}
            node["id"] = "%s%d" % [letter, i]
            node["branch"] = b
            node["parent"] = "ROOT" if parent_slot < 0 else "%s%d" % [letter, parent_slot]
            node["pos"] = dir * (BASE + float(t[0]) * U) + perp * (float(t[1]) * V)
            if role == "m":
                var variant: int = minor_count % minors.size()
                var round_no: int = minor_count / minors.size() + 1
                var m: Dictionary = minors[variant]
                node["kind"] = "minor"
                node["name"] = "%s %s" % [m["name"], _roman(round_no)]
                node["desc"] = m["desc"]
                node["fx"] = m["fx"]
                minor_count += 1
            elif role == "k":
                var k: Dictionary = br["key"]
                node["kind"] = "key"
                node["name"] = k["name"]
                node["desc"] = k["desc"]
                node["fx"] = k["fx"]
            else:
                var n: Dictionary = notables[int(role.substr(1))]
                node["kind"] = "notable"
                node["name"] = n["name"]
                node["desc"] = n["desc"]
                node["fx"] = n["fx"]
            node["cost"] = int(COST[node["kind"]])
            node["ngp"] = ngp
            if ngp:
                node["desc"] = "[NG+] " + String(node["desc"])
            _nodes.append(node)
            _index[node["id"]] = node


static func _roman(n: int) -> String:
    var r := ["I", "II", "III", "IV", "V", "VI", "VII"]
    return r[clampi(n - 1, 0, r.size() - 1)]


static func total_cost_of(ids: Array) -> int:
    var s := 0
    for id in ids:
        var n := node_by_id(String(id))
        if not n.is_empty():
            s += int(n["cost"])
    return s
