extends Node
# Status permainan + penyimpanan progres (user://last_forest_save.cfg).

signal perks_changed

const SkillData = preload("res://scripts/skill_data.gd")
const SAVE_PATH := "user://last_forest_save.cfg"

var coins: int = 0
var potions: int = 2
var player_hp: int = 100
var max_hp: int = 100
var dash_unlocked: bool = false
var current_stage: int = 0
var checkpoint_stage: int = 0

var owned_nodes: Dictionary = {}   # id node -> true
var perks: Dictionary = {}         # efek gabungan dari semua node yang dibeli
var finished: bool = false         # sudah tamat (mengalahkan boss Stage 5)
var hidden_unlocked: bool = false  # Stage 6 rahasia sudah ditemukan (kalah dari last boss)
var hidden_cleared: bool = false   # hidden boss sudah dikalahkan
var from_abyss: bool = false       # baru kembali dari Stage 6 ke Stage 5
var bonus_stage: int = -1          # stage terakhir yang sudah menerima bonus awal (anti-farming)

# --- New Game Plus & equipment ---
# Tingkat kesulitan: 0 EASY, 1 NORMAL, 2 HARD, 3 EXTREME, 4 RAKA MUST DIE (menambah damage & kecerdasan musuh)
var difficulty: int = 1
const DIFF_NAMES := ["EASY", "NORMAL", "HARD", "EXTREME", "RAKA MUST DIE"]
const DIFF_DMG := [0.7, 1.0, 1.45, 2.0, 3.2]
# Mini game (Endless Battle): true = semua penyimpanan ditahan agar progres cerita utama tidak tertimpa
var sandbox: bool = false
var ng_plus: int = 0               # 0 = permainan biasa, 1+ = New Game Plus ke-N
var armor_unlocked: bool = false   # Starscourge Radahn Set didapat setelah mengalahkan last boss
var armor_equipped: bool = false   # sedang dipakai (hanya berlaku di New Game+)
var weapon_unlocked: bool = false  # Starscourge Greatsword didapat setelah mengalahkan Radahn
var weapon_equipped: bool = false  # sedang dipakai (hanya berlaku di New Game+)

# --- Slot simpanan (Save / Load) ---
var run_active: bool = false       # ada petualangan yang bisa dilanjutkan
var saved_stage: int = 1
var saved_hp: int = 100

# Bonus Starscourge Radahn Set (aktif hanya saat dipakai di New Game+)
const ARMOR_PERKS := {"dmg_pct": 0.20, "dmg_red": 0.15, "hp_pct": 0.15, "knock_resist": 0.5}

# Starscourge Greatsword: senjata SANGAT OP (hanya aktif saat dipakai di New Game+).
# Efek lain di player.gd: heavy melepas gelombang gravitasi, riposte jauh lebih kuat, aura bara pada bilah.
const WEAPON_PERKS := {"dmg_pct": 1.5, "heavy_dmg": 0.6, "atk_speed": 0.25, "range_pct": 0.30, "crit_chance": 0.20, "crit_dmg": 0.6, "lifesteal": 0.05, "execute": 0.5}


var _stop_until := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()


# Hit-stop: menahan waktu sesaat (dipakai saat parry sempurna). Aman saat pindah scene / pause.
func hit_stop(duration: float, time_scale: float = 0.06) -> void:
	Engine.time_scale = time_scale
	_stop_until = Time.get_ticks_msec() + int(duration * 1000.0)


func _process(_delta: float) -> void:
	if _stop_until > 0 and Time.get_ticks_msec() >= _stop_until:
		_stop_until = 0
		Engine.time_scale = 1.0


# ------------------------------------------------------------------ perk

func perk(key: String) -> float:
	return float(perks.get(key, 0.0))


func max_hp_total() -> int:
	return maxi(30, int(roundf((float(max_hp) + perk("hp_flat")) * (1.0 + perk("hp_pct")))))


func recalc_perks() -> void:
	perks.clear()
	for id in owned_nodes.keys():
		var n: Dictionary = SkillData.node_by_id(String(id))
		if n.is_empty():
			continue
		if bool(n.get("ngp", false)) and ng_plus < 1:
			continue   # skill jalur BINTANG hanya aktif di New Game+
		var fx: Dictionary = n["fx"]
		for k in fx.keys():
			perks[k] = float(perks.get(k, 0.0)) + float(fx[k])
	if armor_active():
		for k in ARMOR_PERKS.keys():
			perks[k] = float(perks.get(k, 0.0)) + float(ARMOR_PERKS[k])
	if weapon_active():
		for k in WEAPON_PERKS.keys():
			perks[k] = float(perks.get(k, 0.0)) + float(WEAPON_PERKS[k])
	perks_changed.emit()


func is_owned(id: String) -> bool:
	return owned_nodes.has(id)


func is_available(id: String) -> bool:
	if is_owned(id):
		return false
	var n: Dictionary = SkillData.node_by_id(id)
	if n.is_empty():
		return false
	if bool(n.get("ngp", false)) and not armor_unlocked:
		return false   # jalur BINTANG terkunci sampai Radahn dikalahkan
	var parent: String = n["parent"]
	return parent == "ROOT" or is_owned(parent)


# Mengembalikan pesan hasil (kosong = tidak bisa dibeli).
func buy_node(id: String) -> String:
	var n: Dictionary = SkillData.node_by_id(id)
	if n.is_empty():
		return ""
	if is_owned(id):
		return "Kemampuan ini sudah dimiliki."
	if bool(n.get("ngp", false)) and not armor_unlocked:
		return "Terkunci — kalahkan Starscourge Radahn terlebih dahulu."
	if not is_available(id):
		return "Belum terhubung — beli node di sebelahnya terlebih dahulu."
	var cost: int = n["cost"]
	if coins < cost:
		return "Koin belum cukup (butuh %d)." % cost
	coins -= cost
	owned_nodes[id] = true
	recalc_perks()
	save_game()
	return "Didapat: %s" % n["name"]


func grant_nodes(ids: Array) -> void:
	for id in ids:
		if not SkillData.node_by_id(String(id)).is_empty():
			owned_nodes[String(id)] = true
	recalc_perks()
	save_game()


func refund_all() -> int:
	var back := SkillData.total_cost_of(owned_nodes.keys())
	coins += back
	owned_nodes.clear()
	recalc_perks()
	save_game()
	return back


# ------------------------------------------------------------------ equipment & New Game+

func armor_usable() -> bool:
	return armor_unlocked and ng_plus >= 1


func armor_active() -> bool:
	return armor_usable() and armor_equipped


func unlock_armor() -> bool:
	var first := not armor_unlocked
	armor_unlocked = true
	return first


# Mengembalikan pesan hasil untuk ditampilkan.
func toggle_armor() -> String:
	if not armor_unlocked:
		return "Equipment belum didapat — kalahkan Starscourge Radahn."
	if not armor_usable():
		return "Starscourge Radahn Set hanya bisa dipakai di NEW GAME +."
	armor_equipped = not armor_equipped
	recalc_perks()
	player_hp = mini(player_hp, max_hp_total())
	save_game()
	return "Starscourge Radahn Set DIPAKAI." if armor_equipped else "Starscourge Radahn Set dilepas."


func weapon_usable() -> bool:
	return weapon_unlocked and ng_plus >= 1


func weapon_active() -> bool:
	return weapon_usable() and weapon_equipped


func unlock_weapon() -> bool:
	var first := not weapon_unlocked
	weapon_unlocked = true
	return first


func toggle_weapon() -> String:
	if not weapon_unlocked:
		return "Senjata belum didapat — kalahkan Starscourge Radahn."
	if not weapon_usable():
		return "Starscourge Greatsword hanya bisa dipakai di NEW GAME +."
	weapon_equipped = not weapon_equipped
	recalc_perks()
	save_game()
	return "Starscourge Greatsword DIPAKAI." if weapon_equipped else "Starscourge Greatsword dilepas (kembali ke katana)."


# Skala kesulitan New Game+: HP musuh/boss dan damage yang diterima pemain.
func diff_name() -> String:
	return String(DIFF_NAMES[clampi(difficulty, 0, 4)])


func diff_dmg_mult() -> float:
	return float(DIFF_DMG[clampi(difficulty, 0, 4)])


# Kecerdasan AI: -0.33 (easy) ... 0 (normal, perilaku asli) ... 1.0 (Raka Must Die)
func ai_skill() -> float:
	return float(clampi(difficulty, 0, 4) - 1) / 3.0


func ng_hp_mult() -> float:
	return 1.0 + 0.6 * float(ng_plus)


func ng_dmg_mult() -> float:
	return 1.0 + 0.3 * float(ng_plus)


# New Game+: skill, koin, potion, dash, dan equipment dibawa; musuh jadi lebih kuat.
func start_new_game_plus() -> void:
	ng_plus += 1
	dash_unlocked = true
	potions = maxi(2, potions)
	current_stage = 1
	checkpoint_stage = 1
	bonus_stage = -1
	from_abyss = false
	armor_equipped = armor_unlocked   # otomatis dipakai saat New Game+ dimulai
	weapon_equipped = weapon_unlocked
	recalc_perks()
	player_hp = max_hp_total()
	run_active = true
	saved_stage = 1
	saved_hp = player_hp
	save_game()


# ------------------------------------------------------------------ run

func reset_run() -> void:
	coins = 0
	potions = 2
	player_hp = max_hp
	dash_unlocked = false
	current_stage = 0
	checkpoint_stage = 0
	owned_nodes.clear()
	bonus_stage = -1
	from_abyss = false
	ng_plus = 0
	armor_equipped = false
	weapon_equipped = false
	run_active = true
	saved_stage = 1
	recalc_perks()
	player_hp = max_hp_total()
	saved_hp = player_hp


# ------------------------------------------------------------------ save

func save_game() -> void:
	if sandbox:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("save", "coins", coins)
	cfg.set_value("save", "potions", potions)
	cfg.set_value("save", "dash", dash_unlocked)
	cfg.set_value("save", "finished", finished)
	cfg.set_value("save", "hidden", hidden_unlocked)
	cfg.set_value("save", "hidden_cleared", hidden_cleared)
	cfg.set_value("save", "nodes", owned_nodes.keys())
	cfg.set_value("save", "ng_plus", ng_plus)
	cfg.set_value("save", "difficulty", difficulty)
	cfg.set_value("save", "armor_unlocked", armor_unlocked)
	cfg.set_value("save", "armor_equipped", armor_equipped)
	cfg.set_value("save", "weapon_unlocked", weapon_unlocked)
	cfg.set_value("save", "weapon_equipped", weapon_equipped)
	cfg.set_value("save", "run_active", run_active)
	cfg.set_value("save", "stage", saved_stage)
	cfg.set_value("save", "hp", saved_hp)
	cfg.set_value("save", "bonus_stage", bonus_stage)
	cfg.save(SAVE_PATH)


# Simpan posisi petualangan (stage + HP) — dipanggil dari menu jeda dan gerbang stage.
func save_run(stage: int, hp_now: int) -> void:
	if sandbox:
		return
	run_active = true
	saved_stage = clampi(stage, 0, 6)
	saved_hp = maxi(1, hp_now)
	save_game()


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	coins = int(cfg.get_value("save", "coins", 0))
	potions = maxi(2, int(cfg.get_value("save", "potions", 2)))
	dash_unlocked = bool(cfg.get_value("save", "dash", false))
	finished = bool(cfg.get_value("save", "finished", false))
	hidden_unlocked = bool(cfg.get_value("save", "hidden", false))
	hidden_cleared = bool(cfg.get_value("save", "hidden_cleared", false))
	ng_plus = maxi(0, int(cfg.get_value("save", "ng_plus", 0)))
	difficulty = clampi(int(cfg.get_value("save", "difficulty", 1)), 0, 4)
	armor_unlocked = bool(cfg.get_value("save", "armor_unlocked", false))
	armor_equipped = bool(cfg.get_value("save", "armor_equipped", false))
	weapon_unlocked = bool(cfg.get_value("save", "weapon_unlocked", false))
	weapon_equipped = bool(cfg.get_value("save", "weapon_equipped", false))
	if armor_unlocked and not weapon_unlocked:
		weapon_unlocked = true   # save lama: sudah mengalahkan Radahn -> senjata ikut didapat
	run_active = bool(cfg.get_value("save", "run_active", false))
	saved_stage = clampi(int(cfg.get_value("save", "stage", 1)), 0, 6)
	saved_hp = maxi(1, int(cfg.get_value("save", "hp", 100)))
	bonus_stage = int(cfg.get_value("save", "bonus_stage", -1))
	owned_nodes.clear()
	var ids: Array = cfg.get_value("save", "nodes", [])
	for id in ids:
		if not SkillData.node_by_id(String(id)).is_empty():
			owned_nodes[String(id)] = true
	recalc_perks()
	player_hp = max_hp_total()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func has_run_save() -> bool:
	return has_save() and run_active


# LOAD GAME: pulihkan state dari slot simpanan dan kembalikan scene stage tempat terakhir menyimpan.
func continue_run() -> String:
	load_game()
	if not run_active:
		return ""
	current_stage = saved_stage
	checkpoint_stage = saved_stage
	player_hp = clampi(saved_hp, 1, max_hp_total())
	from_abyss = false
	return "res://scenes/stage_%d.tscn" % saved_stage


func save_summary() -> String:
	if not has_save():
		return "Belum ada data simpanan."
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return "Data simpanan tidak terbaca."
	var st := int(cfg.get_value("save", "stage", 1))
	var ng := int(cfg.get_value("save", "ng_plus", 0))
	var nm := "PROLOG" if st == 0 else "STAGE %d" % st
	var mode := "  •  NEW GAME +%d" % ng if ng > 0 else ""
	var dn := String(DIFF_NAMES[clampi(int(cfg.get_value("save", "difficulty", 1)), 0, 4)])
	return "%s%s  •  %s  •  KOIN %d" % [nm, mode, dn, int(cfg.get_value("save", "coins", 0))]
