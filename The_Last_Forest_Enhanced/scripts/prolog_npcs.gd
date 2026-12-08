extends RefCounted
# Data NPC prolog: nama, peran, lokasi, dan pertanyaan yang bisa diajukan tentang peristiwa di hutan.
# Teks boleh memakai [{aksi}] agar ikon tombol menyesuaikan keyboard / gamepad.
# Topik boleh punya "gift": {"potion": n, "coins": n} (hadiah dijatuhkan sebagai pickup di dekat NPC).

const NEED := 4   # jumlah warga yang harus ditanyai sebelum Gerbang Akar terbuka

const NPCS := [
    {
        "id": "oren", "name": "OREN", "role": "PENJAGA HUTAN TERAKHIR", "kind": "keeper", "x": 720.0, "facing": -1, "scale": 1.0,
        "greet": [
            "Akhirnya kau sadar, Raka. Hutan ini sudah lama menunggumu.",
            "Tanyakan apa saja. Bukan hanya aku — setiap warga desa ini melihat sesuatu pada malam itu.",
        ],
        "again": "Masih ada yang ingin kau tanyakan, Raka?",
        "topics": [
            {"q": "Apa yang sebenarnya terjadi pada hutan ini?", "a": [
                "Pohon Tua — Eldertree, jantung Greenwood — tumbang pada malam gerhana merah.",
                "Sejak itu getah hitam merembes dari akarnya. Siapa pun yang tersentuh kehilangan akal, dan tubuhnya berubah menjadi monster.",
            ]},
            {"q": "Siapa kau? Kenapa aku ada di sini?", "a": [
                "Aku Oren, penjaga terakhir yang masih waras. Kau kutemukan pingsan di bawah akar, masih menggenggam tongkat kristal itu.",
                "Tak ada yang tahu dari mana kau datang. Tapi kristal itu bersinar setiap kali korupsi mendekat — dan itu bukan kebetulan.",
            ]},
            {"q": "Kenapa langit berwarna merah?", "a": [
                "Gerhana itu tidak alami. Bulan menelan matahari tepat saat pohon tumbang, dan sejak itu tak pernah bergeser.",
                "Aku curiga ada yang sengaja membuka pintu yang seharusnya terkunci selamanya.",
            ]},
            {"q": "Apa yang harus kulakukan sekarang?", "a": [
                "Tanyakan pada warga — setidaknya empat orang. Pengetahuan akan menyelamatkanmu lebih dulu daripada pedang.",
                "Lalu ambil jalan timur menuju Gerbang Akar. Penjaga Erdtree yang kehilangan akal berkeliaran di sana, dan kau tak bisa menghindarinya.",
            ]},
        ],
    },
    {
        "id": "bram", "name": "BRAM", "role": "PANDAI BESI", "kind": "smith", "x": 1130.0, "facing": -1, "scale": 1.0,
        "greet": [
            "Hmph. Kau yang ditemukan Oren di bawah akar? Kuat juga napasmu.",
            "Kalau mau bertanya, bertanyalah cepat. Besi tak menunggu.",
        ],
        "again": "Apa lagi? Tungkuku masih panas.",
        "topics": [
            {"q": "Makhluk hitam bertopeng itu sebenarnya apa?", "a": [
                "Dulu mereka penebang dan penjaga hutan, Nak. Topeng kayu itu dipasang agar getah hitam tak menyentuh wajah.",
                "Tapi topeng tak melindungi apa-apa. Sekarang mereka hanya menuruti akar.",
            ]},
            {"q": "Kau mendengar sesuatu pada malam itu?", "a": [
                "Dentang. Seperti palu menghantam logam raksasa — tapi suaranya datang dari dalam tanah.",
                "Dua kali dentang, lalu pohon itu menjerit. Tak akan kulupa seumur hidup.",
            ]},
            {"q": "Bisakah kau mempertajam senjataku?", "a": [
                "Tongkat kristalmu bukan buatan tangan manusia. Ia tumbuh dari hutan, jadi ia hanya menguat bersamamu.",
                "Kumpulkan koin, lalu buka pohon kemampuan [{skill_tree}]. Itu cara kuno para penjaga menempa dirinya sendiri.",
            ]},
            {"q": "Kenapa kesatria emas berkeliaran di jalan timur?", "a": [
                "Tree Sentinel dulu menjaga gerbang Erdtree. Zirah emasnya menahan serangan apa pun, dan kudanya tak pernah lelah.",
                "Sekarang ia menebas siapa saja yang mendekat. Besi biasa akan patah — lawan dia dengan ketepatan, bukan kekuatan.",
            ]},
        ],
    },
    {
        "id": "sela", "name": "SELA", "role": "TABIB HERBAL", "kind": "herb", "x": 1580.0, "facing": -1, "scale": 1.0,
        "greet": [
            "Oh, kau sudah bisa berdiri! Syukurlah. Duduk dulu, dan jangan sentuh getah apa pun yang kau temukan.",
        ],
        "again": "Ada lagi yang mengganjal di pikiranmu?",
        "topics": [
            {"q": "Apa itu getah hitam yang kalian bicarakan?", "a": [
                "Getah kental yang merembes dari akar Eldertree. Dingin, berbau besi, dan bergerak seolah hidup.",
                "Aku pernah merebusnya sekali. Mangkuknya retak, dan getahnya merayap keluar mencari akar.",
            ]},
            {"q": "Adakah yang selamat dari sentuhannya?", "a": [
                "Beberapa. Mereka yang selalu dekat cahaya — kunang-kunang, kristal, api kecil — bertahan lebih lama.",
                "Karena itu kristal di tongkatmu membuatku berharap, Raka.",
            ]},
            {"q": "Ada ramuan untuk perjalananku?", "a": [
                "Tentu. Ini ramuan akar-merah. Tekan [{potion}] untuk meminumnya — memulihkan banyak tenaga.",
                "Kuletakkan satu di dekat mejaku, beserta sedikit koin simpananku. Ambil sebelum kau pergi.",
            ], "gift": {"potion": 1, "coins": 6}},
            {"q": "Bagaimana cara memakai ramuan dengan benar?", "a": [
                "Minum saat ada jeda, bukan di tengah tebasan. Setiap tegukan membuat semangatmu naik sesaat.",
                "Dan bila kau tak sedang bertarung, lukamu perlahan menutup sendiri. Hutan masih menolongmu.",
            ]},
        ],
    },
    {
        "id": "joro", "name": "JORO", "role": "PEMBURU", "kind": "hunter", "x": 2040.0, "facing": -1, "scale": 1.0,
        "greet": [
            "Pelan-pelan. Aku baru kembali dari jalur timur dan belum tidur dua malam.",
            "Tanya saja. Aku tak banyak bicara, tapi yang kulihat bisa menyelamatkanmu.",
        ],
        "again": "Kau masih ingin tahu sesuatu?",
        "topics": [
            {"q": "Dari mana datangnya monster-monster itu?", "a": [
                "Dari timur. Jejak mereka turun ke jurang di bawah reruntuhan tua, lalu naik lagi sebagai sesuatu yang lain.",
                "Gua kristal, rawa merah muda, lalu reruntuhan — itulah jalur yang mereka tinggalkan.",
            ]},
            {"q": "Apa saja yang kau lihat di dalam hutan?", "a": [
                "Serigala-serigala berbulu hitam dan bermata putih, bergerak berkelompok. Mereka tak lagi berburu untuk makan.",
                "Mereka berburu... untuk menjaga sesuatu.",
            ]},
            {"q": "Bagaimana cara melawan mereka?", "a": [
                "Jangan panik. Biarkan mereka menyerang lebih dulu, lalu tangkis dengan [{parry}] tepat saat serangan tiba — tangkisan sempurna membuka celah balasan.",
                "Kalau terdesak, [{dash}] menembus serangan selama sesaat. Tapi jangan dijadikan kebiasaan.",
            ]},
            {"q": "Adakah tempat yang aman di sini?", "a": [
                "Hanya desa ini. Api unggun Kael masih menyala, dan getah hitam enggan mendekat ke cahayanya.",
                "Selama api itu hidup, selama itu pula kita bernapas.",
            ]},
        ],
    },
    {
        "id": "kael", "name": "KAEL", "role": "PRAJURIT ERDTREE YANG TERLUKA", "kind": "guard", "x": 2500.0, "facing": -1, "scale": 1.0, "sit": true,
        "greet": [
            "Kh... kau Raka? Oren pernah bercerita. Maaf aku tak bisa berdiri menyambutmu.",
        ],
        "again": "Tanyakan saja. Aku masih punya napas untuk bicara.",
        "topics": [
            {"q": "Apa yang terjadi padamu?", "a": [
                "Aku penjaga gerbang Erdtree. Saat gerhana datang, Tree Sentinel — komandanku — berbalik menyerang kami semua.",
                "Aku selamat hanya karena ia memilih mengejar yang lain lebih dulu.",
            ]},
            {"q": "Ceritakan tentang Tree Sentinel.", "a": [
                "Ia menunggang kuda berbaja. Tebasan halberd-nya lambat tetapi jangkauannya panjang dan menghancurkan.",
                "Perisainya sebesar pintu. Jangan menyerang membabi buta, dan jangan pernah berdiri diam di depannya.",
            ]},
            {"q": "Bagaimana cara mengalahkannya?", "a": [
                "Perhatikan aba-abanya. Sebelum menebas ia mengangkat halberd, lalu zona peringatan muncul di tanah.",
                "Tangkis dengan [{parry}] saat tebasan tiba, atau [{dash}] melewatinya. Setelah itu serang — [{attack}] untuk kombo, [{heavy_attack}] untuk tebasan berat.",
            ]},
            {"q": "Kenapa ia bisa berubah seperti itu?", "a": [
                "Getah hitam tidak mengubahnya sendirian. Sesuatu di bawah Erdtree memanggilnya... suara dentang itu.",
                "Kurasa ia masih berjuang di dalam sana. Karena itu, bila kau bisa, jangan membencinya.",
            ]},
        ],
    },
    {
        "id": "lumi", "name": "LUMI", "role": "ANAK DESA", "kind": "child", "x": 2860.0, "facing": -1, "scale": 0.72,
        "greet": [
            "Kakak yang punya tongkat bercahaya! Lihat, lampuku masih menyala!",
        ],
        "again": "Mau tanya apa lagi, Kak?",
        "topics": [
            {"q": "Kenapa kau sendirian di sini?", "a": [
                "Ibu pergi mencari kunang-kunang untuk lampu. Aku harus menunggu sampai ia kembali.",
                "Kak Oren bilang aku boleh menjaga lampunya. Jadi aku tidak takut.",
            ]},
            {"q": "Apakah kau melihat sesuatu malam itu?", "a": [
                "Pohonnya menangis cahaya emas... lalu ada bayangan bungkuk bermata putih berdiri di antara akar.",
                "Ia tidak bergerak. Ia hanya... menunggu. Aku bersembunyi di bawah meja Kak Sela.",
            ]},
            {"q": "Apa kata orang-orang soal langit yang merah?", "a": [
                "Kata Kakek, matahari sedang ditelan dan belum mau dimuntahkan.",
                "Tapi aku punya satu doa: kalau Kakak mengalahkan monsternya, langit pasti terang lagi.",
            ]},
            {"q": "Kau punya sesuatu untukku?", "a": [
                "Aku menemukan koin-koin berkilau di dekat batu itu. Ambil saja! Kakak lebih butuh daripada aku.",
            ], "gift": {"coins": 8}},
        ],
    },
]
