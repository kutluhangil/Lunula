# Lunula v4.4.0 — Mac App Store Connect Teslim Paketi

Bu belge, Lunula’yı **Mac App Store**’a sorunsuz yüklemek ve Apple incelemesinden tek seferde geçmek için gereken tüm teknik kontrolleri, kopyala-yapıştır mağaza metinlerini ve inceleme notlarını içerir.

## 1. Teknik Hazırlık Kontrol Listesi (Tamamlandı)
- **Bundle ID:** `com.kutluhangul.lunula`
- **Sürüm / Derleme:** `4.4.0` (`CFBundleVersion = 44`)
- **Minimum İşletim Sistemi:** `macOS 15.0 Sequoia` (macOS 26 Tahoe’da yerel Liquid Glass & Apple Intelligence destekli)
- **Kategori:** `public.app-category.productivity` (Üretkenlik)
- **App Sandbox & Hardened Runtime:** Açık (`App/Lunula-AppStore.entitlements`)
- **Temporary Exception Temizliği:** `App/Lunula-AppStore.entitlements` içinde hiçbir `com.apple.security.temporary-exception.*` anahtarı yok (Spotify Apple Events istisnası MAS derlemesinde `LUNULA_APPSTORE` ile otomatik çıkarılır; resmi Apple Music `com.apple.security.scripting-targets` korunur).
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` (`App/Info.plist` içine eklendi).
- **Özel API / Süreç Kaçışı:** `Scripts/check-architecture.sh` ile 0 ihlal doğrulandı.
- **Uygulama Simgesi:** `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png` (1024×1024 px) hazır.
- **Gizlilik Politikası URL’si:** `https://lunula.kutluhangil.dev/privacy/`
- **Destek / Pazarlama URL’si:** `https://lunula.kutluhangil.dev` · `destek@kutluhangil.dev`

## 2. Mac App Store Arşivi Oluşturma ve Yükleme
Apple Developer Program üyeliğiyle Xcode’da giriş yaptıktan sonra tek komutla MAS arşivini oluştur:

```bash
./Scripts/release/archive-appstore.sh --team <APPLE_TEAM_ID>
open build/Lunula-AppStore.xcarchive
```

Xcode Organizer açıldığında:
1. **Distribute App** → **App Store Connect** → **Upload**
2. İsteğe bağlı olarak **Validate App** çalıştırarak ön doğrulama yap.
3. App Store Connect’te yeni macOS uygulaması oluştur (`com.kutluhangul.lunula`) ve aşağıdaki metinleri yapıştır.

---

## 3. App Store Connect Metinleri (Türkçe)
- **Uygulama Adı:** `Lunula — Çentik Adası`
- **Alt Başlık (≤30 karakter):** `Çentiğinizde yaşayan küçük ay`
- **Tanıtım Metni:**
  > MacBook çentiğini (ve harici ekranları) müzik, Burnrate AI ajan takibi, 5-cep dosya rafı, ses takipli teleprompter ve akıllı panoya dönüştürün — App Sandbox açık, boştayken %0.00 CPU.
- **Anahtar Kelimeler (≤100 karakter):**
  `çentik,notch,dynamic island,müzik,pano,teleprompter,pomodoro,ai,claude,dosya rafı,2fa,araçlar`
- **Açıklama:**
  > Lunula, macOS 15 Sequoia ve macOS 26 Tahoe için sıfırdan SwiftUI ve AppKit ile geliştirilen yerel bir çentik adasıdır. İlk günden App Sandbox açık, sıfır özel API, sıfır telemetri ve boştayken %0.00 CPU ilkesiyle tasarlandı.
  >
  > ÖNE ÇIKANLAR
  > • Şimdi Çalıyor & Spektrum: Apple Music kontrolü, iki parmak yatay parça değiştirme, Podcast ±15 sn modu, Sıradaki listesi, 8-bant canlı spektrum ve senkronize şarkı sözleri.
  > • Burnrate AI & Etkileşimli Ajan Kontrolü: Claude Code, Antigravity, Codex, Gemini, Cursor ve Copilot için canlı vektör/piksel animasyonlar, USD/TRY/EUR API karşılığı, %80/%95/Reset kota uyarıları, çentikten tıklanabilir soru/plan onayı, Retro 8-Bit/Yumuşak ses paketi ve `🔒 Cihaz İçi` gizlilik rozeti.
  > • Salla-Aç 5-Cep Dosya Rafı: Dosya sürüklerken imleci sallayın; Raf, AirDrop, Vision Arka Plan Sil, Sıkıştır, PDF Birleştir ve OCR cepleri anında açılsın.
  > • Özelleştirilebilir Ana Sayfa & Harici Ekranlar: Ana sayfa kartlarını açıp kapatın ve sıralayın; çentiksiz harici ekranlarda Gizli, Saat, AI Kota halkası veya Parıltı bekleme stilini seçin.
  > • Akıllı Pano, Canlı RSS Akışı & ⌘K Palet: UTM Temiz Linkler, düz metin yapıştırma, 2FA kod algılama, Vision QR tarayıcı, 1-tık cihaz içi AI düzeltme, talep üzerine HTTPS RSS/Atom haber akışı, birim/döviz çevirici ve emoji seçici.
  > • Ses Takipli Teleprompter & Touch ID 2FA: Kamera altında göz teması kurarak konuşma takipli prompter ve yalnızca Keychain’de saklanan yerel RFC 6238 2FA kodları.
  > • Sistem & Odak: Pomodoro, 0 KB prosedürel yağmur/kahve odak sesleri, Dünya Saatleri, Wi-Fi dBm, pil sağlığı, günlük veri sayacı ve Obsidyen / macOS 26 Liquid Glass çift yüzey.

---

## 4. App Store Connect Metadata (English — Primary)
- **App Name:** `Lunula — Notch Island`
- **Subtitle (≤30 chars):** `A living island for your notch`
- **Promotional Text:**
  > Turn your MacBook notch (and external displays) into a fluid command center for music, AI agent limits, 5-pocket file transforms, voice teleprompter, and smart clipboard — 0.00% idle CPU.
- **Keywords (≤100 chars):**
  `notch,dynamic island,music,clipboard,teleprompter,pomodoro,ai,shelf,qr,ocr,2fa,liquid glass`
- **Description:**
  > Lunula turns the MacBook notch — and external displays in Pill Mode — into a quiet, native macOS 15 Sequoia & macOS 26 Tahoe island built with SwiftUI and AppKit. Sandboxed from commit one with zero private APIs, zero telemetry, and verified 0.00% median idle CPU.
  >
  > HIGHLIGHTS
  > • Now Playing & Live Spectrum: Apple Music controls, two-finger horizontal track swipe, ±15s podcast skip mode, Playing Next queue, 8-band CoreAudio spectrum, and synced lyrics.
  > • Burnrate AI & Interactive Agent Control: Provider-branded notch animations for Claude, Antigravity, Codex, Gemini, Cursor & Copilot, USD/TRY/EUR API equivalents, 80%/95%/Reset quota alerts, clickable notch Q&A & Markdown plan reviews, Subtle/Retro 8-Bit cues, and an explicit On-Device privacy badge.
  > • Customizable Home & External Displays: Reorder/toggle Home cards (including AI Burnrate & World Clock) and pick Hidden, Clock, AI Quota Ring, or Minimal Glow idle pills on notchless displays.
  > • Shake-to-Summon 5-Pocket Shelf: Shake while dragging files to summon Shelf, AirDrop, Vision Remove Background, Compress, PDF Merge, and OCR.
  > • Smart Clipboard, On-Demand RSS Feed & ⌘K Palette: Clean Links (UTM stripper), plain-text copy, 2FA OTP badge, Vision QR scanner, on-device AI proofread, zero-polling HTTPS RSS/Atom feed, unit/currency converter, and emoji search.
  > • Voice Teleprompter & Touch ID 2FA: On-device speech-tracked script under your camera plus Keychain-only RFC 6238 authenticator.
  > • Focus & System Telemetry: Pomodoro, 0 KB procedural AVAudioEngine rain/brown noise, pinned World Clock, Wi-Fi dBm, MacBook battery health, Obsidian & macOS 26 Liquid Glass surfaces.

---

## 5. App Privacy (Nutrition Label)
- **Do you or your third-party partners collect data from this app?** → **No, we do not collect data from this app.**
- **Privacy Policy URL:** `https://lunula.kutluhangil.dev/privacy/`
- **Support URL:** `https://lunula.kutluhangil.dev`

## 6. App Review Notes (İnceleme Ekibine Kopyala)
> Lunula is a free, open-source macOS 15+ productivity utility running strictly inside the App Sandbox with zero private APIs and zero data collection.
>
> • Status bar / LSUIElement app: Lunula appears at the top notch area (or floating pill on notchless Macs) and in the menu bar.
> • Permissions are strictly opt-in and requested only when the reviewer activates each tool:
>   - Apple Music Scripting Target (`com.apple.Music`): used solely to read Now Playing track metadata and control playback.
>   - Calendar & Reminders: optional agenda and Apple Reminders integration.
>   - Camera, Microphone & Speech Recognition: used strictly while Camera Mirror, on-device Dictation, or Voice-Tracked Teleprompter is opened.
>   - Location: optional approximate location for Open-Meteo weather (manual city search works without location permission).
>   - Local network server (`com.apple.security.network.server`): binds exclusively to `127.0.0.1` loopback with a random 256-bit Bearer token for local developer CLI hooks and MCP integration; no external port is exposed.
>   - Downloads read-only & User-selected files: used solely for optional download completion alerts and Shelf drag-and-drop file conversion.
> • No login or account is required to test any feature.
