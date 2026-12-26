# STRIKE FLAME — Taktiksel Mobil 3D FPS

Godot 4.5.1 (GL Compatibility) ile Android için geliştirilmiş, çevrimdışı çalışan **CS2 / Standoff 2** tarzı taktiksel 3D FPS oyunu.

## Öne Çıkan Özellikler (`v0.10.0`)
- **Yeni 3D `Sandstone` Haritası + 3 Tam Ölçekli Harita:**
  - `Sandstone` *(varsayılan)*: Kullanıcı tarafından sağlanan tam 3D `sandstone.glb` (65,389 üçgen, `trimesh` çarpışma, alfa kesimli palmiye/dekal katmanları, 233 birleşik radar duvarı ve otomatik `NavigationMesh`).
  - `Dust 2` (96×92m — B Pencere pervazları, CT üst geçit kemeri, Short A pergola kirişleri, ayrıntılı bölge adları: `ÇUKUR`, `UZUN KAPILAR`, `ALT TÜNEL`, `XBOX / ORTA`).
  - `Inferno` (92×88m — Muz pergola kirişleri, Mezarlık taş sütunları/korkuluğu, Kilise kemeri, `ÇEŞME (B)`, `BALKON`, `KÜTÜPHANE / KEMER`).
  - `Vertigo` (80×80m — Çift katlı `y=0`/`y=4` gökdelen inşaatı, dokulu branda/boya/çelik yüzeyler, Asansör çatı HVAC kanalları, `İSKELE`, `MERDİVEN ODASI`, `JENERATÖR (B)`).
- **Kullanıcı Sağlanan CS2 `SAS` & `PHOENIX` Operatörleri:** `CTM_SAS` (`alpha_swat.glb`, 82 kemik, 18,451 tris) ve `PHOENIX` (`bravo_soldier.glb`, 72 kemik, 17,715 tris) PBR dokularıyla (`1024px` BaseColor, `512px` Normal + ORM) Blender/OpenUSD boru hattından (`tools/import_usdz_assets.py`) dönüştürüldü. Prosedürel yürüme adımları, çatışmada/C4 imhada diz çökme ve yönlü ölüm pozu desteklenir.
- **Standoff 2 Tarzı Maç-İçi Arayüz & Kontroller:** Koyu arduvaz cam paleti (`SO2_*`), 3D Cycles silah kartlı **Silah & Ekipman Marketi** (`HIZLI SET` + `HSR/ZIRH`), 3D kartlı silah slot şeridi (minimum boyut şişmesi olmadan), iki takımlı sıralı **Skor Tablosu** (`CANLI`/`ELENDİ`, `K/D/HS/PUAN`), yeni **Maç Sonu** ve **Seni Vuran** kartı, yoğun Türkçe fontlu radar/işaretler ve bomba sayaçlı dokunmatik kontroller.
- **%100 Dokulu Yüzeyler & Canlı Ayar Boru Hattı:** `fabric` ve `painted_metal` prosedürel mikro dokuları, dokulu tente/kepenk/kasa çemberleri; `graphics_quality`, `texture_detail`, `effect_detail` (parçacık/sis/kovan) ve `aim_smoothing` (sıfır kayıplı kaydırma yumuşatma) ayarları doğrudan 3D oynanışa bağlandı.
- **7 Ekranlı Modern Koyu Arduvaz Cam Lobi:** `Ana Sayfa`, `Envanter`, `Mağaza`, `Market`, `Klan`, `Ayarlar` ve `Sohbet` ekranları; ekonomi/fiyat alanları (`C`/`G`) sonraki sürümler için boş (`—`) bırakıldı.
- **Oyun Modları & 12 Silah:** `5v5 Rekabetçi`, `2v2 Wingman` ve `Ölüm Maçı (TDM)`; `AK-47`, `M4A1-S`, `M4A4`, `FAMAS`, `AWP`, `SSG 08`, `MP9`, `P90`, `Nova`, `Desert Eagle`, `USP-S`, `Glock-18`, `Bıçak` + **HE**, **Flaş**, **Sis**, **Molotov**, **wallbang** ve yerden silah alma.

## Proje Yapısı
```text
assets/
  audio/        # Silah, yüzey, bomba, çatışma ve arayüz sesleri (WAV)
  characters/   # CS2 SAS (Alpha) & Phoenix (Bravo) PBR modelleri (GLB)
  fonts/        # DejaVu Sans Condensed Türkçe fontlar (TTF)
  icons/        # Mobil HUD, navigasyon, silah ve marka simgeleri (SVG)
  maps/         # Sandstone 3D harita (GLB) ve birleşik radar verisi (JSON)
  props/        # CC0 Poly Haven + orijinal Blender harita objeleri (GLB)
  shaders/      # Hafif mobil frosted_glass.gdshader
  textures/     # 18 CC0 PBR zemin ve duvar dokusu
  ui/           # Lobi arka planı, panel dokusu, afişler, harita kartları ve 3D Cycles kartlar
  weapons/      # 3D silah, bomba ve C4 modelleri (GLB)
scenes/
  main_menu.tscn
  match.tscn
scripts/
  ai/           # Taktiksel bot yapay zekası (CombatBot)
  autoload/     # WeaponDB, GameSettings, ProfileData, AudioManager
  gameplay/     # MatchManager, FXPool, GrenadeEntity, FireZone, BombEntity
  maps/         # MapBuilder, SandstoneMap, Dust2Map, InfernoMap, VertigoMap
  player/       # PlayerController, WeaponRig, SkinVisuals
  ui/           # UITheme, MainMenu, HUDController, TouchControls, PauseMenu, SafeArea
tools/
  generate_icons.py
  generate_map_landmarks.py
  generate_sfx.py
  generate_ui_textures.py
  generate_weapons.py
  import_usdz_assets.py
  optimize_characters.py
  render_ui_cards.py
docs/
  ASSET_CREDITS.md
.agents/
  skills/       # Modüler ajan becerileri (godot-fps-gameplay, so2-mobile-ui, usdz-blender-pipeline)
AGENTS.md       # Mimari harita, büyük dosya satır indeksi ve kurallar
GEMINI.md       # Token tasarrufu protokolü ve skill yönlendiricisi
SKILL.md        # 3 katmanlı Progressive Disclosure beceri kataloğu
```

## Derleme & APK
- GitHub Actions workflow: `.github/workflows/android-apk.yml` (her tetiklemede imzalı debug APK üretir).
- Tasarım çözünürlüğü: `1280×720` (`canvas_items`, `expand`), `msaa_3d = 0`, gölge mesafesi `32m / 50m` (`graphics_quality`).
