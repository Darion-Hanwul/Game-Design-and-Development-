THE LAST FOREST — ENHANCED (Godot 4.7)

BUKA: ekstrak ZIP -> Godot 4.7 -> Import project.godot -> F5.

KONTROL
A/D gerak, SPACE lompat, J serang, I serangan berat, K dash, H potion,
L nature heal (stage 3+), R rage, U skill tree, ESC pause.

PERUBAHAN BESAR
- Seluruh karakter, musuh, dan boss digambar ulang sebagai pixel-art beranimasi
  (pahlawan: 8 animasi; 5 musuh dengan 3 varian warna per tema).
- Stage 1-4 kini memiliki TATA LETAK, RINTANGAN, dan LATAR yang berbeda:
  1 Greenwood Forest, 2 Darkwood (kanopi + platform bergerak),
  3 Crystal Cavern (stalaktit jatuh, uap, lantai runtuh, platform bergerak),
  4 Corrupted Swamp (kolam racun, semburan api, lantai runtuh, jurang lebar).
- Stage 5 (The Last Sanctuary): arena reruntuhan bernuansa biru seperti referensi.
  Last boss dua wujud: THE PALE WARDEN (surai putih) -> VOID COLOSSUS (ungu).
  Boss kini menyerang dengan telegraf merah yang terlihat.
- HIDDEN BOSS (opsional, THE HOLLOW KING) di Stage 6. Lokasinya tidak ditandai.
  Cara membuka: kalahkan last boss, lalu lakukan serangan berat (I) di ujung
  paling barat (kiri) arena -> retakan dimensi muncul -> masuki.
- Bug diperbaiki: akses player.hidden pada enemy.gd (menyebabkan error AI).

Aset dibuat oleh skrip Python di folder tools/ (python3 tools/make_assets.py).

UPDATE: SKILL TREE, PILIH STAGE, AUTO HEAL
------------------------------------------
- Pohon kemampuan (tombol U): 120 node di 6 jalur (Pedang, Baja, Pemulihan, Angin, Amarah, Rezeki).
  Geser dengan mouse, zoom dengan scroll, klik node untuk membeli (harus terhubung ke node yang sudah dimiliki).
  Lingkaran biru = minor (1 koin), berlian hijau = notable (3 koin, kemampuan unik), kotak merah = keystone (7 koin).
  Tombol RESET mengembalikan semua koin.
- Progres disimpan otomatis (user://last_forest_save.cfg). Setelah tamat, menu utama punya tombol PILIH STAGE.
- Auto heal hanya menyala saat TIDAK battle (tidak ada musuh dekat/waspada dan tidak baru memukul/dipukul).
  Efek: aura hijau + tanda plus di sekitar pemain dan tulisan AUTO HEAL di HUD.

AKSES STAGE 6 (HIDDEN BOSS)
---------------------------
- Kalah dari The Pale Warden (Stage 5) -> pemain terhempas ke jurang dan masuk Stage 6 dengan HP penuh.
- Kalahkan The Hollow King lalu masuk gerbang -> kembali ke arena The Pale Warden (Stage 5) dengan HP penuh.
- Mengalahkan The Pale Warden setelah menang di Stage 6 membuka TRUE ENDING.
- Kalah di Stage 6 hanya mengulang Stage 6. Retakan rahasia lama sudah dihapus.

THE HOLLOW KING (HIDDEN BOSS) - DESAIN BARU
-------------------------------------------
- Desain baru: bayangan bungkuk bermata putih dengan lengan cakar panjang (sprite dibuat oleh tools/art_hollow_king.py).
- KEBAL terhadap semua skill pohon kemampuan: bonus damage, kritis, rage, execute, lifesteal, dll tidak berlaku.
  Setelah perisai hancur, ia hanya menerima damage dasar serangan (J = 25, I = 55).
- Punya PERISAI 999 di setiap fase. Perisai hanya bisa dilukai dengan skill jalur PEMECAH (jalur ke-7, warna teal) di pohon skill.
  Saat terhempas ke Stage 6, 3 node awal PEMECAH (termasuk "Penembus Perisai") diberikan gratis.
- 2 FASE: Fase 1 (HP 2000 -> 1000), Fase 2 (HP 1000 -> 0) dengan perisai baru dan serangan baru (bola bayangan pengejar).
- Saat perisai hancur, boss terjatuh beberapa detik sehingga bisa diserang habis-habisan.


UPDATE — STAGE 5 / COMBAT AI
- Stage 5 final boss is now PROMISED CONSORT RADAHN, drawn as a gravity warlord riding a dark, black-bladed beast inspired by Maliketh.
- Boss phases: three phases with twin cleaves, beast stomp, black flame, starfall, gravity pull, mounted rush and gravity burst.
- Player parry: press F shortly before an incoming attack. A successful front-facing parry cancels the hit and performs a nearby counterattack. Parry has a short timing window and cooldown.
- Enemy AI architecture:
  * FSM controls patrol, alert, chase, windup, attack, recover, retreat, hurt and search.
  * Raycast-based navigation steering checks ground gaps and walls; enemies jump to traverse obstacles.
  * Behavior-tree selector prioritizes defensive responses.
  * Decision tree selects guard, dodge or hold based on enemy archetype and threat.
  * Fuzzy logic estimates threat from player distance, vertical alignment and attack animation.
  * Rule-based system applies archetype-specific combat rules.
  * Procedural variation gives each enemy instance a small behavior bias; boss attack patterns are shuffled and distance/phase dependent.
Controls: F = Parry, J = Attack, I = Heavy Attack, K = Dash, Space = Jump.

GAMEPAD / CONTROLLER SUPPORT
Gamepad XInput-style (Xbox layout) and most controllers supported by Godot are mapped through Project Settings > Input Map.
- Left stick / D-pad: move and navigate menus
- A / Cross: jump and confirm menu
- X / Square: light attack
- Y / Triangle: heavy attack
- B / Circle: dash
- LB / L1: potion
- RB / R1: parry
- LT: nature heal (available from Stage 3)
- R3: rage
- L3: skill tree
- Start: pause / resume
Connect the controller before launching the game. Button labels can differ between controller models.

UPDATE ANIMASI & BUGFIX (23-11-2026)
- Memperjelas tipe dx menjadi float pada AI boss Radahn untuk mencegah error inferensi tipe.
- Merapikan pola State.IDLE pada match state (pastikan baris ini ditulis persis `State.IDLE:`).
- Gerak horizontal player kini memakai akselerasi dan pengereman agar start/stop lebih natural.
- Pergerakan patrol/chase musuh memakai akselerasi bertahap, bukan perubahan kecepatan mendadak.
- Animasi Maliketh/Radahn menyesuaikan bob, langkah kaki, surai, dan sway rider terhadap kecepatan gerak.
- Serangan charge memakai easing smoothstep agar akselerasi dan berhentinya lebih lembut.

Jika project lama masih terbuka di Godot, tutup lalu buka kembali project ini agar script hasil update dimuat ulang.


STAGE 5 UPDATE — THE ECLIPSE OF STARS
- Radahn now has four phases: two mounted phases with Maliketh, then two on-foot phases.
- Phase 3 removes the mount completely and changes Radahn's hurtbox and visual silhouette.
- Phase 4 adds faster, heavier star/gravity attacks and multi-hit sword combinations.
- Stage 5 now uses an abyss/eclipse palette and a redesigned eclipse arena.
- Added a mixed pre-boss enemy gauntlet using the project's available enemy archetypes.


UPDATE — PROLOG, OBJECTIVE & PRESENTATION
- Prolog diperluas menjadi pembuka cerita dengan Forest Keeper sebagai NPC yang memiliki beberapa dialog.
- Setelah percakapan, pemain menyaksikan pertemuan awal dengan Starscourge Radahn. Adegan ini adalah boss encounter sinematik yang memang tidak dapat dimenangkan pada awal cerita; pemain dipaksa mundur secara naratif lalu memulai Stage 1, sehingga progres tidak softlock.
- Objective HUD kini menampilkan tujuan naratif yang berbeda untuk setiap stage, selain hitungan target tersisa.
- Menu utama mendapat identitas Eclipse Edition dan tagline cerita baru.

OBJECTIVE STAGE
1. Greenwood Forest — kalahkan penjaga terkorupsi dan capai gerbang.
2. Darkwood — lewati kanopi dan kalahkan para pemburu.
3. Crystal Cavern — hancurkan pertahanan kristal dan bertahan dari runtuhan.
4. Corrupted Swamp — seberangi racun dan kalahkan penjaga akar.
5. The Eclipse of Stars — kalahkan pasukan gerhana, lalu hadapi Radahn.
6. The Abyss — pecahkan perisai Hollow King dan temukan jalan kembali.


=== UPDATE: ASET DETAIL 2x, DUEL TREE SENTINEL, RADAHN AKURAT ===
ASET
- Semua sprite hero/musuh/mini boss (Root Golem) dirender ulang 2x lebih halus (tools/artlib.py: K=2) + "detail pass"
  (volume, grain material, rim light, dither). Golem/Wolf/Goblin punya detail baru (kristal, akar, lumut, bulu, zirah).
- Boss BARU berbasis sprite rig (tools/art_radahn.py): Maliketh, Radahn (helm singa, zirah, pedang melengkung), Tree Sentinel
  (kuda berzirah, kesatria emas, halberd, perisai Erdtree). Menu utama kini menampilkan Radahn sprite (scripts/menu_boss.gd).
- Regenerasi aset: cd tools && python3 make_assets.py
PROLOG
- Prolog kini berakhir dengan duel melawan TREE SENTINEL (scenes/stage_0.tscn, scripts/tree_sentinel_boss.gd), lalu gerbang -> Stage 1.
HP PENUH TIAP FASE
- boss_base.gd: setup_phases([...]); saat HP fase habis, fase baru dimulai dengan HP PENUH. Radahn: [1800,2000,2200,2400].
  The Hollow King: [1000,1000].
MOVESET RADAHN (mengacu wiki Elden Ring) — damage dikalibrasi ke HP dasar 100 (ER bergantung stat pemain)
- Fase 1 (Starscourge): Radahn's Rain, Gravity Arrow, Scattershot, Double Blade Slash, Upwards Slash, Cross Slash,
  Slam/Sweep Combo, Quick Swings, Gravity Stomp, Cragblade, Starcaller Cry, Collapsing Stars, Jumping Slam, Gravity Dive.
- Fase 2: Meteor Impact (pembuka), Levitating Meteors, Spinning Attack + gerakan mounted lainnya.
- Fase 3/4 (Promised Consort): Spinning Gravity Bomb, Six-Slash Combo, Slash/Swing Combo, Cross Slash+gelombang, Hit Combo,
  Double Slash+Uppercut, Somersault Slam, Bloodflame Slash, Gravity Meteor, Starcaller Cry; Fase 4 + Light of Miquella, Promised
  Consort, Lightspeed Slash/Dash/Side Dash, Ring of Light, Miquella's Grab (charm lalu grab kedua = fatal), Meteor Rain (<25% HP).
CATATAN: kode ditulis tanpa bisa dijalankan di Godot di lingkungan ini; jika ada error parse saat dibuka, kirim pesan errornya.


=== UPDATE: ASET DETAIL 2X + RADAHN AKURAT + PROLOG TREE SENTINEL ===
• Semua sprite hero/musuh/mini boss (Root Golem) dirender 2x (ART_K=2) + detail pass (volume, grain, rim light, dither)
  dan dekorasi baru (golem: tanduk ranting, kristal, rune; wolf: bulu & topeng tulang; goblin: pelindung bahu).
• Boss baru berbasis rig sprite (tools/art_radahn.py): Maliketh, Radahn (naik kuda & berjalan kaki dengan tanduk omen),
  Tree Sentinel. Menu utama memakai rig Radahn yang sama. Jalankan: python3 tools/make_assets.py (butuh Pillow, numpy, scipy).
• HP PENUH TIAP FASE: boss_base.setup_phases([...]). Radahn: 1800/2000/2200/2400 (total 8400). Hollow King: 1000/1000.
  Bilah HP terisi kembali dengan animasi saat fase baru, boss kebal selama transisi.
• Moveset Radahn mengikuti Elden Ring (fase 1-2 Starscourge: Radahn's Rain, Gravity Arrow, Scattershot, Double Blade Slash,
  Upwards Slash, Cross Slash, Slam/Sweep, Quick Swings, Gravity Stomp, Cragblade, Starcaller Cry, Collapsing Stars,
  Jumping Slam, Gravity Dive, Meteor Impact, Levitating Meteors, Spinning Attack; fase 3-4 Promised Consort: Six Slash,
  Slash Swing, Hit Combo, Cross Slash Wave, Somersault Slam, Bloodflame, Gravity Meteor, + Light of Miquella, Lightspeed,
  Ring of Light, Miquella's Grab (charm lalu fatal), Meteor Rain). Damage = persen HP dasar pemain 100 (bukan angka ER literal).
• Prolog = duel Tree Sentinel (stage_0.tscn, HP 1400): overhead, sweep, combo, thrust, gallop charge, horse stomp.


UPDATE — UI ADAPTIF KEYBOARD / GAMEPAD
--------------------------------------
- Game mendeteksi perangkat TERAKHIR yang dipakai (autoload "Prompts", scripts/input_prompts.gd).
  Tekan tombol gamepad / gerakkan stick -> semua UI berubah ke ikon gamepad.
  Tekan keyboard / klik mouse (atau gerakkan mouse) -> UI kembali ke keycap keyboard.
- Ikon gamepad menyesuaikan jenis controller: Xbox (A/B/X/Y berwarna), PlayStation (silang/lingkaran/kotak/segitiga,
  L1/R1/L2/R2/OPTIONS) dan Nintendo Switch. Kursor mouse disembunyikan saat memakai gamepad.
- Yang ikut berganti: petunjuk kontrol di HUD (panel kanan bawah), tombol potion, "RAGE SIAP [..]", pesan/toast
  (mis. "Parry [F]" -> "Parry [RB]"), layar KONTROL, footer menu, menu jeda, pilih stage, skill tree, prolog.
- Pohon kemampuan kini bisa dipakai tanpa mouse: stick/D-pad/panah pilih node, A/Enter beli, LB/RB zoom, B/ESC/START tutup.
- Perbaikan: navigasi menu dengan keyboard (panah/W/S, Enter/Space, ESC) sebelumnya hilang karena aksi ui_* hanya
  berisi tombol gamepad. Aksi baru "interact" (E / A) untuk dialog prolog. B/ESC pada menu jeda = lanjutkan.
- Menambah tombol baru: ikon cukup memakai nama aksi InputMap, mis. UI.glyph("parry") atau
  UI.prompt_bar([[["parry"], "PARRY"]]). Di teks, tulis {parry} dan lewatkan ke Prompts.fmt().


UPDATE — PARRY GAYA SEKIRO
--------------------------
- Parry = GUARD. Tekan tombol parry (F / RB): pedang terangkat mulus. 0.20 detik pertama = PERFECT PARRY (deflect);
  setelah itu guard biasa (block: hanya 25% damage masuk, tanpa serangan balik). Tahan tombol untuk terus guard
  (gerak melambat). Menyerang / dash membatalkan guard. Serangan lingkungan (hazard) tidak bisa ditangkis.
- Animasi baru 16 frame (angkat pedang -> guard -> tangkisan -> pulih) + 4 frame guard loop, dibuat oleh
  tools/art_hero.py (parry_frames / guard_frames); regenerasi hanya parry: python3 tools/make_parry_only.py
- Perfect parry: sapuan bilah, kilatan + percikan api, cincin kejut, hit-stop singkat, guncangan & zoom kamera,
  suara denting logam (disintesis dalam kode, scripts/parry_sfx.gd), dan bonus damage x1.5 selama 1.2 detik (riposte).
- Melawan BOSS: perfect parry membuat boss terguncang 2.4 detik (serangan dibatalkan, condong ke belakang,
  damage yang diterima x1.5) - "POSTURE BREAK".
- THE HOLLOW KING: perfect parry menghancurkan PERISAI SEMENTARA (6.5 detik) dan menjatuhkannya. Selama itu semua
  serangan melukai HP langsung. Setelah waktu habis perisai pulih dengan sisa nilainya.
- Musuh biasa: perfect parry membuat musuh terpental, stun lebih lama, dan menerima 45 damage.


=== UPDATE: FIX RADAHN FASE 2, SAVE/LOAD, EQUIPMENT & NEW GAME+ ===
FIX BOSS (Radahn fase 2 "IMMUNE")
- Penyebab: saat Meteor Impact (pembuka fase 2) Radahn memakai flag `invuln` agar "menghilang", dan flag itu
  bisa tertinggal aktif; transisi fase juga mengunci HP 2.4 detik.
- Sekarang: menghilang memakai flag terpisah `untargetable` (serangan lewat tanpa tulisan IMMUNE, tidak mengunci HP),
  otomatis dilepas saat boss mendarat / keluar dari serangan / diparry. Transisi fase 1.2 detik.
- Pengaman (watchdog) di radahn_maliketh_boss.gd: jika phase_pending > 1.8 detik atau boss tak tersentuh > 7 detik,
  keduanya dipaksa selesai, sehingga HP boss TIDAK mungkin terkunci selamanya.

SAVE / LOAD
- Menu jeda (ESC): SIMPAN GAME [F5] dan LOAD GAME [F9]. F5/F9 juga bisa dipakai langsung saat bermain.
- Menu utama: tombol LOAD GAME muncul jika ada petualangan tersimpan (menampilkan stage, NG+, koin).
- Autosave tiap pindah stage. Data: stage, HP, koin, potion, skill tree, dash, equipment, level NG+.
- Catatan: load memulai ulang STAGE tempat terakhir menyimpan (posisi/musuh di dalam stage tidak disimpan).

EQUIPMENT: STARSCOURGE RADAHN SET
- Didapat saat mengalahkan Radahn (last boss) di Stage 5. Digambar di hero: helm singa bertanduk + surai merah
  (memakai sprite rad_head), zirah dada emas, pelindung bahu berduri, jubah merah. Posisi helm mengikuti kepala
  di semua animasi (scripts/armor_data.gd, scripts/radahn_armor.gd).
- Bonus: +20% damage, -15% damage diterima, +15% HP maks, +50% tahan terpental.
- Hanya aktif di NEW GAME +. Pakai/lepas: tombol [C], menu jeda, atau menu utama.

NEW GAME +
- Setelah tamat: tombol NEW GAME + di layar tamat dan di menu utama.
- Dibawa: skill tree, koin, potion, dash, equipment. Musuh & boss: HP +60% per level NG+, damage ke pemain +30%.
- Dapat diulang (NG+2, NG+3, ... makin sulit). Banner stage menampilkan "NG+N".


=== UPDATE: MENU SINEMATIK, ANIMASI SERANG/PARRY BARU, SENJATA OP RADAHN ===
MENU UTAMA (gaya Ghost of Tsushima)
- Hanya sebuah KATANA tertancap di hamparan rumput saat senja. Tidak ada karakter/musuh lagi di menu.
- Langit senja + gunung berkabut + tiga lapis rumput (bergoyang oleh shader angin), padang bunga & pampas,
  kain merah berkibar di gagang, kelopak/debu cahaya tertiup angin, kilau yang menyapu bilah, berkas cahaya matahari,
  suara angin (disintesis), parallax mengikuti mouse, intro kamera menarik mundur lalu mendorong maju sangat pelan.
- Aset dibuat oleh tools/art_menu.py (assets/menu/*.png + scripts/menu_art_data.gd). Skrip: menu.gd, menu_sword.gd, menu_ambience.gd.
ANIMASI (gabungan Sekiro + Ghost of Tsushima + Elden Ring)
- Pedang kini KATANA melengkung (hamon, tsuba, gagang berbelit), pegangan dua tangan pada pose berat/guard.
- Serangan ringan [J] = KOMBO 3 TEBASAN mengalir (tekan berulang): tebasan diagonal turun -> tebasan balik naik -> sapuan
  berputar lebar dengan lunge (GoT). Damage terjadi tepat pada frame bilah mengenai (bukan saat tombol ditekan). Input disimpan (buffer).
- Serangan berat [I] (Elden Ring): angkat dua tangan, tahan sejenak, lalu hantam ke tanah dengan gelombang kejut, debu & guncangan.
- Parry [F] (Sekiro): guard dua tangan lalu deflect tajam, DUA ARAH BERGANTIAN (menebas turun / menyapu naik), percikan api,
  hit-stop, jejak bilah. Setelah PERFECT PARRY muncul tanda SERANG! -> tekan [J] = RIPOSTE (tusukan balasan, damage besar).
- Jejak tebasan mengikuti posisi ujung pedang tiap frame (hero_data.gd), suara tebasan/hantaman disintesis (parry_sfx.gd).
- Regenerasi sprite hero: python3 tools/make_hero_only.py (butuh Pillow, numpy, scipy).
SENJATA OP: STARSCOURGE GREATSWORD
- Didapat saat Radahn (last boss Stage 5) tumbang, disertai banner "GREAT ENEMY FELLED" + kartu item. Disimpan otomatis.
- Dipakai di NEW GAME + (otomatis terpasang saat NG+ dimulai). Pakai/lepas: tombol [V], menu jeda, atau menu utama.
- Sprite hero berganti ke set "hero_star" (bilah ungu-emas, alur bara) + aura bara.
- Bonus: +150% damage, +60% damage serangan berat, +25% kecepatan serang, +30% jangkauan, 20% kritis (+60% dmg kritis),
  5% lifesteal, +50% damage eksekusi (<30% HP). Heavy & tebasan ke-3 melepas GELOMBANG GRAVITASI (gravity_wave.gd);
  riposte 1.8x lebih kuat. Catatan: The Hollow King tetap kebal bonus skill (hanya damage dasar), sesuai desain lama.
- Save lama yang sudah tamat otomatis mendapat senjata ini.
CATATAN: kode ditulis tanpa bisa dijalankan di Godot di lingkungan ini; bila ada error parse, kirim pesan errornya.


=== UPDATE: 40 SKILL BARU (ELDEN RING / GHOST OF TSUSHIMA / SEKIRO) ===
- 3 jalur baru di pohon kemampuan [U]: H GERHANA (Elden Ring, 20 node), I SAMURAI (Ghost of Tsushima, 10 node),
  J SHINOBI (Sekiro, 10 node) = 40 node. Terbuka setelah Radahn tumbang; efeknya aktif di NEW GAME + (deskripsi diberi tanda [NG+]).
- GERHANA: Langkah Anjing Pemburu (dash i-frame), Api Redmanes (heavy membakar), Hentakan Gravitasi (guncangan + tarik musuh),
  Sumpah Emas (buff damage setelah potion), Seruan Starcaller (gelombang gravitasi saat musuh tewas), Sambaran Petir (dash menyambar),
  keystone Great Rune Starscourge (+35% damage, +20% HP, heavy & tebasan ke-3 melepas gelombang gravitasi).
- SAMURAI: Resolve Tangkisan (heal tiap perfect parry), Standoff (buff damage setelah membunuh), Sikap Angin (+kecepatan serang/lari),
  keystone Hantu Tsushima (jendela parry +0.10s, riposte +100%).
- SHINOBI: Deflect Presisi (jendela parry +0.06s), Mikiri Counter (dash kebal + tusuk), Petasan Shinobi (parry meledakkan area),
  keystone Deathblow Shinobi (riposte x6 ke musuh biasa; boss tidak terpengaruh).
- Aura Starscourge Greatsword kini memakai lidah api oranye dan percikan petir biru (terinspirasi gambar referensi pedang api + petir).


== UPDATE: Prolog interaktif, Potion & Koin baru ==
- FIX: tree_sentinel_boss.gd — fungsi `_set(s: State)` bentrok dengan `Object._set()` bawaan Godot
  (error "The function signature doesn't match the parent"). Diganti nama menjadi `_goto()`.
- Potion & Koin: gambar baru di scripts/pickup_art.gd (koin emas berputar dengan kilau & percikan,
  botol ramuan kaca dengan cairan bergelombang, gelembung, salib penyembuh, gabus). Ada efek ledakan saat diambil.
  HUD (ue_hud.gd + hud_icon.gd): panel koin dengan ikon berputar dan ikon potion yang "pop" saat jumlahnya berubah.
- Prolog (scripts/prolog.gd) sekarang berupa stage yang bisa dijelajahi: DESA AKAR TUA.
  Jalan dengan pemain asli, lompat ke panggung kecil, kumpulkan koin & potion.
  Tekan [E] / tombol A (gamepad) di dekat NPC untuk bicara, lalu pilih pertanyaan tentang apa yang terjadi di hutan.
  6 NPC: Oren (penjaga hutan), Bram (pandai besi), Sela (tabib - memberi ramuan & koin), Joro (pemburu),
  Kael (prajurit Erdtree terluka - tips melawan Tree Sentinel), Lumi (anak desa - melihat bayangan bungkuk bermata putih).
  Tanyai minimal 4 warga agar Gerbang Akar terbuka; masuk gerbang -> Tree Sentinel muncul -> pertarungan prolog (stage_0).
  Teks dialog ada di scripts/prolog_npcs.gd (mudah diubah / ditambah).


== UPDATE: Main menu disederhanakan ==
- Menu utama kini hanya: MULAI GAME, OPTION, KELUAR.
- MULAI GAME berisi: PETUALANGAN BARU, LOAD GAME, SAVE GAME, NEW GAME +, PILIH STAGE, KEMBALI
  (LOAD/SAVE nonaktif bila belum ada data; NEW GAME + & PILIH STAGE terbuka setelah game tamat).
- OPTION berisi: KONTROL (daftar tombol keyboard/gamepad), equipment & senjata (bila sudah terbuka), KEMBALI.
- Esc / tombol batal = kembali satu halaman.
- Layar PILIH STAGE dirapikan: jarak huruf dikurangi, kartu lebih lega (padding), ringkasan progres dipisah.


== UPDATE: Kesulitan, Tree Sentinel kabur, arena luas, AI ==
- Menu: MULAI GAME > PETUALANGAN BARU > pilih EASY / NORMAL / HARD / EXTREME / RAKA MUST DIE
  (menambah damage dan kecerdasan musuh). Teks "THE ECLIPSE EDITION" diberi jarak; tag "PILIH STAGE" dicerahkan.
- Prolog (stage_0): arena diperluas (2400 -> 3600 px). Tree Sentinel tidak bisa dikalahkan: HP-nya berhenti di 50%,
  lalu ia melarikan diri dengan kudanya dan gerbang terbuka.
- Stage 4: dunia diperpanjang (5600 -> 7800 px). Di ujung (sebelum gerbang ke Stage 5) Tree Sentinel muncul kembali di arena luas
  yang dibuat prosedural; kali ini harus dikalahkan (HP 3800) agar gerbang terbuka.
- AI: lihat AI_NOTES.txt (FSM, behavior tree, fuzzy logic, decision tree, rule-based, PCG).


== UPDATE: Bug api + musuh Archer & Mage ==
- FIX: player.gd `_update_burn` — error "Trying to assign invalid previously freed instance" (musuh yang sudah mati masih
  tersimpan di daftar terbakar). Variabel tidak lagi diberi tipe Node sebelum dicek is_instance_valid().
- Musuh baru ARCHER (pemanah): menjaga jarak, menembak panah lurus yang cepat; garis bidik merah muncul saat menarik busur.
- Musuh baru MAGE (penyihir): bola sihir lambat yang sedikit mengejar; blink menjauh bila didekati.
- Panah/bola sihir bisa di-PARRY: dipantulkan balik dan melukai musuh (damage x3). Pada kesulitan tinggi menembak 2x.
- Sprite dibuat di tools/art_enemies.py (fungsi archer/mage); jalankan tools/make_ranged.py untuk membuat ulang hanya keduanya.
- Disebar di Stage 1-4 (scripts/level_data.gd). Proyektil: scripts/enemy_projectile.gd.


== UPDATE: Tanah & jebakan lebih bagus ==
- Tanah (earth.gd): tanah berlapis dengan variasi warna & strata, humus lumut di bawah rumput, rumput dua lapis,
  bunga bercahaya / bunga putih / jamur / kerikil, bayangan kedalaman, sulur & akar menggantung di platform melayang.
  Tema gua (kristal berkelompok bercahaya), rawa (lendir menetes + jamur berpendar), reruntuhan & jurang (retakan + rune bercahaya).
- Jebakan duri (scripts/spike_trap.gd): pelat logam berpaku, 5 duri berfacet, ujung berkilau, noda darah, berpendar sesuai tema,
  berkedip & bergetar saat pemain mendekat (damage tetap 20).
- Stalaktit: pangkal batu, facet 3 warna, tetesan air, debu + tanda target merah di tanah sebelum jatuh.
- Semburan uap/api: corong batu, retakan menyala, cincin peringatan, semburan berlapis meliuk + percikan.
- Kolam racun: cekungan batu, cairan berlapis, permukaan bergelombang, gelembung pecah, tengkorak peringatan (ungu di rawa).
- Platform rapuh: retakan muncul bertahap + serpihan; platform bergerak: pelat logam, rune, pendorong bercahaya.


== UPDATE: Tampilan sinematik ==
- scripts/cinematic.gd: post-process layar (shader) — tonemapping ACES, bloom dari mipmap, color grading split-tone per tema
  (hutan hangat, gua cyan, rawa magenta, reruntuhan biru baja, jurang ungu, prolog merah gerhana), chromatic aberration di tepi,
  penajaman, kabur tepi (depth-of-field), vinyet, film grain. HUD tetap tajam di atas efek.
- Berkas cahaya volumetrik + debu (god_rays.gd), kabut tanah bergeser (mist_layer.gd).
- Pencahayaan aditif murah (light_blob.gd): cahaya mengikuti pemain, koin/potion berpendar, gerbang, api unggun, tungku, kristal.
- Bayangan kontak lembut di bawah pemain dan musuh; MSAA 2D diaktifkan (project.godot) agar tepi bentuk halus.
- Glow bawaan WorldEnvironment dinaikkan. Menu & Pilih Stage mendapat post-process ringan.
- Mematikan semua efek: ubah `const ENABLED := true` menjadi false di scripts/cinematic.gd.
  Menyetel tampilan: parameter exposure / tone_mix / bloom_amount / vignette ada di POST_SHADER pada file yang sama.


== UPDATE: Musik latar + tampilan lebih sinematik ==
- MUSIK (autoload `Music`, scripts/music.gd): crossfade otomatis antar-lagu, lagu berulang mulus, volume tersimpan
  (MULAI/OPTION > MUSIK: MATI / PELAN / SEDANG / KERAS).
  Lagu ORISINAL per stage (dibuat oleh tools/make_music.py, bukan salinan lagu game komersial):
    menu (megah-tenang) • prolog (folk desa) • stage_1 Greenwood (seruling & harpa) • stage_2 Darkwood (drone & paduan suara gelap)
    stage_3 Crystal Cavern (bel kaca) • stage_4 Swamp (drone aneh + tetesan) • stage_5 Last Sanctuary (epik: choir, taiko, kuningan)
    stage_6 Abyss (void dalam) • boss_sentinel (drum perang; juga saat Tree Sentinel bangun di ujung Stage 4).
- LAGU GAME FAVORITMU: taruh file .ogg / .mp3 / .wav di assets/music/custom/ dengan NAMA YANG SAMA
  (mis. stage_1.ogg, boss_sentinel.mp3). File itu otomatis menggantikan lagu bawaan dan di-loop. Hapus file untuk kembali ke bawaan.
  (Musik game komersial tidak disertakan karena berhak cipta — pakai file milikmu sendiri.)
- TAMPILAN: lapisan depan layar (foreground_fx.gd) — siluet rumput bergoyang dengan parallax + partikel suasana tiap tema
  (daun jatuh, kilau kristal, spora, debu, bara, bintik void); goresan cahaya anamorfik pada sorotan terang di cinematic.gd.


== UPDATE: Gaya musik latar (paket lagu) ==
- Option > GAYA MUSIK: STANDAR / SPIRIT FOREST / MELANKOLIS / EPIK. Setiap paket berisi 9 lagu orisinal (menu, prolog, stage 1-6, boss)
  di assets/music/<paket>/, dibuat oleh tools/make_music.py (python3 tools/make_music.py spirit melankolis epik).
    SPIRIT FOREST: etereal & hangat — marimba, kalimba, seruling, paduan suara tanpa lirik, drum tangan.
    MELANKOLIS: piano & gesek yang pilu dan sunyi.
    EPIK: orkestra gelap — paduan suara, taiko, kuningan, gesek rendah.
- Lagu ORISINAL, bergaya/bersuasana seperti genre soundtrack game petualangan; bukan salinan lagu Kena: Bridge of Spirits atau game lain (berhak cipta).
- Mau lagu persis dari game favoritmu? Taruh file milikmu di assets/music/custom/ (lihat CARA_PAKAI.txt di sana) — itu selalu diutamakan.


== UPDATE: Dua gaya musik baru ==
- Option > GAYA MUSIK kini ada 6 pilihan: STANDAR / SPIRIT FOREST / MELANKOLIS / EPIK / JEPANG / RETRO 8-BIT.
    JEPANG: koto, shakuhachi, dan taiko dengan skala tradisional Jepang (in, yo, hirajoshi) — tenang & khidmat.
    RETRO 8-BIT: gelombang kotak & segitiga + drum noise ala konsol klasik, tempo cepat.
  Semua lagu ORISINAL (bukan salinan lagu game mana pun). Dibuat ulang dengan: python3 tools/make_music.py jepang retro
  (butuh numpy, scipy, ffmpeg). Lagu kustom di assets/music/custom/ tetap paling diutamakan.


== UPDATE: HUD gaya Kena: Bridge of Spirits ==
- ue_hud.gd dirombak: orb roh di kiri-bawah (cincin progres RAGE; berpendar & berdenyut saat siap/aktif), bilah HP cyan tipis dengan jejak
  damage dan titik cahaya di ujung (berdenyut hangat saat HP rendah); kanan-bawah: pip ramuan (lingkaran cyan) + berlian jumlah koin.
- Bilah boss (boss_bar.gd): garis merah tipis di tengah atas dengan nama boss samar & berjarak huruf, jejak damage, garis cyan untuk perisai.
- Petunjuk kontrol dirapikan: satu baris kapsul di tengah-bawah, ikon otomatis keyboard/gamepad, memudar setelah 8 detik dan muncul lagi saat
  berganti keyboard/gamepad. Panel koin di kanan-atas dihapus (pindah ke berlian kanan-bawah).


== UPDATE: HUD gaya Spider-Man, efek sinematik dimatikan ==
- Efek post-process "sinematik" di semua stage (bloom, god rays, kabut, grain, cahaya aditif) dimatikan: scripts/cinematic.gd -> ENABLED := false
  (ubah ke true bila ingin menyalakannya lagi).
- HUD (ue_hud.gd): NYAWA di kiri-atas (bilah putih bersegmen + jejak damage + meter RAGE 5 segmen di bawahnya),
  POTION & KOIN di kanan-atas dengan angka besar (potion "x3", merah saat habis), objektif di bawahnya,
  daftar TOMBOL berbaris ke bawah di kiri-bawah (ikon otomatis keyboard/gamepad, memudar setelah 8 detik),
  subtitle/pesan di tengah-bawah. Bilah boss tetap di tengah-atas.


== UPDATE: Objektif rapi, layar penuh, daftar tombol di kanan, opasitas UI ==
- Objektif di kanan-atas kini dibungkus otomatis (maks. beberapa baris) sehingga tidak terpotong di tepi layar.
- LAYAR PENUH: Option > LAYAR PENUH, atau tombol F11 / Alt+Enter di mana saja. Pilihan tersimpan (user://settings.cfg).
- Daftar tombol / tutorial dipindah ke KANAN-BAWAH (FPS pindah ke kiri-bawah).
- OPASITAS UI: Option > OPASITAS UI (0% - 100%, per 10%), atau tombol F10 saat bermain. Berlaku untuk HUD, bilah boss, dan skor Endless.
  Kode: scripts/settings.gd (autoload "Settings").
- Opasitas UI kini bisa sampai 0% (per 10%; panah kiri/kanan di Option, F10 menurunkan 10% lalu kembali 100%). Tombol di halaman Option dirapatkan
  supaya tidak menimpa keterangan di bawahnya.
