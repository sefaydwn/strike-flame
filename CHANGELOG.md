# Changelog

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

