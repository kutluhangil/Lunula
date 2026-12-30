# Kutluhan için yapılacaklar (güncellendi: 2026-12-30)

v1–v4.2 tüm yazılım fazları tamamlandı (`0d13ecb` v3.0, `425d916` v3.1 sertleştirme, `dd5abd9` v3.2 çift yönlü tarayıcı medya / akıllı pano, `d02cd70` v4.0 `FoundationModels` Apple Intelligence / dahili `POST /mcp` sunucusu / Oto-Profiller / 20-20-20 Göz Dinlendirme / 0 KB `AVAudioEngine` Odak Sesleri / 5-Cep Sepet / Touch ID TOTP 2FA / genişletilmiş `AppIntents`, v4.1 NotchNook Pro parite paketi ve **v4.2 Burnrate AI Command Center & Flagship Polish**: saf Swift `AIPricingCatalog` API karşılığı USD/TRY/EUR, 5h/7d kota çubukları, 14 günlük yakım grafiği, sandbox kqueue log okuyucu, sağlayıcıya özel Marka Vektör / Piksel Maskot çentik animasyonları, çoklu oturum şeridi + tek tık terminale dönüş, tarayıcı video `1×–2×` hız / `±10 sn` sarma, elastik sınır fiziği, metin sürükle-yut ve kamera Teleprompter önerisi). Tüm test paketleri yeşil.

Kod tarafında açık iş kalmadı; aşağıdakiler yalnızca **çentikli MacBook donanımı, Apple Developer dağıtım sırları veya ürün kararı** gerektiriyor:

## 1. Canlı Release kontrolü (5 dk)

1. Başka bir çentik uygulaması (Sapphire, Notchy vb.) açıksa kapat; adanın üstünü örtebilir.
2. `Config/Signing.xcconfig` yerelde Apple Development imzasına ayarlı (git dışı); tek komutla Release derleyip aç:
   ```bash
   cd /Volumes/ProjectClaude/Lunula && xcodebuild -project Lunula.xcodeproj -scheme Lunula -configuration Release -derivedDataPath build build && open build/Build/Products/Release/Lunula.app
   ```
3. Görsel ve akış kontrolü: İlk açılış (`420 × 320`), 5 sekmeli Ayarlar (`680 × 540`, Hakkında › Tanılama Raporu Kopyala), Araçlar sekmesi kaydırılabilir 14 araç ızgarası + Profil çubuğu, `⌘1/⌘2/⌘3` sekme geçişleri ve `Liquid Glass` / `Alcove` / `Boring` stilleri.

## 2. Çentikli MacBook'ta 3 donanım spike'ı (sonuçları tablolara yaz)

| Spike | Belge | Neyi karara bağlıyor |
|---|---|---|
| Tam ekran | `docs/qa/spikes/fullscreen.md` | Menü çubuğu sezgiseli doğru mu (Safari, Keynote, Xcode, maksimize pencere) |
| Music betik erişimi | `docs/qa/spikes/music-scripting.md` | Erişim grubu adları, akış/radyo çıktısı |
| Kamera/mikrofon | `docs/qa/spikes/camera-microphone-indicator.md` | İzin penceresi çıkmadan çalışıyor mu (çıkarsa o aygıt v1'den çıkar) |

## 3. Cihaz matrisi QA & 120 Hz performans (`T9.5–T9.6`)

- `docs/qa/checklist.md` (63/64 madde cihaz onayı bekliyor):
  - Kapalı ada çentikle birebir mi; hâle üst kenarı aydınlatıyor ve yalnız dışarı mı parlıyor
  - Non-activating key panel klavyeyi (`Esc`, `←`/`→`, `⌘1/2/3`, `⌘↩`, `⌘⌫`) gerçekten alıyor mu
  - İndirme uyarıları Ayarlar'dan açılınca çalışıyor mu (açılışta izin istemi çıkmadan)
  - Uyku/uyanma ×3, harici ekran tak/çıkar ×3, kapak kapalı hap modu
- **v3.0–v3.2 donanım kontrolleri:**
  - Cihaz içi Dikte (TR/EN mikrofon + Konuşma izni) ve "Mini AI'ya Gönder" akışı
  - Çevrimdışı `Translation` dil paketi
  - Vision arka plan silme (`-nobg.png`), PDF birleştirme, 720p video sıkıştırma ve hata uyarısı
  - Kamera Aynası kapanınca yeşil LED'in sönmesi
  - Tam ekran / seçili alan MP4 & GIF ekran kaydı → Raf
  - AirPods / Beats Sol–Sağ–Kutu pil uyarısı ve Sistem İstatistikleri satırı
  - `examples/hooks/claude-code-lunula.sh` (ve opsiyonel Gemini CLI / Cursor) ile gerçek `127.0.0.1` loopback onay köprüsü + `⌘↩` / `⌘⌫` karar akışı
- **v4.0 donanım kontrolleri:**
  - Mini AI içinde **Apple Intelligence (`FoundationModels`)** aygıtta canlı akış yanıtı (API anahtarsız, ağsız)
  - `examples/mcp/lunula-mcp.py` ile Claude Code / Cursor / Gemini CLI'dan canlı MCP araç çağrısı (`lunula_show_status`, `lunula_request_approval`)
  - Uygulama geçişinde **Oto-Profil** (Xcode → Kodlama, Keynote/Zoom → Sunum) ve **20-20-20 Göz Dinlendirme** uyarısı
  - **Odak Ses Manzarası** (Kahve/Pembe/Yağmur/Uğultu) hoparlör/kulaklık yumuşak fade-in/out + Pomodoro bitince sessiz kapanış
  - **5 cepli Sürükle-Dönüştür Sepeti** (görsel sürükleyip doğrudan Arka Plan Sil / Sıkıştır / OCR cebine bırakma)
  - **2FA Kodları (TOTP)** popover'ında `otpauth://` ekleme, 30 sn dairesel sayaç ve Touch ID kilit açma + Spotlight'tan yeni `AppIntents` komutları
- **v4.1 NotchNook parite kontrolleri:**
  - Dosya sürüklerken imleci sallayınca ("Sallayınca" modunda) Pocket sepetinin haptik ile açılması
  - Çentik üzerinde izleme dörtgeninde iki parmağı sola/sağa kaydırarak şarkı değiştirme + Apple Music "Sıradaki Şarkılar" listesi + Music öndeyken çentikte gizleme
  - Teleprompter'da **Ses (Voice)** modunda konuşurken kelimelerin altın vurguyla ilerlemesi ve çoklu metin geçişi
  - Biten zamanlayıcı kartında **Tekrarla / Durdur** düğmeleri ve geçici uyarıları `×` veya yana kaydırarak kapatma
  - Ajan onay kartında **Komutu Kopyala**, karar sonrası *İzin verildi / Reddedildi* uyarısı ve **Ekran Paylaşımı Gizlilik Modu** maskelemesi
- **v4.2 Burnrate AI Command Center & Flagship UX kontrolleri:**
  - Claude Code / Antigravity / Codex çalışırken çentik sol kanatta **Marka Vektör** (ve Ayarlar'dan **Piksel Maskot**) animasyonları, sağ kanatta API karşılığı (`$` / `₺` / `€`) veya `5h %` rozeti ve müzik çalarken kopuk metaball baloncukta görünüm
  - Ayarlar › Etkinlikler'den `~/.claude` / `~/.codex` / `~/.gemini` / `~/.claude.json` klasör/dosya yer imi bağlayıp kqueue ile 5h/7d kota çubukları, 14 günlük yakım grafiği ve proje kırılımının canlı güncellenmesi
  - Genişletilmiş adadaki aktif ajan şeridinden tek tıkla kaynak terminale/IDE'ye dönme
  - Tarayıcıda YouTube videosu oynarken çentikten `1× / 1.25× / 1.5× / 2×` hız değiştirme ve `-10s / +10s` sarma
  - Seçili metni genişletilmiş adaya sürükleyip Hızlı Notlar'a yutturma
- **VoiceOver turu:** Bulguları `docs/qa/accessibility.md` tablosuna yaz.
- **Ekran görüntüleri:** Double-Length Pseudolanguage + RTL (`docs/qa/shots/pseudo-*.png`), Hava TR/EN (`docs/qa/shots/weather-{tr,en}.png`).
- **Gerçek cihaz fikstürleri:** `ScreenDescriptor` değerleri (14"/16" MBP, Air, harici, kapak kapalı) ve rakip bundle ID'leri (`mdls -name kMDItemCFBundleIdentifier`).
- **Çentikli 120 Hz performans (`T9.5`):** `Scripts/perf/measure-idle.sh --seconds 120 --assert-idle`, müzik çalarken `< %1` CPU, Instruments Animation Hitches + Time Profiler (`syncWindows`, `phase`, `url`) ve 8 saatlik bellek gözlemi → `docs/qa/perf-log.md`.

## 4. İmzalı dağıtım ve ilk GitHub Release (`T9.7` — `docs/release.md`)

1. Developer ID Application sertifikasını oluşturup Anahtar Zinciri'nden `.p12` olarak dışa aktar.
2. App Store Connect'ten API anahtarı (`.p8`, *Developer* rolü) indir; Key ID ve Issuer ID'yi not et.
3. GitHub repo › *Settings › Secrets and variables › Actions* altına 6 secret'ı ekle:
   `DEVELOPER_ID_CERT_P12`, `DEVELOPER_ID_CERT_PASSWORD`, `APPSTORE_CONNECT_KEY_ID`, `APPSTORE_CONNECT_ISSUER_ID`, `APPSTORE_CONNECT_KEY_P8`, `DEVELOPMENT_TEAM`.
4. Yerel `notarytool` denemesi sonrası ilk ön sürümü etiketle:
   ```bash
   git tag v0.1.0-rc1 && git push origin v0.1.0-rc1
   ```
   (`release.yml` imzalı, noter onaylı, zımbalı DMG + `SHA256SUMS.txt` + `lunula.rb` üretip GitHub Release'e yükler.)
5. İnen DMG'yi temiz bir Mac'te aç; Gatekeeper uyarısı çıkmamalı.

## 5. Marka taraması ve ürün kararları

- **Marka taraması:** TÜRKPATENT / USPTO / EUIPO (sınıf 9 ve 42) "Lunula" taraması → sonucu `docs/release.md`'ye yaz.
- **Sparkle 2 otomatik güncelleme:** Direct DMG hedefi için 3. parti bağımlılık onayı + EdDSA anahtar çifti + appcast barındırma kararı.
- **Mac App Store zamanlaması:** MAS hedefinde `LUNULA_SPOTIFY` kapalı ayrı yapılandırma ve opsiyonel `WeatherKit` kararı (`docs/superpowers/plans/v1/backlog.md`).
