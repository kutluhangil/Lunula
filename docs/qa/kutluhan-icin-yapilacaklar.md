# Kutluhan için yapılacaklar (güncellendi: 2026-12-25)

v1–v3.0 tüm kod fazları (Ada tasarım sistemi, 5 sekmeli Ayarlar + İlk Açılış, TR/EN tam yerelleştirme dahil tüm 9 `InfoPlist` izin metni, uygulama ikonu, Alcove/Boring/Liquid Glass + su damlası fiziği, canlı 8-bant CoreAudio ses spektrumu, kamera aynası, alan seçmeli MP4/GIF ekran kaydedici, akışlı Mini AI, pano gizlilik zırhı + görsel pano/OCR + QR, loopback `127.0.0.1` AI ajan onay köprüsü, Raf Laboratuvarı v2, cihaz içi sesli dikte, çevrimdışı çeviri, çağrı şeridi, çoklu medya kaynak seçici, çalışma profilleri, JSON ayar yedeği, sparkline kartları) ve 104 test dosyasının tamamı yeşil. Aşağıdakiler yalnızca **çentikli MacBook donanımı, Apple Developer dağıtım sırları veya ürün kararı** gerektirdiği için kaldı:

## 0. Sonraya ertelenen kararlar

1. **Sparkle 2 otomatik güncelleme entegrasyonu:** Üçüncü parti bağımlılık onayı (`AGENTS.md`) + EdDSA anahtar çifti + appcast barındırma kararı verildiğinde MAS dışı doğrudan dağıtım hedefine eklenecek.
2. **Canlı Release QA ve `v0.1.0-rc1` çıkışı:** Aşağıdaki 1–5. bölümlerdeki canlı MacBook görsel/donanım kontrolleri, Apple Developer imzalama sırları ve ilk etiket (`v0.1.0-rc1`) çıkışı birlikte yapılacak.

## 1. Hazırlık ve canlı kontrol (5 dk)

1. `Config/Signing.xcconfig` dosyasına ücretli Apple Developer `DEVELOPMENT_TEAM` kimliği yazıldı (git dışı); yerel derlemelerde Apple Development imzasıyla izinler kalıcı kalır.
2. Başka bir çentik uygulaması (Sapphire, Notchy vb.) açıksa kapat; adanın üstünü örtebilir.
3. Release derle ve çalıştır:
   `xcodebuild -project Lunula.xcodeproj -scheme Lunula -configuration Release -derivedDataPath build build && open build/Build/Products/Release/Lunula.app`
4. Görsel doğrulama: `AppIcon`, 680 × 540 Ayarlar penceresi (TR + EN), 420 × 320 İlk Açılış, Araçlar sekmesi kaydırılabilir 14 araç ızgarası + Profil çubuğu ve genişlemiş ada sol kanat taşma (`ellipsis.circle`) kontrolü.

## 2. Donanım spike'ları (karar senin; sonuçları tablolara yaz)

| Spike | Belge | Neyi karara bağlıyor |
|---|---|---|
| Tam ekran | `docs/qa/spikes/fullscreen.md` | Menü çubuğu sezgiseli doğru mu (Safari, Keynote, Xcode, maksimize pencere) |
| Music betik erişimi | `docs/qa/spikes/music-scripting.md` | Erişim grubu adları, akış/radyo çıktısı |
| Kamera/mikrofon | `docs/qa/spikes/camera-microphone-indicator.md` | İzin penceresi çıkmadan çalışıyor mu (çıkarsa o aygıt v1'den çıkar) |

## 3. Cihaz matrisi QA (`T9.6`) + v3.0 canlı donanım kontrolleri

`docs/qa/checklist.md` (63/64 madde cihaz onayı bekliyor):

- Kapalı ada çentikle birebir mi; hâle üst kenarı aydınlatıyor ve yalnız dışarı mı parlıyor
- Non-activating key panel klavyeyi (Esc, ←/→) gerçekten alıyor mu
- İndirme uyarıları Ayarlar'dan açılınca çalışıyor mu (açılışta izin istemi çıkmadan)
- v3.0 donanım kontrolleri: Cihaz içi Sesli Dikte (TR/EN mikrofon + Konuşma izni), çevrimdışı `Translation` dil paketi, Vision arka plan silme (`-nobg.png`), Kamera Aynası kapanınca yeşil LED sönmesi, MP4/GIF ekran kaydı ve Claude Code `PermissionRequest` loopback onay köprüsü (`agent-bridge.json`)
- VoiceOver turu → `docs/qa/accessibility.md`
- Double-Length Pseudolanguage + RTL ekran görüntüleri → `docs/qa/shots/pseudo-*.png`
- Hava TR/EN ekran görüntüleri → `docs/qa/shots/weather-{tr,en}.png`
- Gerçek `ScreenDescriptor` değerleri (14"/16" MBP, Air, harici, kapak kapalı) ve rakip uygulama bundle ID'leri (`mdls -name kMDItemCFBundleIdentifier`)

## 4. Çentikli MacBook performans ölçümü (`T9.5`)

- Mac mini boşta bütçesi temiz (`docs/qa/perf-log.md`).
- Çentikli 120 Hz MacBook'ta: `Scripts/perf/measure-idle.sh --seconds 120 --assert-idle`, müzik çalarken ölçüm (`< %1`), Instruments Animation Hitches + Time Profiler (`syncWindows`, `phase`, `url`) ve 8 saatlik bellek gözlemi.

## 5. İmzalı sürüm ve marka (`T9.7`)

`docs/release.md` adımları:
1. Developer ID Application sertifikası + `.p12` + App Store Connect API anahtarı (`.p8`).
2. 6 GitHub Secret (`DEVELOPER_ID_CERT_P12`, `DEVELOPER_ID_CERT_PASSWORD`, `APPSTORE_CONNECT_KEY_ID`, `APPSTORE_CONNECT_ISSUER_ID`, `APPSTORE_CONNECT_KEY_P8`, `DEVELOPMENT_TEAM`).
3. TÜRKPATENT / USPTO / EUIPO (sınıf 9 ve 42) "Lunula" marka taraması → `docs/release.md`.
4. Yerel `notarytool` denemesi, ardından `git tag v0.1.0-rc1 && git push origin v0.1.0-rc1`.

## 6. Açık ürün kararları

- `docs/features/notchy-ozellik-listesi.md` Kategori C: Masaüstü ekran görüntüsü klasör izleyicisi, Sparkle / Lottie üçüncü parti paketleri.
- Mac App Store yayın zamanlaması ve `LUNULA_SPOTIFY` MAS kararı (`docs/superpowers/plans/v1/backlog.md`).
