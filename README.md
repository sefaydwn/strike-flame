# STRIKE FLAME — Taktiksel Mobil 3D FPS

Godot 4.5.1 (GL Compatibility) ile Android için geliştirilmiş, çevrimdışı çalışan **CS2 / Standoff 2** tarzı taktiksel 3D FPS oyunu.

## Öne Çıkan Özellikler (`v0.33.0`)
- **Tam Ekran Yuvarlak Keskin Nişancı Dürbünü (`AWP` / `SSG 08`):** Kare köşe açıklıklarını tamamen kapatan tam yükseklikli (`%99`) dairesel siyah dürbün maskesi (`16:9` ve ultra geniş `20:9`/`21:9` uyumlu), 4 katmanlı yumuşak lens vinyeti, Mil-Dot + kalın dış duplex artı, kırmızı merkez nokta, hareket çizgi bulanıklığı ve `2.2×` / `4.5×` yakınlaştırma göstergesi eklendi.
- **Gerçekçi Silah Tutuşu (`HandPoseIK`) & Yenilenmiş Şarjör Değiştirme:** Lobi operatörü, birinci şahıs kolları (`WeaponRig`) ve maç içi botlar (`CombatBot`) ortak 2 kemikli IK, avuç içi hizalama, **%55 ön kol burgu paylaşımı** ve metakarpal koruyan parmak pozlama sistemine geçirildi. Tüm 13 silahın şarjör değişimi 5 özel koreografiye (`ak_rock`, `rifle`/`smg_grip`, `pistol`, `p90_top`, görünür 12G fişekli `nova` pompalı) yükseltildi; `ak47`/`m4a4`/`m4a1_s` şarjör merkezi ve sağ/sol sürgü çekme elleri düzeltildi.
- **Stüdyo Kalitesinde Ses Yenilemesi, Canlı CS2 × SO2 Lobisi, Sosyal/Klan Temeli & Pro Ayarlar:** Tüm 12 silah ateş sesi gerçek CC0 kayıtlardan `<1ms` başlangıçla yeniden üretildi; UI sesleri `24–185ms` dokunsal cam/karbon tıklamalarına, lobi müziği 20 sn stereo dark-ambient parçaya geçirildi ve `SFX` otobüsüne Compressor + EQ6 ses profilleri (`STANDART / AYAK SESİ / GECE`) eklendi. Canlı 3D lobi sahnesinde nefes alan operatör, metal podyum, yumuşak zemin ışıması, birleşik `54px` üst bar, `ARKADAŞLAR & PARTİ` çekmecesi, `PROFİL & KARİYER` modalı, 4 sekmeli Klan Merkezi (`KLANIM / KLAN OLUŞTUR / KLAN BUL / İSTEKLER`), 3 sekmeli Sohbet ve 11 yeni oynanış/ses/bulanıklık/görünüm ayarlı Pro Ayarlar stüdyosu yer alıyor.
- **CS2 Mobil / Standoff 2 Frosted-Glass Arayüz Yenilemesi:** `frosted_glass.gdshader` 5 dokunuşlu (5-tap) ipeksi bulanıklık + dikey derinlik geçişiyle güncellendi. **Ekipman Marketi** tam ekran cam arka plan, sol kategori rayı (`TABANCA`–`EKİPMAN`), 2 sütunlu geniş 3D kart ızgarası, canlı **`MEVCUT EKİPMAN`** özeti, tek dokunuşlu **`HIZLI EKİPMAN`** (yelek+kask, kit, bombalar), geri sayım sayacı ve takım ekonomisi şeridiyle 3 bölgeli baştan tasarlandı. Skor tablosu, Takım Seçimi, Duraklat menüsü, Ayarlar ve lobi modalları aynı cam dilinde birleştirildi; Envanter 3. satır taşması giderildi.
- **CS2 Kalitesinde Hacimli Sis Bombası & Tam Ekran Sis İçi Efekti:** `billboard_keep_scale` hatası giderilerek sisin minik kalması düzeltildi; yere sabitlenen 3 katmanlı (`4` opak çekirdek küre + `14–24` yoğun `128×128` duman katmanı) **`4.6m` yarıçaplı** gerçek sis duvarı, yuvarlanıp durunca erken açılma, `17.5 sn` ömür, bot/oyuncu/radar görüş senkronu ve sisin içine girildiğinde ekran içi yoğun sis sisi eklendi.
- **Akıllı Satın Alma (`TEKRAR AL` & Takım Ekonomisi), Killfeed Etiketleri & Cephanelik:** Satın alma paneline tek dokunuşlu **`TEKRAR AL`**, ekonomiye duyarlı **`HIZLI SET`** (tabanca/eko ↔ tam set) ve canlı takım ekonomisi/teçhizat şeridi eklendi. Killfeed satırları artık **`DUVAR`**, **`SİS`**, **`DÜRBÜNSÜZ`** ve **`KÖR`** rozetlerini gösteriyor; Envanter (Cephanelik) ekranına `CT • SAS / T • PHOENIX` geçişi ve 4 sayısal silah istatistiği (`HASAR`, `ATIŞ HIZI`, `ZIRH DELME`, `ŞARJÖR`) getirildi.
- **CS2 / SO2 Taktiksel Radar & Çoklu Öldürme / Clutch Bildirimleri:** Siyah kutu hatası giderildi; özel `RadarCanvas` katmanı, `256×256` yüksek kontrastlı duvar hatları, **Dönen / Sabit** mod ayarı, dokunarak tam harita geçişi (`TÜM`), görüş hattı / takım arkadaşı işaretlemesi, susturucusuz ateş halkası, sis ve son görülen konum (`?`) izleri eklendi. `İKİLİ/ÜÇLÜ/DÖRTLÜ/ACE`, `1vN` Clutch şeridi (`+$300` bonus), killfeed sol vurgu çizgisi ve PR #18–#20 C4/dokunma düzeltmeleri entegre edildi.
- **Yeni Taktik Hangar Lobisi, Ayarlar Stüdyosu & Merkezî Satın Alma:** Karanlık beton/çelik hangar sahnesi, takım renkli ışıklı platformda 3D operatör, 5 modlu hızlı geçiş şeridi, 5 sekmeli / 2 sütunlu ayar stüdyosu (canlı harita arka planlı nişangah önizlemesi ve hazır profiller) ve alt merkeze alınan pratik `SATIN AL` / `HIZLI SET` tuşları.
- **5 Kullanıcı Sağlanan 3D Harita (Mod Kategorili):**
  - **5v5 Rekabetçi:** `Sandstone` *(varsayılan — düzeltilmiş CT/T doğuşları)*, `Sakura`.
  - **2v2 Yoldaş (Tek Bölge):** `Dust II Short`, `Stornig`.
  - **Antrenman Poligonu:** `Poligon` *(sınırsız cephane, kilitli \$16000 bütçe, otomatik yenilenen 5 hedef)*.
  - Düşük kaliteli `CS Office` ve `Nuke` haritaları `v0.23.0`'da kaldırıldı; eski prosedürel haritalar (`dust2`, `inferno`, `vertigo`) `v0.11.0`'da kaldırılmıştı.
- **Gerçekçi El Bombası Kuşanma & Çift Fırlatma (`AT` / `KISA`):** Bomba seçildiğinde silah kılıfa alınır ve seçili bomba (`HE`, `Flaş`, `Sis`, **alevli Molotov**) elde görünür; **ATEŞ** tuşuyla uzun/yüksek overhand fırlatma (yeşil yörünge), **NİŞAN** tuşuyla kısa underhand bırakma (sarı yörünge) ve pim çekme/savurma animasyonları aktif.
- **Sökülebilir Susturucu (`M4A1-S` & `USP-S`):** İkincil/nişan tuşuyla susturucuyu animasyonlu söküp takma (`SUSTURUCULU` ↔ `SUSTURUCUSUZ`), dinamik ses/yayılım ve namlu görünümü değişimi.
- **Taktiksel Ses Atmosferi & Telsiz Sesleri:** Ayrı `Music` ve `Ambience` ses veriyolları, lobi döngü müziği, raunt başlangıcı ve 10 saniyelik C4 gerilim müziği, haritaya göre dış/iç mekan ortam sesi, VHF telsiz uyarı sesleri (`radio_roger` / `radio_alert`) ve Ayarlar'da `Müzik Seviyesi` sürgüsü.
- **3'lü Seri Atış Modu (`Glock-18` & `FAMAS`):** Nişan / ikincil ateş tuşuyla `TEK/OTO` ↔ `3'LÜ SERİ` geçişi ve HUD silah etiketinde altın renkli mod rozeti.
- **Çoklu Dünya-Takipli Hasar Göstergesi & Dokunsal Titreşim:** Aynı anda 4 farklı saldırgan yönünü oyuncu döndükçe gerçek zamanlı takip eden yay + ok göstergeleri ve mobil titreşim desteği (*Ayarlar → Kontroller → Dokunsal Titreşim*).
- **Takım Seçimi & Eşit Dağıtım (`CT • SAS` / `T • PHOENIX` / Otomatik):** Maç başında ve Duraklat menüsünde CS2/Standoff 2 kurallarına uygun eşit takım dengesi (`5v5` / `2v2`, maks. fark `1`).
- **Otomatik Merdiven Çıkma & Akıcı Bot AI:** Hem oyuncu hem botlar zıplamadan merdiven çıkabilir (`_move_and_step 0.48m`). Botlar `NavMesh` + 3 yönlü engel algılama + takılma kurtarma kullanır; yaralı botlar harita bağımsız siper noktaları bulur, kısa açı değiştirip tekrar sipere döner. Bomba taşıyan T botu bölgeye ulaşınca `C4`'ü otomatik kurar ve düşen `C4` geri alınır.
- **Mobil Çatışma Performansı:** Mermi izleri sabit 32 elemanlı havuzdan üretilir; her atışta yeni mesh ve tween oluşturulmaz.
- **Yenilenmiş Detaylı C4 Modeli:** Çift M112 blok, naylon kayışlar, PCB, 3×4 tuş takımı, **`7355608`** LCD ekran ve küçük kırmızı LED (`LEDPoint`). Zemin raycast'iyle havada kalmadan kurulur.
- **Kullanıcı Sağlanan CS2 `SAS` & `PHOENIX` Operatörleri:** `CTM_SAS` (`alpha_swat.glb`, 82 kemik) ve `PHOENIX` (`bravo_soldier.glb`, 72 kemik) PBR dokularıyla korunur; prosedürel yürüyüş, diz çökme ve yönlü ölüm düşüşü aktif.
- **Standoff 2 Tarzı Maç-İçi Arayüz & Lobi:** Koyu arduvaz cam paleti (`SO2_*`), 3D Cycles kartlı silah marketi, sıralı skor tablosu (`CT • SAS` / `T • PHOENIX`), 7 ekranlı lobi (ekonomi/fiyat alanları `—`).
- **12 Silah + Ekipman:** `AK-47`, `M4A1-S`, `M4A4`, `FAMAS`, `AWP`, `SSG 08`, `MP9`, `P90`, `Nova`, `Desert Eagle`, `USP-S`, `Glock-18`, `Bıçak` + **HE**, **Flaş**, **Sis**, **Molotov**, **wallbang** ve yerden silah alma.

## Proje Yapısı
```text
assets/
  audio/        # Silah, yüzey, bomba, çatışma ve arayüz sesleri (WAV)
  characters/   # CS2 SAS (Alpha) & Phoenix (Bravo) PBR modelleri (GLB)
  fonts/        # DejaVu Sans Condensed Türkçe fontlar (TTF)
  icons/        # Mobil HUD, navigasyon, silah ve marka simgeleri (SVG)
  maps/         # 5 kullanıcı 3D haritası (GLB), dokular ve radar JSON verileri
  props/        # 16 paylaşılan CC0/Blender harita objesi (GLB)
  shaders/      # Hafif mobil frosted_glass.gdshader
  textures/     # 18 CC0 PBR zemin ve duvar dokusu
  ui/           # Lobi arka planı, panel dokusu, harita önizlemeleri ve 3D kartlar
  weapons/      # 3D silah, bomba ve detaylı C4 modelleri (GLB)
scenes/
  main_menu.tscn
  match.tscn
scripts/
  ai/           # Taktiksel bot yapay zekası (CombatBot)
  autoload/     # WeaponDB, GameSettings, ProfileData, AudioManager
  gameplay/     # MatchManager, FXPool, GrenadeEntity, FireZone, BombEntity
  maps/         # MapBuilder, SandstoneMap, ImportedMap
  player/       # PlayerController, WeaponRig, SkinVisuals
  ui/           # UITheme, MainMenu, HUDController, TouchControls, PauseMenu, SafeArea
tools/
  generate_icons.py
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
