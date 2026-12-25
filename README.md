# STRIKE FLAME

Android için Godot 4.5.1 ile sıfırdan geliştirilmiş, **CS2 / Standoff 2** tarzında 3D taktiksel birinci şahıs nişancı (FPS) oyunu.

## Özellikler
- **Gerçekçi silah modelleri ve birinci şahıs animasyonları:** Blender 4.0 ile modellenmiş çok parçalı, bevel'lı PBR silah GLB'leri (`AK-47`, `M4A1-S`, `M4A4`, `AWP`, `Desert Eagle`, `Glock-18`, `USP-S`, `MP9`, `Nova`, `Taktik Bıçak`, `C4`, `El Bombası`) ve eldivenli FPS kolları. Godot 4.5 `z_clip_scale` sayesinde silahlar duvarların içine girmez.
- **CS2 / Standoff 2 silah hissi:** Geri tepme (spray pattern) + ayrı yaylı viewpunch, hareket isabet cezası, counter-strafe, dinamik nişangah, silah inceleme (inspect), AWP çift kademeli dürbün (scope), mermi izleri (tracer), namlu flaşı/ışığı, kovan fırlatma, duvar kurşun delikleri ve kıvılcım efektleri.
- **Tam ses tasarımı:** Her silah için ayrı katmanlı atış sesleri, şarjör değiştirme/kurma kolu sesleri, efsanevi metalik **kafa vuruşu *dink*** sesi, isabet/öldürme onay tonları, adım sesleri, el bombası/sis/flaş ve C4 bip/patlama sesleri (3D uzamsal ses).
- **2 Orijinal Taktiksel Harita + Eğitim Poligonu:**
  - **SOLARIS:** Güneşli Akdeniz/çöl taş mimarili bomba imha haritası (A Long, Orta Kapılar, Balkon, B Tünel, A & B bölgeleri).
  - **BASTION:** Akşamüstü endüstriyel beton avlu/depo taktiksel arenası.
  - **POLİGON:** Anında doğma, hedef talimi ve tüm silahları serbestçe deneme alanı.
  - Tüm haritalar gerçek **Poly Haven CC0** PBR dokuları ve 3D propları (varil, beton bariyer, ahşap sandık, cephane kutusu, çimento çuvalı) ile giydirilmiştir.
- **Oyun Modları:** `5v5 Rekabetçi (Bomba İmha)`, `2v2 Wingman`, `Takım Ölüm Maçı (TDM)`, `Eğitim Poligonu`.
- **Mobil Öncelikli Kontroller:** Dinamik joystick, sağ ekran kaydırma ile bakış, isteğe bağlı jiroskop, dokunmatik nişan yardımı (aim assist), ateşe basılı tutarken hedef kaydırma, hızlı silah slot çubuğu, radar minimap, satın alma pazarı ve silah inceleme butonu.
- **Silah Kaplamaları (Skins):** `Standart`, `Karbon Fiber`, `Çöl Kamuflaj`, `Kızıl Devre`, `Siber Buz`, `Altın Kaplama`, `Zümrüt Neon`, `Vektör Beyaz`.

## Geliştirme ve Doğrulama
- Godot **4.5.1** ile açın ve çalıştırın.
- Otomatik doğrulama: `.github/workflows/godot-validate.yml` (`tests/smoke_test.gd`).
- Android APK derleme: `.github/workflows/android-apk.yml` (manuel `workflow_dispatch` ile GitHub Release APK çıktısı).
- Lisans ve kaynak bilgileri: [docs/ASSET_CREDITS.md](docs/ASSET_CREDITS.md).
