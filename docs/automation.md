# Lunula otomasyonu

Lunula'ya terminalden, betiklerden, Kestirmeler'den ve AI ajan kancalarından canlı etkinlik gönderebilirsin. Temel `lunula://` URL'leri ve App Intents (Kestirmeler) **hiç ağ bağlantısı kullanmaz**; isteğe bağlı etkileşimli ajan onay köprüsü ise yalnız yerel `127.0.0.1` loopback adresinde (Bearer belirteçli) çalışır.

## Sınırlar

- Aynı anda en çok **3** özel etkinlik; dördüncüsü en eskisini çıkarır.
- Bir etkinlik en çok **8 saat** yaşar (`duration` daha kısaysa o kadar).
- **10 saniyede 10 istek**; fazlası sessizce düşürülür (Konsol'da `com.kutluhangul.lunula` / `url`).
- `id` ≤ 64 karakter (harf, rakam, `-`, `_`, `.`), `title` ≤ 80, `subtitle` ≤ 120 karakter.

## URL başvurusu

`open -g` uygulamayı öne getirmeden çalıştırır.

| Komut | Parametreler |
|---|---|
| `lunula://activity/show` | `id` (zorunlu), `title` (zorunlu), `subtitle`, `symbol` (SF Symbol adı; geçersizse `sparkle`), `accent` (hex, ör. `7C5CFF`), `progress` (0–1), `duration` (saniye), `badge` (≤16 karakter metrik rozeti, ör. `12%`), `spark` (virgülle ayrılmış 2–24 adet 0–1 değeri, mini kıvılcım grafik) |
| `lunula://activity/end` | `id` |
| `lunula://timer/start` | `minutes` (1–600) |
| `lunula://island/toggle` | — |
| `lunula://ai/usage` | `provider` (zorunlu), `tokens` (zorunlu, tam sayı), `cost` (USD), `limit` (0–100 yüzde) |
| `lunula://agent/approval` | `id` (zorunlu), `agent` (zorunlu), `command` (zorunlu) — kritik ada uyarısı ve İzin ver / Reddet düğmeleri açar |
| `lunula://agent/resolve` | `id` (zorunlu) — terminalde yanıtlanan onayı adadan temizler |

### Etkileşimli Loopback Köprüsü (`127.0.0.1`)

Özel Etkinlikler açıkken Lunula yalnızca `127.0.0.1` üzerinde rastgele bir port ve oturumluk 256-bit Bearer belirteci başlatır ve bunu `0600` izinleriyle `~/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json` dosyasına yazar.

- `POST /v1/approval`: Claude Code / Codex / Antigravity / Cursor / Copilot `PermissionRequest` kancaları için uzun beklemeli onay (`{"decision":"allow"|"deny"|"timeout"}`).
- `POST /v1/agent/state`: Canlı sağlayıcı (`claude`, `antigravity`, `codex`, `gemini`, `cursor`, `copilot`), durum (`thinking`, `toolUse`, `awaitingApproval`, `compacting`, `done`, `error`), proje, araç ve kaynak terminal bundle ID güncellemesi (çentik animasyonları ve aktif ajan şeridi için).
- `POST /v1/activity`: `badge` ve `sparkline` dahil canlı etkinlik güncellemesi (LaunchServices açmadan).
- `POST /v1/usage`: AI token/model/maliyet ve 5h/7d kota güncellemesi.
- `POST /mcp`: Dahili **Model Context Protocol (JSON-RPC 2.0)** sunucusu (`lunula_show_status`, `lunula_end_status`, `lunula_request_approval`, `lunula_start_timer`, `lunula_stage_file`, `lunula_get_clipboard_context`). Claude Code, Cursor veya Gemini CLI ile doğrudan bağlanmak için `examples/mcp/lunula-mcp.py` köprüsünü ve `examples/mcp/README.md` kurulum kılavuzunu kullan.

```bash
# Sunucu/CI canlı sparkline ve rozet kartı
open -g "lunula://activity/show?id=pulse&title=macmini-server&subtitle=Docker%206/6%20healthy&symbol=server.rack&accent=32D74B&badge=14%25&spark=0.12,0.18,0.15,0.22,0.14&duration=120"
```

Aynı `id` ile tekrar `show` göndermek etkinliği günceller (ör. ilerlemeyi artırır).

```bash
# Etkinlik göster, ilerlet, bitir
open -g "lunula://activity/show?id=build&title=Derleme&subtitle=Lunula%20%C2%B7%20Release&symbol=hammer&accent=7C5CFF&progress=0.3"
open -g "lunula://activity/show?id=build&title=Derleme&symbol=hammer&progress=0.8"
open -g "lunula://activity/end?id=build"

# 25 dakikalık zamanlayıcı
open -g "lunula://timer/start?minutes=25"

# Uzun bir komutun süresince adada göster
lunula_run() {
  open -g "lunula://activity/show?id=job&title=$(printf %s "$1" | jq -sRr @uri)&symbol=terminal"
  "$@"; local rc=$?
  open -g "lunula://activity/end?id=job"
  return $rc
}
```

## Claude Code kancası

`.claude/settings.json` (proje ya da kullanıcı düzeyinde):

```json
{
  "hooks": {
    "UserPromptSubmit": [
      { "hooks": [ { "type": "command", "command": "open -g 'lunula://activity/show?id=claude&title=Claude%20%C3%A7al%C4%B1%C5%9F%C4%B1yor&symbol=sparkles&accent=D97757'" } ] }
    ],
    "Stop": [
      { "hooks": [ { "type": "command", "command": "open -g 'lunula://activity/end?id=claude'" } ] }
    ]
  }
}
```

Claude bir isteği işlerken adada turuncu bir kıvılcım görünür; yanıt bitince kaybolur. Aynı kalıp `PreToolUse` ile belirli araçlar için de kullanılabilir. `examples/hooks/` altında **Claude Code**, **Codex**, **Gemini CLI**, **Cursor**, **Antigravity CLI** (`antigravity-lunula.sh`) ve **GitHub Copilot CLI** (`copilot-cli-lunula.sh`) için çift yönlü onay destekli hazır kanca betikleri bulunur.

## Kestirmeler (App Intents)

Kestirmeler uygulamasında "Lunula" altında:

| Eylem | Alanlar |
|---|---|
| Etkinlik göster | Kimlik, Başlık, Alt başlık, SF Sembolü, Vurgu (hex), İlerleme (0–1), Süre (saniye) |
| Etkinliği güncelle | Aynı alanlar; kimlik yoksa hata |
| Etkinliği bitir | Kimlik |
| Zamanlayıcı başlat | Dakika (1–600) |
| Adayı aç/kapat | — |

Tüm eylemler arka planda çalışır; Lunula öne gelmez. Siri ifadeleri: "Show activity in Lunula", "Start a timer in Lunula", "Toggle Lunula" (Türkçe karşılıkları da tanımlı).
