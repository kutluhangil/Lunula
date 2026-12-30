# Performans günlüğü

Bütçe (spec §8): boşta < %0.1 CPU ve < 1 uyanma/sn · müzik çalarken < %1 CPU · bellek < 120 MB.
Ölçüm: `Scripts/perf/measure-idle.sh --seconds 60 --assert-idle` (Release derlemesi, açıldıktan 10 sn sonra).

| Tarih | Derleme | Cihaz | macOS | Sonuç | Not |
|---|---|---|---|---|---|
| 2026-10-29 | Release, Faz 3 (motor) | Mac mini (Mac18,5), çentiksiz 1280×720 → hap modu | 27.0.1 | `cpu_median=0.0 idlew_median=0 mem=40M` · exit 0 | Ada kapalı, etkinlik yok; Sapphire.app aynı anda açıktı |
| 2026-10-29 | Release, Faz 3 son inceleme düzeltmeleri | Mac mini (Mac18,5), hap modu | 27.0.1 | `cpu_median=0.00 idlew_median=0 mem=42M` · exit 0 | 2 panel (ada + sıcak bölge) |
| 2026-10-29 | Release, Faz 4 (zamanlayıcı çalışırken) | Mac mini (Mac18,5), hap modu | 27.0.1 | `cpu_median=0.30 idlew_median=0 mem=44M` (30 sn) | Bütçe: müzik/zamanlayıcıda < %1 · geri sayım `Text(timerInterval:)` |
| 2026-10-29 | Release, Faz 5 (Şimdi Çalıyor kayıtlı, Music kapalı) | Mac mini (Mac18,5), hap modu | 27.0.1 | `cpu_median=0.00 idlew_median=0 mem=42M` · exit 0 | Music başlatılmadı (betik gönderilmedi) |
| 2026-10-29 | Release, Faz 6 (takvim + hava kayıtlı) | Mac mini (Mac18,5), hap modu | 27.0.1 | `cpu_median=0.00 idlew_median=0 mem=43M` · exit 0 | Takvim/konum izni verilmedi (istem yok) |
| 2026-10-29 | Release, Faz 7 (raf, pil, indirme, kamera/mik. açık) | Mac mini (Mac18,5), hap modu | 27.0.1 | `cpu_median=0.00 idlew_median=0 mem=43M` (İndirmeler kapalı) | Pil yok (masaüstü); global sürükleme izleyicisi kurulu |
| 2026-11-05 | Release, Faz 9 + Dalga 1–4 tüm ada araçları | Mac mini (Mac18,5), hap modu | 27.2 | `cpu_median=0.00 idlew_median=0 mem=46M` · exit 0 | Tüm yeni servisler (KeepAwake, Audio, Pasteboard, CapsLock/⌥×2, ExternalDrives, CallDetector, Lyrics, Stocks, AIUsage) kayıtlı; sıfır arka plan yoklaması doğrulandı |
| 2026-12-25 | Release, v3.0 + denetim düzeltmeleri (tüm araçlar + loopback köprü) | Mac mini (Mac18,5), hap modu | 27.3 | `cpu_median=0.00 idlew_median=0 mem=37M` · exit 0 | 60 sn `--assert-idle`; `AgentBridgeService` (`127.0.0.1`), `Liquid Glass`, `DropletPhysics`, `Dictation`/`Translation`, `Shelf Lab v2` kayıtlı halde sıfır uyanma |
| 2026-12-26 | Release, v4.0 Faz 1–6 (FoundationModels, MCP, Oto-Profil, Göz Dinlendirme, Ambient Audio, 5-Cep Sepet, TOTP, AppIntents) | Mac mini (Mac18,5), hap modu | 27.3 (26C62) | `cpu_median=0.00 idlew_median=0 mem=208M` · exit 0 | 60 sn `--assert-idle`; CPU %0.00, 0 uyanma. `heap`/`malloc_history` doğrulaması: ~178 MB'ı `AGXMetalG18G` sistem Metal ikili arşiv önbelleği (`_MTLBinaryArchive`), Lunula uygulama belleği ~33 MB |
| 2026-12-30 | Release, v4.1 Faz 1–5 (Salla-Aç Cep, 2-Parmak Şarkı Kaydırma, Sıradaki Müzik, Ses Takipli Teleprompter, Pano Filtreleri, Çok Satırlı Notlar, Sayaç Tekrarı, Ajan Gizlilik Modu & Kancalar) | Mac mini (Mac18,5), hap modu | 27.3 (26C62) | `cpu_median=0.00 idlew_median=0 mem=39M` · exit 0 | 60 sn `--assert-idle`; tüm v4.1 izleyicileri (`DragShakeDetector`, yatay kaydırma, ön plan oynatıcı gizleme, ajan geçmişi) kayıtlı halde CPU %0.00, 0 uyanma, 39 MB bellek |
| 2026-12-30 | Release, v4.2 Faz 1–5 (Burnrate AI Command Center, Sağlayıcı Çentik Animasyonları, kqueue Log Okuyucu, Tarayıcı Hız & Elastik Fizik) | Mac mini (Mac18,5), hap modu | 27.3 (26C62) | `cpu_median=0.00 idlew_median=0 mem=203M` · exit 0 | 60 sn `--assert-idle`; sıfır Swift 6 uyarısı, `AgentLogWatcherService` + `AgentNotchAvatarView` kayıtlı halde CPU %0.00, 0 uyanma (~170 MB sistem `AGXMetalG18G` Metal arşiv önbelleği) |

Instruments: `com.kutluhangul.lunula` › Points of Interest — `syncWindows` aralığı, `phase` ve `url` olayları (T9.5). Bütçe ölçümleri (müzik çalarken, peek/expanded geçişleri, 120 Hz) çentikli MacBook'ta yapılacak.
