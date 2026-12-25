# STRIKE FLAME — Taktiksel Mobil 3D FPS

Godot 4.5.1 (GL Compatibility) ile Android için geliştirilmiş, çevrimdışı çalışan **CS2 / Standoff 2** tarzı taktiksel 3D FPS oyunu.

## Öne Çıkan Özellikler (`v0.8.0`)
- **3 Tam Ölçekli, Çok Katlı Harita & Ufuk Mimarisi:**
  - `Dust 2` (96×92m — Long A, Catwalk/Short, Mid Doors, Upper/Lower Tunnels, A/B siteler, palmiyeler, kum atmosferi ve uzak minare silüetleri)
  - `Inferno` (92×88m — Kavisli açılı Banana, Apartments + Balkon, Çeşmeli B Site, Kamyonlu A Site, selviler ve İtalyan çan kuleleri)
  - `Vertigo` (80×80m — Çift katlı `y=0`/`y=4` gökdelen inşaatı, A Ramp, Scaffold, Mid/Ladder/B Merdiven, kule vinç, trafik konileri ve inşaat panoları)
- **Oyun Modları:** `5v5 Rekabetçi` (MR12 Defuse, ekonomi, C4 düşürme/yerden alma, devre arası taraf değişimi), `2v2 Wingman` ve `Ölüm Maçı (TDM)`.
- **12 Silah + Wallbang + Bombalar + Yerden Silah Alma:** `AK-47`, `M4A1-S`, `M4A4`, `FAMAS`, `AWP`, `SSG 08`, `MP9`, `P90`, `Nova`, `Desert Eagle`, `USP-S`, `Glock-18`, `Bıçak` + **HE**, **Flaş**, **Sis** ve **Molotov** (*sis bombası aktif yangını buharla söndürür!*). İnce ahşap/metal siperlerden mermi geçişi (**wallbang**), düşen ana silahları otomatik veya `AL` butonuyla yerden alma.
- **Taktiksel Görüş, Ses & Geri Bildirim:** Canlı bölge adı (`UZUN A`, `MUZ`, `DAİRELER`, `A RAMP`, `ASANSÖR`), 3D ekran-içi `A`/`B`/`C4` işaretleri, müttefik isim-can çubukları, uçuşan vuruş hasarı yazıları, ölüm anında **Seni Vuran** kartı, **2K / 3K / 4K / ACE** ve **C4 imha** ses efektleri, düşük can kırmızı vignette.
- **Prosedürel Silah Kaplamaları:** Karbon Fiber, Çöl Kum, Kızıl Devre, Siber Buz, Vektör Beyaz, Zümrüt Neon ve Altın Kaplama desenleri (3D Hangar vitrini ve FPS kamerasında).
- **Yüzeye Duyarlı Ses & Efektler:** Kum, beton, ahşap, metal ve seramik zeminlere göre ayak sesleri ve mermi kıvılcım/kıymık/toz efektleri.
- **Özelleştirilebilir Mobil Arayüz & İlerleme:** Ayarlanabilir **buton boyutu / şeffaflığı**, hafif tek-tap frosted-glass tema, 6 kademeli XP rütbe sistemi, 8 ödüllü görev, `KASA AÇ` kaplama kasası, `TELSİZ` takım komutu menüsü, ölü iken izleyici geçiş çubuğu, maç sonu MVP/K-D-HS/CR özeti, `KASK`/`KİT`/`[C4]` rozetleri.

## Proje Yapısı
```text
assets/
  audio/        # Silah, yüzey, bomba, çatışma ve arayüz sesleri (WAV)
  characters/   # Riglenmiş düşük poligon operatör modelleri (GLB)
  icons/        # Mobil HUD, silah ve marka simgeleri (SVG)
  props/        # CC0 Poly Haven + orijinal Blender harita objeleri (GLB)
  shaders/      # Hafif mobil frosted_glass.gdshader
  textures/     # 18 CC0 PBR zemin ve duvar dokusu
  weapons/      # 3D silah, bomba ve C4 modelleri (GLB)
scenes/
  main_menu.tscn
  match.tscn
scripts/
  ai/           # Taktiksel bot yapay zekası (CombatBot)
  autoload/     # WeaponDB, GameSettings, ProfileData, AudioManager
  gameplay/     # MatchManager, FXPool, GrenadeEntity, FireZone, BombEntity
  maps/         # MapBuilder, Dust2Map, InfernoMap, VertigoMap
  player/       # PlayerController, WeaponRig, SkinVisuals
  ui/           # UITheme, MainMenu, HUDController, TouchControls, PauseMenu, SafeArea
tools/
  generate_icons.py
  generate_map_landmarks.py
  generate_sfx.py
  generate_weapons.py
docs/
  ASSET_CREDITS.md
  ASSET_POLICY.md
```

## Derleme & APK
- GitHub Actions workflow: `.github/workflows/android-apk.yml` (her tetiklemede imzalı debug APK üretir).
- Tasarım çözünürlüğü: `1280×720` (`canvas_items`, `expand`), `msaa_3d = 0`, gölge mesafesi `40m`.
