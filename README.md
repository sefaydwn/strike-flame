# STRIKE FLAME — Taktiksel Mobil 3D FPS

Godot 4.5.1 (GL Compatibility) ile Android için geliştirilmiş, çevrimdışı çalışan **CS2 / Standoff 2** tarzı taktiksel 3D FPS oyunu.

## Öne Çıkan Özellikler
- **3 İkonik Harita + Eğitim Poligonu:** `Dust 2`, `Inferno`, `Vertigo` ve `Poligon` (CC0 PBR dokular, dengeli mobil ışıklandırma).
- **Oyun Modları:** `5v5 Rekabetçi` (bomba imha & ekonomi), `2v2 Wingman`, `Ölüm Maçı (TDM)` ve `Poligon`.
- **Mobil Öncelikli Arayüz (1280×720):** Hafif tek-tap frosted-glass shader, sıfır shader maliyetli *lite-glass* oyun içi HUD, büyütülmüş dokunmatik kontroller (dinamik joystick, çift ateş butonu, eğilme, zıplama, şarjör, bomba, inceleme).
- **Silahlar & Efektler:** 16 katmanlı billboard sis bombası, şok dalgalı HE patlamaları, flashbang, parlak mermi izleri (tracers), toz/kıvılcım vuruş efektleri, geri tepme ve animasyonlu şarjör değiştirme.
- **Canlı 3D Hangar Ana Menü:** Kuşanılan silah ve kaplamayla döndürülebilir operatör vitrini, hızlı mod/harita seçimi ve envanter.

## Proje Yapısı
```text
assets/
  audio/        # Silah, çatışma ve arayüz ses efektleri (WAV)
  characters/   # Riglenmiş düşük poligon operatör modelleri (GLB)
  icons/        # Mobil HUD, silah ve marka simgeleri (SVG)
  props/        # Kullanılan harita objeleri (barrel_03, concrete_road_barrier)
  shaders/      # Hafif mobil frosted_glass.gdshader
  textures/     # CC0 PBR zemin ve duvar dokuları
  weapons/      # 3D silah, bomba ve C4 modelleri (GLB)
scenes/
  main_menu.tscn
  match.tscn
scripts/
  ai/           # Taktiksel bot yapay zekası (CombatBot)
  autoload/     # WeaponDB, GameSettings, ProfileData, AudioManager
  gameplay/     # MatchManager, FXPool, GrenadeEntity, BombEntity
  maps/         # MapBuilder, Dust2Map, InfernoMap, VertigoMap, RangeMap
  player/       # PlayerController, WeaponRig
  ui/           # UITheme, MainMenu, HUDController, TouchControls, PauseMenu, SafeArea
tests/
  smoke_test.gd
tools/
  generate_icons.py
  generate_sfx.py
  generate_weapons.py
docs/
  ASSET_CREDITS.md
  ASSET_POLICY.md
```

## Derleme & APK
- GitHub Actions workflow: `.github/workflows/android-apk.yml` (her tetiklemede imzalı debug APK üretir).
- Tasarım çözünürlüğü: `1280×720` (`canvas_items`, `expand`), `msaa_3d = 0`, gölge haritası `1024`, gölge mesafesi `38m`.
