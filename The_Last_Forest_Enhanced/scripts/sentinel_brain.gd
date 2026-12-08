extends RefCounted
# "Otak" Tree Sentinel — gabungan beberapa teknik AI:
#   FSM            : state INTRO/IDLE/TELEGRAPH/ATTACK/RECOVER/FLEE ada di tree_sentinel_boss.gd
#   Behavior Tree  : memilih rencana tingkat atas (kabur / menghukum pemain yang minum potion / menyerang biasa)
#   Fuzzy Logic    : jarak, HP boss, dan HP pemain -> tingkat agresi (0..1) yang menentukan tempo serangan
#   Decision Tree  : memilih kategori serangan dari situasi (dekat / menengah / jauh / anti-guard / hukuman)
#   Rule-Based     : mengamati kebiasaan pemain (spam dash, diam bertahan, berdiri menempel, menjauh) lalu mengubah bobot serangan
# Tingkat kesulitan (GameState.ai_skill) membuat semua ini bereaksi lebih cepat dan lebih "pintar".
const AI = preload("res://scripts/ai_lib.gd")

const POOLS := {
    "close": ["halberd_overhead", "halberd_sweep", "sweep_overhead_combo", "horse_stomp", "halberd_thrust"],
    "mid": ["halberd_thrust", "halberd_sweep", "sweep_overhead_combo", "gallop_charge", "halberd_overhead"],
    "far": ["gallop_charge", "halberd_thrust"],
    "punish": ["halberd_thrust", "halberd_overhead", "gallop_charge"],
    "anti_guard": ["sweep_overhead_combo", "horse_stomp", "halberd_sweep"],
}

var boss = null
var skill := 0.0
var bt
var dt
var rules
var weights: Dictionary = {}
var memory := {"dash": 0, "guard_time": 0.0, "heal_recent": 0.0, "far_time": 0.0, "near_time": 0.0}
var prev_dash := false
var prev_potions := -1
var last_pick := ""
var plan := "attack"
var category := "close"
var fired: Array = []
var aggression := 0.5
var dist := 400.0


func _init(b) -> void:
    boss = b
    skill = GameState.ai_skill()
    prev_potions = GameState.potions
    _build()


func _build() -> void:
    # Behavior tree: Selector[ kabur?, hukum potion?, serang ]
    bt = AI.selector([
        AI.sequence([AI.leaf(_can_flee), AI.leaf(_plan_flee)]),
        AI.sequence([AI.leaf(_healing_recently), AI.leaf(_plan_punish)]),
        AI.leaf(_plan_attack),
    ])
    # Decision tree: kategori serangan
    dt = AI.dt(_is_close,
        AI.dt(_guard_heavy, AI.dt_leaf("anti_guard"), AI.dt_leaf("close")),
        AI.dt(_is_mid, AI.dt_leaf("mid"), AI.dt_leaf("far")))
    # Rule-based system: adaptasi terhadap kebiasaan pemain
    rules = AI.RuleBase.new()
    rules.add("dash_spam", func() -> bool: return int(memory["dash"]) >= (3 if skill < 0.5 else 2), _eff_dash)
    rules.add("camper", func() -> bool: return float(memory["far_time"]) > 3.0 - skill, func() -> void: _boost("gallop_charge", 3.0))
    rules.add("hugger", func() -> bool: return float(memory["near_time"]) > 4.0 - skill * 1.5, func() -> void: _boost("horse_stomp", 3.0))
    rules.add("desperate", func() -> bool: return _boss_ratio() < 0.4, func() -> void: _boost("sweep_overhead_combo", 2.0))


# ------------------------------------------------------------------ pengamatan (dipanggil tiap frame)

func observe(delta: float) -> void:
    var pl = boss.player
    if pl == null or not is_instance_valid(pl):
        return
    dist = absf(pl.global_position.x - boss.global_position.x)
    var dashing: bool = float(pl.dash_time) > 0.0
    if dashing and not prev_dash:
        memory["dash"] = int(memory["dash"]) + 1
    prev_dash = dashing
    if bool(pl.guarding):
        memory["guard_time"] = float(memory["guard_time"]) + delta
    else:
        memory["guard_time"] = maxf(0.0, float(memory["guard_time"]) - delta * 0.3)
    if GameState.potions < prev_potions:
        memory["heal_recent"] = 4.0
    prev_potions = GameState.potions
    memory["heal_recent"] = maxf(0.0, float(memory["heal_recent"]) - delta)
    if dist > 520.0:
        memory["far_time"] = float(memory["far_time"]) + delta
    else:
        memory["far_time"] = maxf(0.0, float(memory["far_time"]) - delta * 2.0)
    if dist < 220.0:
        memory["near_time"] = float(memory["near_time"]) + delta
    else:
        memory["near_time"] = maxf(0.0, float(memory["near_time"]) - delta * 2.0)
    aggression = fuzzy_aggression()


func _boss_ratio() -> float:
    return float(boss.hp) / maxf(float(boss.max_hp), 1.0)


func _player_ratio() -> float:
    var pl = boss.player
    if pl == null or not is_instance_valid(pl):
        return 1.0
    return float(pl.hp) / maxf(float(GameState.max_hp_total()), 1.0)


# FUZZY LOGIC: jarak, HP boss, HP pemain -> agresi.
func fuzzy_aggression() -> float:
    var near := AI.low(dist, 200.0, 420.0)
    var far := AI.high(dist, 380.0, 700.0)
    var boss_hurt := AI.low(_boss_ratio(), 0.25, 0.6)
    var player_weak := AI.low(_player_ratio(), 0.25, 0.65)
    var a := AI.sugeno([
        [near, 0.75],
        [far, 0.35],
        [boss_hurt, 0.9],
        [player_weak, 1.0],
        [1.0 - boss_hurt, 0.5],
    ])
    return clampf(a + 0.25 * skill, 0.0, 1.0)


# Jeda antar serangan: makin agresif & makin tinggi kesulitan, makin singkat.
func idle_len() -> float:
    return maxf(0.2, 0.7 * (1.15 - 0.6 * aggression) * (1.0 - 0.28 * skill))


# ------------------------------------------------------------------ keputusan

func think() -> String:
    plan = "attack"
    bt.tick()
    if plan == "flee":
        return "flee"
    category = String(dt.decide())
    if plan == "punish":
        category = "punish"
    last_pick = _pick(category)
    return last_pick


func _pick(cat: String) -> String:
    var pool: Array = POOLS[cat]
    weights.clear()
    for n in pool:
        weights[n] = 1.0
    if skill >= 0.0 or randf() < 0.6:   # pada EASY aturan adaptasi kadang "terlupa"
        fired = rules.fire()
    if weights.has(last_pick):
        weights[last_pick] = float(weights[last_pick]) * 0.25
    var total := 0.0
    for n in pool:
        total += float(weights[n])
    var r := randf() * total
    for n in pool:
        r -= float(weights[n])
        if r <= 0.0:
            return String(n)
    return String(pool[0])


func _boost(attack: String, k: float) -> void:
    weights[attack] = float(weights.get(attack, 1.0)) * k


# ---- kondisi & aksi (daun behavior tree / decision tree / aturan)

func _can_flee() -> bool:
    return float(boss.flee_at) > 0.0 and _boss_ratio() <= float(boss.flee_at)


func _plan_flee() -> bool:
    plan = "flee"
    return true


func _healing_recently() -> bool:
    return float(memory["heal_recent"]) > 0.0 and skill > -0.2


func _plan_punish() -> bool:
    plan = "punish"
    return true


func _plan_attack() -> bool:
    plan = "attack"
    return true


func _is_close() -> bool:
    return dist < 280.0


func _is_mid() -> bool:
    return dist < 520.0


func _guard_heavy() -> bool:
    return float(memory["guard_time"]) > 3.0 - skill


func _eff_dash() -> void:
    _boost("horse_stomp", 2.5)
    _boost("halberd_sweep", 1.8)
    memory["dash"] = 0
