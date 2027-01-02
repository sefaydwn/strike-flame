# Changelog

## 0.33.0

- **Tam Ekran Yuvarlak Keskin Nişancı Dürbünü (`AWP` / `SSG 08`):** Kare kesim köşe boşluklarını tamamen kapatan tam ekran yüksekliğinde (`%99`) siyah dış çerçeve + 4 çeyrek kavis üçgen maskesi eklendi (`16:9` ve ultra geniş `20:9`/`21:9` ekranlarda sızdırmaz). 4 katmanlı yumuşak lens vinyeti, metalik kenar çizgisi, ince Mil-Dot + kalın dış duplex artı, kırmızı merkez noktası, hareket bulanıklığı tepkisi ve `2.2×` / `4.5×` yakınlaştırma göstergesi getirildi.

## 0.32.0

- **Ortak `HandPoseIK` Sistemi (Lobi, FPS & Botlar):** Tüm 4 CS2 PBR karakter iskeletinin (`fps_arms_ct`, `fps_arms_t`, `alpha_swat`, `bravo_soldier`) paylaşılan el/avuç içi eksenleri ve `~8.7cm` bilek-kavrama mesafesi kullanılarak 2 kemikli analitik IK, **%55 ön kol burgu paylaşımı** (`±72°` sınırlı) ve metakarpalları ezmeden parmak boğumlarına göre çalışan parmak pozlama (`trigger_grip`, `cradle_grip`, `vertical_grip`, `knife_grip`, `open_pinch`, `relaxed`) devreye alındı.
- **Lobi & Bot Silah Tutuş Düzeltmesi:** Ana menüdeki operatör (`SAS` / `PHOENIX`) silahları göğsün önüne alınarak (`z >= 0.32m`) gövde/kol içinden geçme sorunu giderildi; nefes/salınım sırasında eller her karede tam `RightGripPoint`/`LeftGripPoint` noktalarına kilitlendi ve tabanca/bıçakta sol kol doğal olarak indirildi. Maç içi botlarda silahlar öne taşındı ve aynı `HandPoseIK` tutuşuna bağlandı.
- **13 Silahlık Şarjör Değiştirme & Pompalı Fişek Koreografisi:** `ak47`, `m4a4` ve `m4a1_s` modellerindeki `(0,0,0)` kökenli şarjör yakalama hatası mesh AABB merkeziyle düzeltildi. 5 ayrı şarjör koreografisi (`ak_rock`, `rifle`/`smg_grip`, `pistol`, `p90_top`, `shell`) eklendi: boş şarjör fırlatılırken gizlenip yeni şarjör kemerden geliyor, sağdan kurmalı silahlarda (`ak47`, `awp`, `ssg08`, `mp9`, `p90`) sağ el sürgüyü/kurma kolunu çekiyor, soldan/üstten kurmalı silahlarda sol el çekiyor ve `nova` pompalısında görünür kırmızı-pirinç 12 kalibre fişek yuvaya sürülüyor.

## 0.31.0

- **Ses ve Müzik Altyapısı Yenilendi:** Tüm 12 silah ateş sesi (`ak47`, `m4a4`, `famas`, `awp`, `ssg08`, `nova`, `desert_eagle`, `glock_18`, `mp9`, `p90`, `m4a1_s`, `usp_s`) kullanıcı tarafından sağlanan CC0 kayıtlardan `<1ms` başlangıçla yeniden üretildi. Çizgi film tonlu UI sesleri `24–185ms` CS2/SO2 cam/karbon tıklamalarıyla (`play_ui_hover()` dahil) değiştirildi; çatışma uyarıları yeniden tasarlandı; `lobby_theme.wav` (20 sn) ve `round_start.wav` stereo olarak yenilendi. `default_bus_layout.tres` içinde `SFX` otobüsüne Compressor + EQ6 eklendi.
- **Canlı CS2 Panorama × Standoff 2 Lobi Sahnesi:** Neon halka kaldırılarak fırçalanmış koyu metal taktik podyum + yumuşak radyal zemin ışıması getirildi. Operatöre nefes/baş hareketi, 3mm silah salınımı, yumuşak kamera salınımı/FOV geçişi ve sayfalara `160ms` fade+slide animasyonu eklendi. `54px` birleşik buzlu cam üst başlık (kimlik + klan etiketi + 5 yuvalı parti şeridi + Arkadaşlar/Görevler/Ayarlar) ve yenilenmiş `MAÇ BAŞLAT` konsolu eklendi.
- **Arkadaşlar, Parti, Profil, Klan & Sohbet Temeli (Çevrimiçine Hazır):** `ProfileData` kalıcı sosyal/klan şeması, sağdan açılan `ARKADAŞLAR & PARTİ` cam çekmecesi (ID kopyalama, durum, istekler, parti), `PROFİL & KARİYER` modalı, 4 sekmeli Klan Merkezi (`KLANIM`, canlı önizlemeli `KLAN OLUŞTUR`, canlı aramalı `KLAN BUL`, `İSTEKLER`) ve 3 sekmeli Sohbet (`ARKADAŞLAR`, `KLAN`, `SİSTEM`) eklendi.
- **Detaylı 5 Sekmeli Ayarlar Stüdyosu & Cilalar:** 11 yeni oynanışa bağlı ayar (`crosshair_outline`, `crosshair_alpha`, `ui_volume`, `ambience_volume`, `audio_profile`, `viewmodel_preset`, `blur_quality`, `radar_zoom`, `show_damage_numbers`, `auto_equip_pickup`, `gyro_mode`), düzenlenebilir oyuncu adı ve 5 butonlu canlı ses test paneli eklendi. Ekipman Marketi `İmha Kiti` tekrarlı alt yazısı giderildi ve Skor Tablosu 10 satır kaydırmasız sığacak şekilde sıkılaştırıldı.

## 0.30.0

- **5-Tap Buzlu Cam (Frosted Glass) Shader & Ortak `UITheme` Dili:** `frosted_glass.gdshader` tek dokunuşlu mipmap yerine hafif 5 dokunuşlu çapraz bulanıklık ve üstten alta derinlik geçişine yükseltildi; `UITheme` içine `SO2_HUD_BG`, `SO2_GLASS_BORDER`, `apply_frosted_card()` ve `style_rail_btn()` eklendi. Aktif savaş HUD panelleri parlak haritalarda yüksek okunabilirlik için shader'sız `SO2_HUD_BG` ile güncellendi.
- **3 Bölgeli Yeni Ekipman Marketi (Buy Menu):** Tam ekran bulanık sahne üzerinde sol kategori rayı (6 silah/ekipman sekmesi), 2 sütunlu ferah 3D kart ızgarası (rol rozeti + `HSR`/`ZIRH`/`ŞARJÖR` mikro çipleri), sağda canlı **`MEVCUT EKİPMAN`** özeti + tek dokunuşlu **`HIZLI EKİPMAN`** satın alma (yelek+kask, kit, 2×2 bombalar), canlı satın alma geri sayımı ve altta takım ekonomisi şeridi eklendi.
- **Skor Tablosu, Takım Seçimi, Duraklat, Ayarlar & Envanter Cilası:** Tüm maç içi ve lobi modalları ortak buzlu cam + üst vurgu çizgisiyle birleştirildi; Skor Tablosu başlığındaki eski `ALPHA : BRAVO` metni `CT • SAS : T • PHOENIX` yapıldı, Duraklat menüsüne sağ üst `✕` kapatma tuşu eklendi, Ayarlar `GENEL` sekmesindeki çift FPS göstergesi temizlendi ve Envanter kartları (`126px`) 1280×720'de 3 satırın tamamı kırpılmadan sığacak şekilde ayarlandı.

## 0.29.0

- **Hacimli Sis Bombası Baştan Yapıldı:** Godot 4'te `BILLBOARD_PARTICLES` ile `billboard_keep_scale = false` kullanıldığı için tüm duman parçaları `1m` boyutuna küçülüp şeffaf kalıyordu; sorun kökten düzeltildi (`FXPool` patlama dumanları dahil).
- **3 Katmanlı Gerçek Sis Duvarı (`4.6m` yarıçap, `17.5 sn`):** Yeni yüksek yoğunluklu `128×128` bulut dokusu, zemin altına boşluk bırakmayan raycast sabitlemesi, yuvarlanıp durduğunda açılma, **4 opak hacimli çekirdek küre** + **3 kademeli (`14/18/24`) dev billboard katmanı** eklendi; sis içine girildiğinde ekranı kaplayan yoğun gri sis geçişi ve radar/bot/oyuncu opaklık senkronizasyonu devreye alındı.
- **Ergonomi Rötuşu:** Sağ üstteki `YÜRÜ` dokunmatik tuşunun varsayılan konumu killfeed satırlarıyla çakışmaması için hafifçe aşağı (`y = 0.26`) taşındı.

## 0.28.0

- **Akıllı Satın Alma & Takım Ekonomisi Barı:** Satın alma paneline **`TEKRAR AL`** (önceki raunttan alınan silah/zırh/kit/bomba setini bütçe yettiğince geri al), bütçe duyarlı **`HIZLI SET`** (eko/tabanca raundunda çelik yelek + kit + sis/flaş; yüksek bütçede M4A1-S/AK-47/FAMAS/MP9 + zırh + bombalar) ve panel altında canlı takım ekonomisi/silah/C4 şeridi eklendi.
- **Taktik Killfeed Rozetleri (`DUVAR`, `SİS`, `DÜRBÜNSÜZ`, `KÖR`):** Duvar arkası (`wallbang`), sis içinden (`smoke`), dürbünsüz nişancı (`noscope`) ve flaş körlüğünde (`blind`) alınan skorlar artık killfeed satırında renkli mikro rozetlerle gösteriliyor.
- **Cephanelik (Envanter) Stüdyosu Yenilendi:** Eski `OPERATÖR DİZİLİMİ` düğmesi (`ALPHA (SWAT)`) kaldırılıp `CT • SAS` / `T • PHOENIX` geçişi eklendi; alt detay çubuğuna 4 sayısal istatistik (`HASAR`, `ATIŞ HIZI`, `ZIRH DELME`, `ŞARJÖR`), taktik silah etiketi (`SUSTURUCULU`, `3'LÜ SERİ`, `2× DÜRBÜN`, `SAÇMA`) ve `VİTRİNDE ✓` durumu getirildi.

## 0.27.0

- **Taktiksel Radar Baştan Kuruldu:** Eski `_draw()` katman sırası nedeniyle siyah panel arkasında kalan radar özel `RadarCanvas` alt düğümüne taşındı; `256×256` keskin konturlu duvar dokusu, yürünebilir zemin tonu, `146×146` çerçeve, `DÖNEN` / `SABİT` mod ayarı ve dokunarak tam harita görünümü (`TÜM`) eklendi.
- **Canlı Radar İşaretleme & Taktik Katmanlar:** Oyuncu görüş hattı (`smoke_clouds` sis kontrolüyle), takım arkadaşı işaretlemesi, susturucusuz ateş eden düşmanlarda genişleyen kırmızı ping halkası (`suppressed` anahtar hatası düzeltildi), son görülen konum izi (`?`), sis/Molotov bölgeleri, `A`/`B` alan rozetleri, `C4` vurgusu ve `N` kuzey işareti eklendi.
- **PR #18–#20 İyileştirmeleri Entegre Edildi:** Aynı karede C4 süresi biterse patlamanın imhaya öncelik kazanması (PR #19), botların kalan süre yetmiyorsa imkansız imhaya girmemesi (`has_enough_defuse_time`, PR #18) ve çoklu dokunmada son parmak kalkana kadar `use` kanalının korunması (PR #20) eklendi; eski çakışan PR'lar temizlendi.
- **Çoklu Öldürme, ACE & Clutch (`1vN`) Şeridi:** Üst-ortada elmas rozetli bildirim şeridi, `SON OYUNCU • 1vN` uyarısı, kazanılan clutch rauntlarına `+$300` bonus (+40 XP) ve killfeed satırlarına `SEN` için sol vurgu çizgisi eklendi.

## 0.26.0

- **Ana Lobi Baştan Tasarlandı:** Morumsu kutulu düzen kaldırılarak CS2 Panorama / modern Standoff 2 çizgisinde karanlık **Obsidian-Graphite** taktik palete ve yeni 3D hangar sahnesine (`assets/ui/lobby_bg.jpg`, beton zemin, takım renkli ışıklı dairesel platform ve temas gölgesi) geçildi; yan menü `74px` inceliğine indirildi.
- Gereksiz boş kutular (`Arkadaşlar`, `Strike Pass`, `Etkinlikler Yakında`) temizlendi; üstte kompakt profil + yardımcı ikon barı, sol altta `CT/T` geçişi + donanımlı silah kartı + aktif görev çubuğu, sağ altta canlı harita kartı + 5 modlu tek dokunuş şeridi ve keskin `OYNA` butonu konumlandırıldı.
- **Ayarlar Stüdyosu Yenilendi:** 5 ana sekme (`GENEL / GÖRÜNTÜ / KONTROLLER / NİŞANGAH / SES`) altında 2 sütunlu düzenli kart yapısı, özel yuvarlak sürgü başlıkları, `FPS Hedefi` çipleri, **Sandstone/Sakura/Karanlık** arka planlı canlı nişangah önizlemesi, 4 hazır nişangah profili ve canlı ses testi eklendi; Duraklat menüsü ve Yükleme ekranı aynı tasarım diliyle güncellendi.
- **Maç İçi HUD Pratikleştirildi:** `SATIN AL` ve `HIZLI SET` tuşları üst köşeden alınıp alt merkeze, başparmakların kolayca ulaştığı alana taşındı; nakit göstergesi radar altına, `TELSİZ` ikonu sağ üst mikro araç çubuğuna, `FPS/ms` sayacı radar yanına alındı ve ince alt panellerle ekran açıldı (`İNCELE` tuşu çakışmayı önlemek için sola kaydırıldı).

## 0.25.0

- Bomba seçme akışı düzeltildi ve CS2/Standoff 2 standardına taşındı: bomba seçildiğinde (çarktan veya alt bardaki bomba simgesinden) silah gizlenir ve seçili bomba (`HE`, `Flaş`, `Sis`, alevli `Molotov`) doğrudan ele gelir.
- Çift fırlatma mekaniği ve yörünge önizlemesi eklendi: **ATEŞ** tuşuna basılı tutup bırakınca güçlü/uzun overhand fırlatma (yeşil yay, `21.8 m/s`), **NİŞAN** tuşuna basılı tutup bırakınca kısa underhand bırakma (sarı yay, `11.2 m/s`); hava sürtünmesi (`linear_damp = 0`) kaldırıldı, pim çekme ve savurma animasyonları eklendi.
- `M4A1-S` ve `USP-S` için animasyonlu **sökülebilir susturucu** eklendi (`SUSTURUCULU` ↔ `SUSTURUCUSUZ`); namlu ucu parçası gizlenip açılır, ses ve yayılım dinamik değişir.

## 0.24.0

- Ayrı `Music` ve `Ambience` ses veriyolları (`default_bus_layout.tres`) ve `Müzik Seviyesi` ayar sürgüsü (Ana Menü & Duraklat) eklendi.
- Özgün 7 yeni WAV ses dosyası (`tools/generate_music_ambience.py`, toplam `1.28 MB`) üretilip entegre edildi: `lobby_theme`, `c4_tension` (son 10 sn), `round_start`, harita bazlı `amb_outdoor`/`amb_indoor` ve VHF telsiz uyarıları (`radio_roger`, `radio_alert`).
- **Molotov** için 1. şahıs amber cam şişe, bez fitil ve titreşen alev görünümü (`WeaponRig`) eklendi.
- `Glock-18` ve `FAMAS` için **3'lü seri (`3'LÜ SERİ`)** atış modu eklendi; ikincil/dürbün tuşuyla değiştirilir ve HUD silah etiketinde altın rozetle gösterilir.

## 0.23.0

- Düşük kaliteli `Nuke` ve `CS Office` haritaları tamamen kaldırıldı (varlıklar, radar verileri, önizleme görselleri ve aktarım ayarları dahil); APK varlık boyutu ~50 MB seviyesine indi.
- Kayıtlı profilde veya ısıtma listesinde `nuke`/`office` seçili kalırsa otomatik olarak `sandstone` haritasına güvenli geri dönüş sağlanıyor.
- 1. şahıs el bombası (`HE`, `Flaş`, `Sis`, `Molotov`) ve `C4` kurma/imha görünüm modelleri (`WeaponRig`) eklendi; bomba tutma/pim çekme ve C4 tuşlama IK el hareketleri aktif.
- Çoklu ve dünya-takipli yönlü hasar göstergeleri eklendi; aynı anda en fazla 4 saldırgan yönü kamera döndükçe gerçek zamanlı takip ediliyor ve ok uçlarıyla vurgulanıyor.
- Mobil dokunsal titreşim (haptic) sistemi eklendi (atış, isabet, kafadan vuruş, öldürme, hasar alma ve C4 kurma/imha) ve Ana Menü / Duraklat ayarlarına `Dokunsal Titreşim` anahtarı konuldu.

## 0.21.0

- Profil rütbe sistemi, CS2'nin 18 rekabetçi rütbesine geçirildi: Silver I'den Global Elite'e.
- Rütbe eşikleri yükseltildi; üst kademeler uzun süreli çevrimdışı ilerleme gerektirir.
- Rütbe kimlikleri sabit ve İngilizce tutuldu; ileride dil desteği eklendiğinde kayıtlı ilerleme değişmeden kalabilir.
- Android test APK iş akışı artık her derlemede yeni imza üretmek yerine kalıcı Actions secrets kullanır.
- Android APK sürüm kodu her manuel derlemede otomatik artırılır; uygulama kimliği sabit tutulur.
- İlk kez kalıcı imzaya geçerken daha önceki geçici imzalı APK bir kez kaldırılmalıdır.

