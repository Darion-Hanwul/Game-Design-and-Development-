extends RefCounted
# Pustaka AI kecil yang dipakai boss: FUZZY LOGIC, DECISION TREE, BEHAVIOR TREE, dan RULE-BASED SYSTEM.
# (FSM ada di enemy.gd / tree_sentinel_boss.gd; PCG ada di arena_gen.gd.)

# ------------------------------------------------------------------ FUZZY LOGIC
# Fungsi keanggotaan: low = 1 di bawah a lalu turun ke 0 di b; high = kebalikannya; tri = segitiga a-b-c.

static func low(x: float, a: float, b: float) -> float:
    return clampf((b - x) / maxf(b - a, 0.0001), 0.0, 1.0)


static func high(x: float, a: float, b: float) -> float:
    return clampf((x - a) / maxf(b - a, 0.0001), 0.0, 1.0)


static func tri(x: float, a: float, b: float, c: float) -> float:
    if x <= a or x >= c:
        return 0.0
    if x < b:
        return (x - a) / maxf(b - a, 0.0001)
    return (c - x) / maxf(c - b, 0.0001)


# Defuzzifikasi gaya Sugeno: rata-rata berbobot dari [derajat_aturan, nilai_keluaran].
static func sugeno(rules: Array) -> float:
    var num := 0.0
    var den := 0.0
    for r in rules:
        var w: float = float(r[0])
        num += w * float(r[1])
        den += w
    return num / den if den > 0.0001 else 0.5


# ------------------------------------------------------------------ BEHAVIOR TREE
# kind: "selector" (berhenti di anak pertama yang sukses), "sequence" (semua anak harus sukses), "leaf" (Callable -> bool).

class BTNode extends RefCounted:
    var kind := "leaf"
    var children: Array = []
    var fn: Callable = Callable()

    func tick() -> bool:
        match kind:
            "selector":
                for c in children:
                    if c.tick():
                        return true
                return false
            "sequence":
                for c in children:
                    if not c.tick():
                        return false
                return true
        return bool(fn.call())


static func selector(list: Array) -> BTNode:
    var n := BTNode.new()
    n.kind = "selector"
    n.children = list
    return n


static func sequence(list: Array) -> BTNode:
    var n := BTNode.new()
    n.kind = "sequence"
    n.children = list
    return n


static func leaf(f: Callable) -> BTNode:
    var n := BTNode.new()
    n.fn = f
    return n


# ------------------------------------------------------------------ DECISION TREE
# Simpul keputusan: tes (Callable -> bool) bercabang ke yes / no; daun menyimpan hasil String.

class DTNode extends RefCounted:
    var test: Callable = Callable()
    var yes = null
    var no = null
    var result := ""

    func decide() -> String:
        if result != "":
            return result
        if bool(test.call()):
            return String(yes.decide())
        return String(no.decide())


static func dt_leaf(r: String) -> DTNode:
    var n := DTNode.new()
    n.result = r
    return n


static func dt(test: Callable, yes, no) -> DTNode:
    var n := DTNode.new()
    n.test = test
    n.yes = yes
    n.no = no
    return n


# ------------------------------------------------------------------ RULE-BASED SYSTEM
# Basis aturan IF kondisi THEN efek. Dievaluasi tiap keputusan; mengembalikan nama aturan yang menyala.

class RuleBase extends RefCounted:
    var rules: Array = []

    func add(rule_name: String, cond: Callable, effect: Callable) -> void:
        rules.append({"name": rule_name, "cond": cond, "effect": effect})

    func fire() -> Array:
        var fired: Array = []
        for r in rules:
            var rd: Dictionary = r
            var cond: Callable = rd["cond"]
            if bool(cond.call()):
                var eff: Callable = rd["effect"]
                eff.call()
                fired.append(rd["name"])
        return fired
