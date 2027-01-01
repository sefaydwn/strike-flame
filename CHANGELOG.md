# Changelog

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

