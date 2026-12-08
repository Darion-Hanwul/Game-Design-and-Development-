extends RefCounted
# Data tata letak tiap stage (semuanya BERBEDA). Format:
# ground [x, lebar, y_atas]  blocks [x, y_atas, lebar]  floats [x, y, lebar]
# movers [x, y, lebar, dx, dy, periode, fase]  crumbles [x, y, lebar]
# spikes [x, y]  stalactites [x, panjang, y_tanah]  vents [x, y_tanah]  pools [x, lebar, y_air]
# enemies [jenis, x, y_tanah]  pickups [jenis, x, y]  coins [x, y]


static func get_data(stage: int) -> Dictionary:
    match stage:
        0: return _s0()
        1: return _s1()
        2: return _s2()
        3: return _s3()
        4: return _s4()
        5: return _s5()
    return _s6()


static func _s0() -> Dictionary:
    return {
        "objective": "PROLOG • LUKAI TREE SENTINEL SAMPAI IA KABUR (DIA BELUM BISA DIBUNUH)", "world_w": 3600.0, "theme": "forest", "variant": "forest", "gate_x": 3450.0, "start_x": 260.0, "dark": true,
        "ground": [[0, 3600, 470]], "blocks": [], "floats": [], "movers": [], "crumbles": [], "stalactites": [], "vents": [], "pools": [],
        "spikes": [], "enemies": [], "pickups": [["potion", 520, 430], ["potion", 1500, 430], ["potion", 2900, 430], ["coin", 380, 436], ["coin", 430, 436], ["coin", 480, 436], ["coin", 1000, 436], ["coin", 1050, 436], ["coin", 1100, 436], ["coin", 1900, 436], ["coin", 1950, 436], ["coin", 2000, 436], ["coin", 2700, 436], ["coin", 2750, 436], ["coin", 2800, 436]], "coins": [],
    }


static func _s1() -> Dictionary:
    return {
        "objective": "TEMBUS GREENWOOD • KALAHKAN PENJAGA YANG TERKORUPSI DAN CAPAI GERBANG", "world_w": 5600.0, "theme": "forest", "variant": "forest", "gate_x": 5430.0, "start_x": 180.0,
        "ground": [[0, 1780, 470], [1950, 1450, 470], [3610, 1990, 470]],
        "blocks": [[620, 394, 170], [1420, 360, 160], [2480, 385, 190], [3150, 355, 160], [4250, 380, 210], [4880, 345, 170]],
        "floats": [[890, 392, 145], [1100, 315, 140], [1290, 388, 130], [1805, 415, 115], [2180, 382, 150], [2740, 310, 150], [2940, 386, 145], [3425, 420, 85], [3535, 365, 85], [3920, 385, 160], [4540, 312, 165], [5110, 375, 140]],
        "movers": [], "crumbles": [], "stalactites": [], "vents": [], "pools": [],
        "spikes": [[1030, 470], [1640, 470], [2360, 470], [2860, 470], [3820, 470], [4140, 470], [4740, 470], [5140, 470]],
        "enemies": [["archer", 1200, 470], ["archer", 3000, 470], ["archer", 4950, 470], ["slime", 700, 394], ["mask_imp", 850, 470], ["slime", 1480, 360], ["mask_imp", 1650, 470], ["wolf", 2100, 470], ["mask_imp", 2560, 385], ["root_golem", 3250, 355], ["mask_imp", 3800, 470], ["slime", 4200, 470], ["mask_imp", 4600, 470], ["root_golem", 5000, 345]],
        "pickups": [["potion", 1165, 274], ["potion", 2810, 268], ["potion", 4615, 270]],
        "coins": [[400, 436], [520, 436], [705, 354], [960, 350], [1355, 346], [1860, 375], [2250, 340], [2570, 345], [3010, 345], [3465, 380], [3575, 325], [4000, 345], [4350, 340], [4960, 305], [5180, 335]],
    }


static func _s2() -> Dictionary:
    return {
        "objective": "DARKWOOD • LAMPAUI KANOPI DAN BUKA JALAN MELALUI PARA PEMBURU", "world_w": 5400.0, "theme": "forest", "variant": "forest", "gate_x": 5240.0, "start_x": 160.0, "dark": true,
        "ground": [[0, 1180, 470], [1290, 520, 470], [2500, 1000, 470], [3680, 1720, 470]],
        "blocks": [[460, 410, 150], [880, 400, 120], [1360, 415, 110], [1470, 345, 110], [1580, 275, 120], [2750, 410, 130], [3100, 400, 120], [4050, 390, 60], [4400, 380, 70]],
        "floats": [[1790, 255, 110], [1990, 225, 100], [2380, 330, 110], [2880, 340, 150], [3560, 420, 60]],
        "movers": [[2200, 290, 100, 60, 0, 3.2, 0.0]],
        "crumbles": [], "stalactites": [], "vents": [], "pools": [],
        "spikes": [[1000, 470], [2620, 470], [3300, 470], [3900, 470], [3965, 470], [4250, 470], [4640, 470], [4960, 470]],
        "enemies": [["archer", 2900, 470], ["mage", 4300, 470], ["archer", 5200, 470], ["mask_imp", 700, 470], ["wolf", 1000, 470], ["wolf", 1330, 470], ["goblin", 2600, 470], ["wolf", 3000, 470], ["root_golem", 3250, 470], ["mask_imp", 3400, 470], ["wolf", 3800, 470], ["goblin", 4000, 470], ["mask_imp", 4250, 470], ["root_golem", 4520, 470], ["root_golem", 4800, 470], ["goblin", 5000, 470]],
        "pickups": [["potion", 1630, 235], ["dash", 2950, 300], ["potion", 4480, 330]],
        "coins": [[300, 436], [520, 376], [940, 366], [1400, 380], [1520, 310], [1640, 240], [1840, 220], [2040, 190], [2250, 250], [2430, 295], [2800, 376], [3150, 366], [3560, 385], [4100, 436], [4700, 436]],
    }


static func _s3() -> Dictionary:
    return {
        "objective": "CRYSTAL CAVERN • HANCURKAN PERTAHANAN KRISTAL DAN BERTAHAN DARI RUNTUHAN", "world_w": 5400.0, "theme": "cave", "variant": "crystal", "gate_x": 5250.0, "start_x": 160.0, "dark": true,
        "ground": [[0, 900, 470], [900, 520, 405], [1420, 470, 340], [1890, 430, 470], [2560, 640, 470], [3480, 760, 470], [4240, 1160, 470]],
        "blocks": [[2650, 410, 110], [4560, 410, 110], [4670, 350, 110]],
        "floats": [[2760, 340, 140], [4780, 290, 130]],
        "movers": [[2330, 440, 110, 110, 0, 3.4, 0.0]],
        "crumbles": [[3215, 455, 70], [3310, 430, 70], [3405, 455, 70]],
        "stalactites": [[1050, 170, 405], [1250, 200, 405], [1560, 190, 340], [1720, 160, 340], [2700, 190, 470], [2900, 170, 470], [3050, 210, 470], [3650, 180, 470], [3800, 200, 470], [3950, 170, 470], [4100, 190, 470], [4500, 180, 470]],
        "spikes": [[700, 470], [1200, 405], [1650, 340], [2050, 470], [3000, 470], [3700, 470], [4000, 470], [4350, 470], [4450, 470]],
        "vents": [[2850, 470], [3780, 470], [4650, 470], [1320, 405]], "pools": [],
        "enemies": [["archer", 2200, 470], ["mage", 3000, 470], ["archer", 3800, 470], ["mage", 4600, 470], ["goblin", 600, 470], ["wolf", 1100, 405], ["root_golem", 1650, 340], ["mask_imp", 2050, 470], ["wolf", 2800, 470], ["goblin", 3100, 470], ["mask_imp", 3600, 470], ["root_golem", 3900, 470], ["wolf", 4400, 470], ["mask_imp", 4800, 470], ["goblin", 5000, 470]],
        "pickups": [["potion", 2830, 300], ["potion", 3700, 420], ["potion", 4845, 250]],
        "coins": [[400, 436], [1000, 370], [1500, 305], [1700, 305], [2000, 436], [2385, 400], [2780, 300], [2820, 300], [3250, 410], [3345, 385], [3440, 410], [4200, 436], [4600, 376], [4720, 316], [4840, 255]],
    }


static func _s4() -> Dictionary:
    return {
        "objective": "CORRUPTED SWAMP • SEBERANGI RACUN, KALAHKAN PARA PENJAGA AKAR, DAN HADAPI TREE SENTINEL DI UJUNG", "world_w": 7800.0, "theme": "swamp", "variant": "corrupt", "gate_x": 7650.0, "start_x": 160.0, "dark": true,
        "ground": [[0, 700, 470], [700, 360, 525], [1060, 780, 470], [2090, 640, 470], [2730, 330, 525], [3060, 900, 470], [4330, 3470, 470]],
        "blocks": [[1300, 400, 150], [1520, 380, 120], [2300, 410, 120], [2480, 400, 100], [3300, 410, 120], [3500, 410, 100], [4500, 380, 60], [4800, 405, 100]],
        "floats": [[760, 430, 70], [880, 420, 70], [985, 430, 70], [3620, 340, 140], [4110, 395, 70]],
        "movers": [[1850, 440, 100, 90, 0, 3.0, 0.0], [3970, 440, 90, 70, 0, 2.8, 0.0], [4235, 440, 90, 40, 0, 2.4, 0.5]],
        "crumbles": [[2760, 440, 70], [2860, 430, 70], [2960, 440, 70]],
        "stalactites": [],
        "spikes": [[1110, 470], [2200, 470], [3180, 470], [3800, 470], [4420, 470], [4650, 470], [5050, 470]],
        "vents": [[1200, 470], [1650, 470], [2200, 470], [2600, 470], [3250, 470], [3750, 470], [4450, 470], [4950, 470], [5200, 470]],
        "pools": [[700, 360, 495], [2730, 330, 495]],
        "enemies": [["mage", 1500, 470], ["archer", 2400, 470], ["mage", 3500, 470], ["archer", 4700, 470], ["mage", 5600, 470], ["wolf", 500, 470], ["mask_imp", 1150, 470], ["root_golem", 1700, 470], ["wolf", 2200, 470], ["goblin", 2620, 470], ["mask_imp", 3150, 470], ["root_golem", 3800, 470], ["wolf", 4400, 470], ["mask_imp", 4950, 470], ["goblin", 5100, 470], ["root_golem", 5280, 470]],
        "pickups": [["potion", 920, 380], ["potion", 3690, 300], ["potion", 4840, 360]],
        "coins": [[400, 436], [795, 395], [915, 385], [1020, 395], [1375, 366], [1580, 346], [1890, 400], [2150, 436], [2795, 405], [2895, 395], [2995, 405], [3360, 376], [3690, 305], [4145, 360], [4840, 371]],
    }


static func _s5() -> Dictionary:
    return {
        "objective": "THE ECLIPSE OF STARS • KALAHKAN PASUKAN GERHANA, LALU HADAPI RADAHN", "world_w": 3400.0, "theme": "ruins", "variant": "corrupt", "gate_x": 3220.0, "start_x": 260.0, "dark": true,
        "ground": [[0, 3400, 470]], "blocks": [], "floats": [], "movers": [], "crumbles": [], "stalactites": [], "vents": [], "pools": [],
        "spikes": [], 
        # Musuh terinspirasi Elden Ring: prajurit, beast, imp, dan golem sebagai variasi gameplay.
        "enemies": [
            ["goblin", 620, 470],       # Godrick Soldier-inspired
            ["wolf", 900, 470],         # Red Wolf-inspired
            ["mask_imp", 1200, 470],    # Imp / catacomb guardian-inspired
            ["root_golem", 1500, 470],  # Erdtree Avatar-inspired
            ["slime", 1770, 470],       # Living Jar-inspired
            ["goblin", 1980, 470],      # Banished Knight-inspired
            ["wolf", 2200, 470],        # Bloodhound Knight-inspired
            ["mask_imp", 2380, 470],    # Black Knife Assassin-inspired
        ],
        "pickups": [["potion", 1100, 405], ["potion", 1900, 405], ["potion", 2450, 405]],
        "coins": [[420, 436], [560, 436], [850, 436], [1160, 436], [1450, 436], [1750, 436], [2040, 436], [2330, 436]],
    }


static func _s6() -> Dictionary:
    return {
        "objective": "THE ABYSS • PECAHKAN PERISAI HOLLOW KING DAN TEMUKAN JALAN KEMBALI", "world_w": 2200.0, "theme": "abyss", "variant": "forest", "gate_x": 2060.0, "start_x": 260.0, "dark": true,
        "ground": [[0, 2200, 470]], "blocks": [], "floats": [], "movers": [], "crumbles": [], "stalactites": [], "vents": [], "pools": [],
        "spikes": [], "enemies": [], "pickups": [], "coins": [],
    }
