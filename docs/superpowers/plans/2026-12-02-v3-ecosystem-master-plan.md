# Lunula v3.0 — Ekosistem Liderliği & Sandbox-Native Yetenekler Uygulama Planı

> **Ajan / uygulayıcı notu:** Bu plan `writing-plans` + `subagent-driven-development` + `test-driven-development` disiplinleriyle hazırlanmıştır. Her görev TDD (önce kırılan test, sonra minimal uygulama, sonra yeşil doğrulama) ve faz sonu `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh` kapısıyla ilerler. İlerleme yalnız bu belgedeki onay kutularından (`- [ ]`) izlenir.

**Hedef:** Lunula'yı App Sandbox + Hardened Runtime + sıfır özel API ilkesinden milim sapmadan, 2026 macOS çentik ekosistemindeki (Droppy, NotchNook Pro, DynamicLake, Atoll, Cyclop, ClaudeNotch, capa-the-notch) en güçlü özellikleri kapsayan ve geliştirici/üretkenlik tarafında öne geçiren v3.0 düzeyine taşımak.

**Mimari:** 4 SPM paketi (`IslandCore` saf mantık/Linux-testable, `IslandDesign` token/şekil/görsel, `IslandServices` sistem adaptörleri/SwiftUI yasak, `IslandFeatures` SwiftUI/IslandServices yasak) + `App/` (`CompositionRoot` tek enjeksiyon noktası) korunur. Yeni yetenekler 6 bağımsız, sırayla gönderilebilir faza bölünür; her faz kendi testleri ve mimari bekçisiyle tek başına eksiksiz ve temiz bırakılır.

**Teknoloji Yığını:** Swift 6.0 (strict concurrency, `@MainActor` açık), SwiftUI + AppKit (macOS 26 SDK), `Network` (`NWListener` yalnız `127.0.0.1`), `Vision` (`VNGenerateForegroundInstanceMaskRequest`, `VNRecognizeTextRequest`), `CoreImage` (`CIFilter.qrCodeGenerator`), `PDFKit`, `AVFoundation` (`AVAssetExportSession`, `AVAudioEngine`), `Speech` (`SFSpeechRecognizer`), `Translation` (`TranslationSession` / `.translationTask`), `CoreAudio`. Sıfır yeni 3. parti bağımlılık.

**Referans Kaynaklar:** `CLAUDE.md`, `project.yml`, `Scripts/check-architecture.sh`, `Scripts/check-entitlements.sh`, `docs/superpowers/plans/2026-11-27-v25-craft-motion-settings-plan.md`.

## Küresel Kısıtlar (Global Constraints)

- **App Sandbox + Hardened Runtime zorunlu:** `Scripts/check-entitlements.sh` her Release derlemesinde geçmelidir.
- **Sıfır özel API & sıfır harici süreç:** `MediaRemote`, `SkyLight`/`SLS*`, `CGS*`, `DisplayServices`, `CoreBrightness`, `dlopen`/`dlsym`, `AXIsProcessTrusted`, `AXUIElement`, `CGEventPost`, `Process()`/`NSTask`, `/usr/bin/*`, `NSWindow.sharingType`, `DispatchQueue.main.sync` yasak (`Scripts/check-architecture.sh`).
- **Paket sınırları:** `IslandCore` yalnız `Foundation`/`Observation` (+ `#if canImport(CoreGraphics)`), `IslandServices` SwiftUI import etmez, `IslandFeatures` `IslandServices` import etmez.
- **Sıfır arka plan polling:** Olay tabanlı (`NotificationCenter`, `NWListener`, `AVAudioEngine` yalnız aktif diktede, `refresh()` yalnız kullanıcı açınca). Boşta bütçe: CPU < %0.1, uyanma < 1/sn, bellek < 120 MB.
- **Sürpriz izin yok:** Mikrofon, Konuşma Tanıma, Kamera, Ekran Kaydı izinleri yalnız kullanıcı ilgili aracı başlattığında istenir.
- **Tasarım ve lokalizasyon:** Ada çekirdeği `#000000`, en küçük metin `11 pt`, yay bounce ≤ `0.12`, geçiş ≤ `2 s`, kullanıcıya dönük her metin TR + EN String Catalog'da ve ünlem işareti (`!`) içermez.
- **Git kuralı:** Commit ve push yalnız Kutluhan açıkça istediğinde; yapay zekâ/model imzası yok, doğrudan `main`.

## İnceleme Odağı (Review Focus — Gözden Kaçabilecek 5 Kritik Hata Sınıfı)

1. **Gizli/geçici pano atlanırken `lastChangeCount` güncellenmezse sonsuz yeniden okuma:** `ClipboardPrivacyFilter` bir kopyalamayı reddettiğinde `PasteboardMonitor.lastChangeCount` yine güncellenmelidir; aksi halde uygulama her etkinleştiğinde aynı şifre yeniden kontrol edilir (Faz 1, Görev 1.2).
2. **Görsel pano girişleri silinince/temizlenince disk sızıntısı:** `ClipboardHistoryStore` bir görsel kaydını düşürdüğünde veya `clearUnpinned()` çağırdığında `ClipboardImages/` altındaki PNG dosyası da silinmeli; eski `clipboard.entries.v1` JSON'u `kind` alanı olmadan da sorunsuz decode edilmelidir (Faz 1, Görev 1.1–1.2).
3. **Ajan onay köprüsü asılı kalırsa Claude Code / Codex kilitlenmesi:** `AgentBridgeService` zaman aşımına uğrar, uygulama kapanır veya bağlantı koparsa bekleyen `CheckedContinuation` mutlaka bir kez (`timeout` / `cancelled`) tamamlanmalı, çift resume veya kilitlenme asla olmamalıdır (Faz 2, Görev 2.1).
4. **Sandbox güvenlik kapsamlı dosya erişimi (`securityScopedResource`) sızıntısı:** `ShelfConverter` yeni arka plan silme / PDF birleştirme / video sıkıştırma işlemlerinde `startAccessingSecurityScopedResource()` mutlaka `defer` ile kapatılmalı ve ağır işler `Task.detached` içinde çalışmalıdır (Faz 3, Görev 3.1–3.3).
5. **Sesli dikte oturumu kapanırken mikrofon/ses motoru açık kalması:** Dikte iptal edilince, popover kapanınca veya izin reddedilince `AVAudioEngine.stop()`, `inputNode.removeTap(onBus: 0)` ve `SFSpeechAudioBufferRecognitionRequest.endAudio()` istisnasız çağrılmalı; kompakt kanattaki kırmızı dalga göstergesi hemen kalkmalıdır (Faz 4, Görev 4.1).

---

## Faz Özeti ve Uygulama Sırası

| Faz | Sürüm Hedefi | Odak | Bağımlılık |
| :--- | :--- | :--- | :--- |
| **Faz 1** | `v3.0-P1` | Pano Gizlilik Zırhı (`ConcealedType` / uygulama hariç tutma), Görsel Pano + Vision OCR, Anlık Arama | Bağımsız (Öncelik 1 — güvenlik açığı kapatır) |
| **Faz 2** | `v3.0-P2` | Gerçek Çift Yönlü AI Ajan Onay Köprüsü (`127.0.0.1` `NWListener` + Bearer Token + Ada Üstü Onay Şeridi + `claude-code-lunula.sh`) | Bağımsız (Öncelik 2 — geliştirici amiral gemisi) |
| **Faz 3** | `v3.0-P3` | Raf Dosya Laboratuvarı v2: Arka Plan Silme (`Vision`), Çoklu PDF Birleştirme (`PDFKit`), Görsel/Video Sıkıştırma & M4A Çıkarma (`AVFoundation`), Anında QR Kod (`CoreImage`) | Faz 1 (QR pano entegrasyonu) |
| **Faz 4** | `v3.0-P4` | Cihaz İçi Sesli Dikte (`SFSpeechRecognizer` + canlı spektrum) & Çevrimdışı Anlık Çeviri (macOS 26 `Translation`) | Bağımsız |
| **Faz 5** | `v3.0-P5` | Canlı Toplantı Modu (dar kanat "Katıl" + çağrı içi Mik/Ayna şeridi), Çoklu Medya Kaynak Seçici, CoreAudio Ana Sistem Sesi & Disk Telemetrisi | Bağımsız |
| **Faz 6** | `v3.0-P6` | Çalışma Profilleri (`Kodlama` / `Sunum` / `Odak`), JSON Ayar Yedekleme/Geri Yükleme & Zengin `lunula://activity/show` Sparkline/Rozet Kartları | Faz 1–5 tamamlanınca |

---

## Faz 1 — Pano Gizlilik Zırhı, Görsel Pano + OCR ve Anlık Arama (`v3.0-P1`)

### Görev 1.1: `ClipboardPrivacyFilter`, `ClipboardEntryKind` ve Arama (`IslandCore`)

**Dosyalar:**
- Oluştur: `Packages/IslandCore/Sources/IslandCore/Clipboard/ClipboardPrivacyFilter.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Clipboard/ClipboardHistoryStore.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Settings/IslandSettings.swift`
- Test: `Packages/IslandCore/Tests/IslandCoreTests/ClipboardHistoryTests.swift`

**Arayüzler:**
- Üretir:
  - `ClipboardPrivacyFilter.concealedPasteboardTypes: Set<String>`
  - `ClipboardPrivacyFilter.defaultExcludedBundleIDs: Set<String>`
  - `ClipboardPrivacyFilter.shouldSkip(pasteboardTypes: Set<String>, frontmostBundleID: String?, excludedBundleIDs: Set<String>) -> Bool`
  - `ClipboardEntryKind: Codable, Equatable, Sendable` (`.text`, `.image(fileName: String, width: Int, height: Int)`)
  - `ClipboardEntry.kind: ClipboardEntryKind` (geriye dönük uyumlu `Codable`, eksikse `.text`)
  - `ClipboardHistoryStore.recordImage(fileName: String, width: Int, height: Int, summaryText: String)`
  - `ClipboardHistoryStore.filteredEntries(query: String) -> [ClipboardEntry]`
  - `ClipboardHistoryStore.onImageRemoved: (@MainActor (String) -> Void)?`
  - `IslandSettings.excludedClipboardBundleIDs: [String]`

- [x] **Adım 1:** `ClipboardHistoryTests.swift` içine kırılan testler ekle:
  - `concealedTypeIsSkipped`, `transientTypeIsSkipped`, `excludedPasswordManagerBundleIsSkipped`, `normalAppTextIsAllowed`
  - `legacyClipboardJSONDecodesAsTextKind`
  - `recordImageAndPruneFiresOnImageRemoved`
  - `filteredEntriesMatchesCaseAndDiacriticInsensitively`
- [x] **Adım 2:** `swift test --package-path Packages/IslandCore --filter ClipboardHistoryTests` çalıştır, derleme/test hatasını gör.
- [x] **Adım 3:** `ClipboardPrivacyFilter.swift`, `ClipboardHistoryStore.swift` ve `IslandSettings.swift` (`excludedClipboardBundleIDs` varsayılan `ClipboardPrivacyFilter.defaultExcludedBundleIDs.sorted()`, geriye dönük uyumlu `decodeIfPresent`) uygulamasını yaz.
- [x] **Adım 4:** `swift test --package-path Packages/IslandCore` çalıştır, tüm testlerin geçtiğini doğrula.

### Görev 1.2: `PasteboardMonitor` Gizlilik Filtresi, Görsel Depolama ve Pano OCR (`IslandServices`)

**Dosyalar:**
- Düzenle: `Packages/IslandServices/Sources/IslandServices/Clipboard/PasteboardMonitor.swift`
- Test: `Packages/IslandServices/Tests/IslandServicesTests/PasteboardMonitorTests.swift` (yeni)

**Arayüzler:**
- Tüketir: `ClipboardPrivacyFilter`, `ClipboardHistoryStore.recordImage`, `ShelfConverter.extractText(from:)`
- Üretir:
  - `PasteboardMonitor.excludedBundleIDsProvider: () -> Set<String>`
  - `PasteboardMonitor.imageStorageDirectory: URL`
  - `PasteboardMonitor.imageURL(forFileName: String) -> URL`
  - `PasteboardMonitor.deleteImageFile(_ fileName: String)`
  - `PasteboardMonitor.copyImageToPasteboard(fileName: String) -> Bool`
  - `PasteboardMonitor.extractTextFromImage(fileName: String) async throws -> String`

- [x] **Adım 1:** `PasteboardMonitorTests.swift` içinde özel `NSPasteboard.withUniqueName()` ile test yaz:
  - `skipsConcealedPasteboardAndAdvancesChangeCount`
  - `recordsImageEntryToDiskAndCopiesBack`
  - `deleteImageFileRemovesPNGFromDisk`
- [x] **Adım 2:** `swift test --package-path Packages/IslandServices --filter PasteboardMonitorTests` ile kırıldığını doğrula.
- [x] **Adım 3:** `PasteboardMonitor.swift` içinde:
  - `checkNow(pasteboard:frontmostBundleID:)` enjekte edilebilir yardımcı ekle (üretim varsayılanı `.general` ve `NSWorkspace.shared.frontmostApplication?.bundleIdentifier`).
  - Gizli/hariç tutulan kopyalamalarda `lastChangeCount` güncellenip hemen dönülür.
  - Metin yoksa ve `NSImage(pasteboard:)` varsa max `1024 px` PNG olarak `imageStorageDirectory` içine yazar (`CGImageDestination` / `NSBitmapImageRep`), `store.recordImage(...)` çağırır.
  - `store.onImageRemoved` geri çağrısını `deleteImageFile` ile bağla.
- [x] **Adım 4:** `swift test --package-path Packages/IslandServices --filter PasteboardMonitorTests` yeşil.

### Görev 1.3: Pano Popover Arama, Görsel Önizleme + OCR ve Ayarlar Hariç Tutma (`IslandFeatures` + `App`)

**Dosyalar:**
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolsActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolPopovers.swift`
- Düzenle: `App/Sources/CompositionRoot.swift`
- Düzenle: `App/Sources/CompositionRoot+QuickTools.swift`
- Düzenle: `App/Sources/Settings/ToolsSettingsView.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings`
- Düzenle: `App/Resources/Localizable.xcstrings`

**Arayüzler:**
- Tüketir: `ClipboardHistoryStore.filteredEntries`, `PasteboardMonitor.imageURL`, `copyImageToPasteboard`, `extractTextFromImage`
- Üretir:
  - `QuickToolsActions.clipboardImage: @MainActor (String) -> NSImage?`
  - `QuickToolsActions.copyClipboardImage: @MainActor (String) -> Void`
  - `QuickToolsActions.ocrClipboardImage: @MainActor (String) async -> String?`

- [x] **Adım 1:** `QuickToolsActions` içine görsel/OCR kapanışlarını varsayılan no-op değerlerle ekle.
- [x] **Adım 2:** `ClipboardPopoverView` içine arama çubuğu (`TextField`), görsel satır önizlemesi (`48 × 32` thumbnail + `OCR` ve `Kopyala` düğmeleri) ve gizlilik kalkanı rozeti ekle.
- [x] **Adım 3:** `CompositionRoot` + `CompositionRoot+QuickTools.swift` bağlantısını kur; `ToolsSettingsView.swift` içine "Pano Gizliliği — Hariç Tutulan Uygulamalar" listesi (ekle/çıkar + varsayılana dön) koy.
- [x] **Adım 4:** TR + EN dizgileri ekle (ünlemsiz), Faz 1 kapısını çalıştır: `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh`.

---

## Faz 2 — Gerçek Çift Yönlü AI Ajan Onay Köprüsü (`v3.0-P2`)

### Görev 2.1: Loopback `AgentBridgeService` (`127.0.0.1` `NWListener` + Token + Long-Poll) (`IslandServices` + `IslandCore`)

**Dosyalar:**
- Oluştur: `Packages/IslandCore/Sources/IslandCore/Automation/AgentBridgeProtocol.swift`
- Oluştur: `Packages/IslandServices/Sources/IslandServices/Automation/AgentBridgeService.swift`
- Düzenle: `project.yml` (`com.apple.security.network.server: true` entitlement + `Scripts/bootstrap.sh` ile `App/Lunula.entitlements` güncellemesi)
- Test: `Packages/IslandCore/Tests/IslandCoreTests/AgentBridgeProtocolTests.swift`
- Test: `Packages/IslandServices/Tests/IslandServicesTests/AgentBridgeServiceTests.swift`

**Arayüzler:**
- Üretir:
  - `AgentBridgeDecision: String, Codable, Sendable` (`.allow`, `.deny`, `.timeout`)
  - `AgentApprovalPayload: Codable, Equatable, Sendable` (`id`, `agent`, `tool`, `command`, `timeoutSeconds`)
  - `AgentBridgeDescriptor: Codable, Equatable, Sendable` (`port`, `token`, `pid`)
  - `AgentBridgeHTTPParser.parseRequest(_ data: Data) -> AgentBridgeHTTPRequest?` (saf Swift, Linux-testable)
  - `AgentBridgeService`:
    - `start() throws -> AgentBridgeDescriptor` (yalnız `127.0.0.1`, port `0`, `SecRandomCopyBytes` 32-bayt hex token, descriptor dosyasını `0600` ile `Application Support/Lunula/agent-bridge.json` yoluna yazar)
    - `stop()` (tüm bekleyen continuation'ları `.timeout` ile tek seferde çözer, descriptor dosyasını siler)
    - `resolve(id: String, approved: Bool)` (bekleyen HTTP isteğine `200 OK {"decision":"allow"|"deny"}` döner)
    - `onApprovalRequested: (@MainActor (AgentApprovalRequest) -> Void)?`
    - `onActivityCommand: (@MainActor (CustomActivityRequest) -> Void)?`
    - `onUsageUpdate: (@MainActor (String, Int, Double, Int) -> Void)?`

- [x] **Adım 1:** `AgentBridgeProtocolTests.swift` ve `AgentBridgeServiceTests.swift` içinde kırılan testleri yaz:
  - Geçersiz/eksik Bearer token → `401 Unauthorized`
  - Geçerli `POST /v1/approval` + eşzamanlı `resolve(id:approved: true)` → `200 OK {"decision":"allow"}`
  - Zaman aşımı veya `stop()` → `{"decision":"timeout"}` ve asla çift resume yok
- [x] **Adım 2:** Testleri çalıştırıp başarısız olduğunu doğrula.
- [x] **Adım 3:** `AgentBridgeProtocol.swift` ve `AgentBridgeService.swift` (`NWListener` + `NWParameters.tcp` + `requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)`) uygulamasını yaz. `project.yml` içine `com.apple.security.network.server: true` ekle ve `Scripts/bootstrap.sh` çalıştır.
- [x] **Adım 4:** `IslandCore` + `IslandServices` testlerini çalıştır, yeşil doğrula.

### Görev 2.2: Ada Üstü Tek Tık Onay Şeridi + `claude-code-lunula.sh` Çift Yönlü Kanca (`IslandFeatures` + `App` + `examples/hooks/`)

**Dosyalar:**
- Oluştur: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/AgentApprovalBannerView.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Root/ExpandedView.swift`
- Düzenle: `App/Sources/CompositionRoot.swift`
- Düzenle: `App/Sources/CompositionRoot+QuickTools.swift`
- Düzenle: `App/Sources/Settings/ActivitiesSettingsView.swift`
- Düzenle: `examples/hooks/claude-code-lunula.sh`
- Düzenle: `examples/hooks/README.md`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings`
- Düzenle: `App/Resources/Localizable.xcstrings`

- [x] **Adım 1:** `AgentApprovalBannerView` yaz: `pendingApprovals.first` varken `ExpandedView` üstünde kompakt, net ajan adı + komut özeti + yeşil **İzin Ver** / kırmızı **Reddet** düğmeleri (`.liquidGlass` / `.obsidian` uyumlu, ≥ 11 pt).
- [x] **Adım 2:** `CompositionRoot` içinde `AgentBridgeService` yaşam döngüsünü (`customActivities` özelliği açıkken başlat, kapatınca durdur) ve `resolveApproval` çağrısını `agentBridge.resolve(id:approved:)` + `aiUsageStore.resolveApproval(id:approved:)` ile bağla; onay geldiğinde adayı uyandır (`expand` / uyarı darbesi).
- [x] **Adım 3:** `examples/hooks/claude-code-lunula.sh` betiğini güncelle: `PermissionRequest` olayında `~/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json` varsa `curl` ile `http://127.0.0.1:<port>/v1/approval` çağır, `allow`/`deny` kararını Claude Code `hookSpecificOutput` JSON'u olarak stdout'a yaz; köprü kapalıysa eski `open -g lunula://` yoluna temizce düş.
- [x] **Adım 4:** `ActivitiesSettingsView.swift` içinde canlı köprü durumu (bağlı/kapalı + port bilgisi) göster. Faz 2 kapısını çalıştır: `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh`.

---

## Faz 3 — Raf Dosya Laboratuvarı v2 & Anında QR Kod (`v3.0-P3`)

### Görev 3.1: `ShelfConverter` v2 (Arka Plan Silme, PDF Birleştirme, Görsel/Video Sıkıştırma, M4A Ayırma) (`IslandServices`)

**Dosyalar:**
- Düzenle: `Packages/IslandServices/Sources/IslandServices/Shelf/ShelfConverter.swift`
- Oluştur: `Packages/IslandServices/Sources/IslandServices/Shelf/QRCodeGenerator.swift`
- Test: `Packages/IslandServices/Tests/IslandServicesTests/ShelfConverterV2Tests.swift`

**Arayüzler:**
- Üretir:
  - `ShelfConverter.removeBackground(at sourceURL: URL, in directory: URL) throws -> URL` (`VNGenerateForegroundInstanceMaskRequest` + `CIImage` + `CIFilter.blendWithMask()`, çıktı `-nobg.png`)
  - `ShelfConverter.mergePDFs(urls: [URL], in directory: URL) throws -> URL` (PDF sayfaları + görselleri `PDFPage` olarak birleştirir)
  - `ShelfConverter.compressImage(at sourceURL: URL, maxDimension: Int = 1600, quality: Double = 0.72, in directory: URL) throws -> URL` (`CGImageSourceCreateThumbnailAtIndex` + JPEG)
  - `ShelfConverter.compressVideo(at sourceURL: URL, in directory: URL) async throws -> URL` (`AVAssetExportSession`, `AVAssetExportPreset1280x720`, `.mp4`)
  - `ShelfConverter.extractAudio(at sourceURL: URL, in directory: URL) async throws -> URL` (`AVAssetExportSession`, `AVAssetExportPresetAppleM4A`, `.m4a`)
  - `QRCodeGenerator.makeImage(from text: String, dimension: CGFloat = 180) -> NSImage?` (`CIFilter.qrCodeGenerator()`, `nearestNeighbor` keskin ölçek)

- [x] **Adım 1:** `ShelfConverterV2Tests.swift` içine kırılan testler yaz:
  - `mergePDFsCombinesTwoPDFsAndImageIntoExpectedPageCount`
  - `compressImageDownscalesLargePNGAndShrinksFileSize`
  - `qrCodeGeneratorReturnsCrispImageForURLAndNilForEmpty`
- [x] **Adım 2:** `swift test --package-path Packages/IslandServices --filter ShelfConverterV2Tests` başarısız olduğunu gör.
- [x] **Adım 3:** `ShelfConverter.swift` ve `QRCodeGenerator.swift` uygulamalarını yaz (tüm `CIContext` / `AVAssetExportSession` işlemleri nonisolated, ana iş parçacığı dışında çağrılabilir).
- [x] **Adım 4:** Testleri çalıştır, yeşil doğrula.

### Görev 3.2: Raf Bağlam Menüsü & Pano/Raf QR Önizleme Popover'ı (`IslandFeatures` + `App`)

**Dosyalar:**
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Shelf/ShelfActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Shelf/ShelfPage.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolsActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolPopovers.swift`
- Düzenle: `App/Sources/CompositionRoot+Shelf.swift`
- Düzenle: `App/Sources/CompositionRoot+QuickTools.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings`

- [x] **Adım 1:** `ShelfActions` içine `removeBackground`, `compressImage`, `mergePDFs`, `compressVideo`, `extractAudio` kapanışlarını; `QuickToolsActions` içine `generateQRCode: @MainActor (String) -> NSImage?` kapanışını ekle.
- [x] **Adım 2:** `ShelfPage.swift` bağlam menüsüne yeni dönüştürme eylemlerini ekle (tümü `Task.detached` + `defer { stopAccessingSecurityScopedResource() }` ile `CompositionRoot+Shelf.swift`'te çalışır, bitince sonuç dosyayı rafa ekler + `.levelChange` haptik + hata olursa nazik uyarı gösterir).
- [x] **Adım 3:** `ClipboardPopoverView` içine her giriş için "QR" düğmesi ve açılır QR kartı (beyaz sessiz bölge çerçeveli, iPhone kamerayla anında okunabilir) ekle.
- [x] **Adım 4:** TR + EN dizgileri ekle, Faz 3 kapısını çalıştır: `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh`.

---

## Faz 4 — Cihaz İçi Sesli Dikte & Çevrimdışı Anlık Çeviri (`v3.0-P4`)

### Görev 4.1: `DictationService` (Cihaz İçi `SFSpeechRecognizer` + Canlı Ses Seviyesi) (`IslandCore` + `IslandServices`)

**Dosyalar:**
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Settings/IslandSettings.swift` (`QuickToolID`: `.dictate`, `.translate` ekle; `defaultEnabledOrder` 6 öğede kalır)
- Oluştur: `Packages/IslandServices/Sources/IslandServices/Audio/DictationService.swift`
- Düzenle: `project.yml` (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` ekle; `Scripts/bootstrap.sh` ile `App/Info.plist` yenile)
- Test: `Packages/IslandCore/Tests/IslandCoreTests/IslandSettingsTests.swift` (güncelle)
- Test: `Packages/IslandServices/Tests/IslandServicesTests/DictationServiceTests.swift` (yeni)

**Arayüzler:**
- Üretir:
  - `DictationState: Equatable, Sendable` (`.idle`, `.requestingPermission`, `.listening`, `.permissionDenied`, `.unavailable`, `.error(String)`)
  - `DictationService`:
    - `state: DictationState`, `transcript: String`, `audioLevel: Float` (`0...1`), `localeIdentifier: String` (`tr-TR` / `en-US`)
    - `startListening() async` (yalnız çağrılınca mikrofon + konuşma izni ister; `requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition`)
    - `stopListening()` (`AVAudioEngine.stop()`, `removeTap`, `endAudio()` garantili temizlik)
    - `clearTranscript()`

- [x] **Adım 1:** `DictationServiceTests.swift` yaz: `initialStateIsIdle`, `stopListeningWhenIdleIsSafeAndIdempotent`, `rmsNormalizationClampsToUnitRange`, `clearTranscriptResetsText`.
- [x] **Adım 2:** `DictationService.swift` uygulamasını yaz (Swift 6 strict concurrency, ses tamponu RMS hesabı ses thread'inde, `@MainActor` güncellemeleri throttled).
- [x] **Adım 3:** `project.yml` Info.plist anahtarlarını ekleyip `Scripts/bootstrap.sh` çalıştır.
- [x] **Adım 4:** `IslandCore` + `IslandServices` testlerini yeşil doğrula.

### Görev 4.2: Dikte Popover'ı + Çevrimdışı `Translation` Popover'ı + İzin Merkezi (`IslandFeatures` + `App`)

**Dosyalar:**
- Oluştur: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/DictationPopoverView.swift`
- Oluştur: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/TranslationPopoverView.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolsActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolPopovers.swift` (`ToolsGridPageView` + popover yönlendirmesi)
- Düzenle: `App/Sources/CompositionRoot.swift` + `App/Sources/CompositionRoot+QuickTools.swift` + `App/Sources/CompositionRoot+Settings.swift`
- Düzenle: `App/Sources/Settings/GeneralSettingsView.swift` (İzin Merkezi'ne `Speech Recognition` satırı ekle)
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings` + `App/Resources/Localizable.xcstrings`

- [x] **Adım 1:** `DictationPopoverView.swift`: canlı ses dalgası göstergesi, dil seçici (`TR` / `EN`), Başlat/Durdur düğmesi, canlı transkript kutusu ve tek tık **Kopyala** / **Nota Ekle** / **Mini AI'ya Gönder** düğmeleri; popover kapanınca (`.onDisappear`) `stopDictation()` otomatik tetiklenir.
- [x] **Adım 2:** `TranslationPopoverView.swift`: `#if canImport(Translation)` altında `TranslationSession.Configuration` + `.translationTask` ile %100 çevrimdışı anlık çeviri (TR ↔ EN ↔ DE ↔ FR ↔ ES ↔ JA), "Panodan Yapıştır", "Dilleri Değiştir", "Çeviriyi Kopyala" düğmeleri.
- [x] **Adım 3:** `CompositionRoot` bağlantısını kur; aktif dikte sırasında `CustomActivityController` üzerinden kompakt kanatta kırmızı dalga göstergesi (`waveform`) göster, durunca kapat.
- [x] **Adım 4:** Faz 4 kapısını çalıştır: `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh`.

---

## Faz 5 — Canlı Toplantı Modu, Çoklu Medya Seçici, CoreAudio Ana Ses & Disk Telemetrisi (`v3.0-P5`)

### Görev 5.1: CoreAudio Ana Sistem Sesi + Disk Kapasitesi + Çoklu Medya Kaynak Seçimi (`IslandServices`)

**Dosyalar:**
- Düzenle: `Packages/IslandServices/Sources/IslandServices/Audio/AudioDeviceService.swift`
- Düzenle: `Packages/IslandServices/Sources/IslandServices/System/SystemStatsService.swift`
- Düzenle: `Packages/IslandServices/Sources/IslandServices/NowPlaying/NowPlayingCoordinator.swift`
- Test: `Packages/IslandServices/Tests/IslandServicesTests/NowPlayingCoordinatorTests.swift` + `SystemStatsServiceTests.swift`

**Arayüzler:**
- Üretir:
  - `AudioDeviceService.systemOutputVolume: Float?` (`nil` = donanım ses kontrolü yok, ör. HDMI), `setSystemOutputVolume(_ value: Float)`
  - `SystemStatsSnapshot.diskFreeGB: Double`, `diskTotalGB: Double`, `diskUsedPercent: Int`
  - `NowPlayingCoordinator.availableSources: [MediaSourceID]`, `activeSourceID: MediaSourceID?`, `selectSource(_ id: MediaSourceID)`

- [x] **Adım 1:** `NowPlayingCoordinatorTests.swift` içine `selectSourceSwitchesBetweenMusicAndBrowserSnapshots` ve `SystemStatsServiceTests.swift` içine `refreshPopulatesDiskCapacity` kırılan testlerini ekle.
- [x] **Adım 2:** Testlerin kırıldığını doğrula.
- [x] **Adım 3:** `AudioDeviceService.swift` (`kAudioDevicePropertyVolumeScalar` okuma/yazma), `SystemStatsService.swift` (`URL.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey])`) ve `NowPlayingCoordinator.swift` (`availableSources` + `selectSource(_:)`) uygulamasını yaz.
- [x] **Adım 4:** `swift test --package-path Packages/IslandServices` yeşil doğrula.

### Görev 5.2: Canlı Toplantı/Çağrı Şeridi, Medya Kaynak Hapları, Sistem Ses Kaydırıcısı & Disk Barı (`IslandFeatures` + `App`)

**Dosyalar:**
- Oluştur: `Packages/IslandFeatures/Sources/IslandFeatures/Signals/ActiveCallStripView.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Root/ExpandedView.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Calendar/CalendarCompact.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Calendar/CalendarExpandedCard.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/NowPlaying/NowPlayingActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/NowPlaying/NowPlayingExpandedCard.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolsActions.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolPopovers.swift`
- Düzenle: `App/Sources/CompositionRoot.swift` + `App/Sources/CompositionRoot+QuickTools.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings`

- [x] **Adım 1:** `ActiveCallStripView.swift` oluştur: `CallActivityDetector.activeCallApp(...)` doluysa `ExpandedView` üstünde kompakt yeşil/kırmızı çağrı barı (uygulama adı + tek tık Mikrofon Sustur + Kamera Aynası kısayolu).
- [x] **Adım 2:** `CalendarExpandedCard.swift` içine toplantı linkini kopyalama + belirgin yeşil **Katıl** düğmesi ekle.
- [x] **Adım 3:** `NowPlayingExpandedCard.swift` içine `availableSources.count > 1` iken kaynak değiştirme hapları (Music / Spotify / Tarayıcı) ekle.
- [x] **Adım 4:** `AudioOutputPopoverView` içine **Sistem Sesi** kaydırıcısı (CoreAudio master volume); `SystemStatsPopoverView` içine **Disk** kullanım satırı ekle. Faz 5 kapısını çalıştır: `Scripts/lint.sh && Scripts/check-architecture.sh && Scripts/test-all.sh`.

---

## Faz 6 — Çalışma Profilleri, JSON Ayar Yedekleme & Zengin `lunula://` Sparkline Kartları (`v3.0-P6`)

### Görev 6.1: `WorkspaceProfile`, `SettingsBackup` ve Zengin `CustomActivityRequest` (`IslandCore`)

**Dosyalar:**
- Oluştur: `Packages/IslandCore/Sources/IslandCore/Settings/WorkspaceProfile.swift`
- Oluştur: `Packages/IslandCore/Sources/IslandCore/Settings/SettingsBackup.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Automation/IslandURLCommand.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Automation/IslandURLParser.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Model/Snapshots.swift`
- Düzenle: `Packages/IslandCore/Sources/IslandCore/Automation/CustomActivityController.swift`
- Test: `Packages/IslandCore/Tests/IslandCoreTests/WorkspaceProfileAndBackupTests.swift`
- Test: `Packages/IslandCore/Tests/IslandCoreTests/IslandURLParserTests.swift`

**Arayüzler:**
- Üretir:
  - `WorkspaceProfile: String, CaseIterable, Codable, Sendable` (`.balanced`, `.coding`, `.presenting`, `.focus`) + `apply(to: inout IslandSettings)`
  - `SettingsBackup: Codable, Equatable, Sendable` (`schemaVersion: Int`, `exportedAt: Date`, `settings: IslandSettings`) + `encode()` / `decode(_ data: Data) throws -> IslandSettings`
  - `CustomActivityRequest.badge: String?` (max 16 karakter) + `sparkline: [Double]?` (2...24 adet `0...1` değer, URL parametresi `badge=...&spark=0.2,0.5,0.9`)
  - `CustomActivitySnapshot.badge: String?`, `sparkline: [Double]?`

- [x] **Adım 1:** Kırılan testleri yaz:
  - `codingAndPresentingProfilesApplyExpectedToolsAndStyle`
  - `settingsBackupRoundTripsWithoutSecrets` & `settingsBackupRejectsUnsupportedSchemaVersion`
  - `urlParserParsesBadgeAndSparklineAndRejectsInvalidSparkValues`
- [x] **Adım 2:** `swift test --package-path Packages/IslandCore` çalıştırıp kırıldığını gör.
- [x] **Adım 3:** `WorkspaceProfile.swift`, `SettingsBackup.swift`, `IslandURLCommand.swift`, `IslandURLParser.swift`, `Snapshots.swift`, `CustomActivityController.swift` uygulamasını yaz.
- [x] **Adım 4:** `swift test --package-path Packages/IslandCore` yeşil doğrula.

### Görev 6.2: Profil Seçici, Ayar Dışa/İçe Aktarım UI ve Sparkline Kart Render'ı (`IslandFeatures` + `App`)

**Dosyalar:**
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Custom/CustomExpandedCard.swift` (mini vektör sparkline `Path` + metrik rozet)
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Custom/CustomCompact.swift` (varsa `badge` dar kanatta göster)
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Tools/QuickToolsActions.swift` + `QuickToolPopovers.swift` (`ToolsGridPageView` üstünde tek tık Profil hapları)
- Düzenle: `App/Sources/Settings/GeneralSettingsView.swift` (Profil seçici + JSON Ayar Dışa/İçe Aktar düğmeleri — `NSSavePanel` / `NSOpenPanel`)
- Düzenle: `App/Sources/CompositionRoot+QuickTools.swift` + `App/Sources/CompositionRoot+Settings.swift`
- Düzenle: `Packages/IslandFeatures/Sources/IslandFeatures/Resources/Localizable.xcstrings` + `App/Resources/Localizable.xcstrings`
- Düzenle: `docs/automation.md` (`badge`, `spark` ve loopback `agent-bridge.json` protokolünü belgele)

- [x] **Adım 1:** `CustomExpandedCard.swift` ve `CustomCompact.swift` içine sparkline vektör grafiği + rozet görünümünü ekle (`Reduce Motion` uyumlu, animasyonsuz temiz vektör çizim).
- [x] **Adım 2:** `ToolsGridPageView` ve `GeneralSettingsView` içine Profil seçici + JSON Dışa/İçe Aktar ekle.
- [x] **Adım 3:** `docs/automation.md` güncelle.
- [x] **Adım 4:** Final doğrulama kapısı:
  - `Scripts/lint.sh`
  - `Scripts/check-architecture.sh`
  - `Scripts/test-all.sh`
  - Release derleme (`xcodebuild -project Lunula.xcodeproj -scheme Lunula -configuration Release CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=YES build`) + `Scripts/check-entitlements.sh`
