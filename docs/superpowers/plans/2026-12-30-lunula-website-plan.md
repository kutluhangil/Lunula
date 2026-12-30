# Lunula Web Sitesi (`lunula.kutluhangil.dev`) — Easel Card-Deck + Perde Canlı Deneme Planı

> Referans tasarım: `https://card-deck-gallery-portfolio-landing-page-v1.21st.app/` (Easel Showcase Template — birebir görsel dil, tipografi, renk/tema sistemi, scroll-koreografili 3B kart destesi, klasör geçişi, mozaik duvar ve 2B fizik topları).
> Canlı deneme kalıbı: `/Volumes/ProjectClaude/Perde/site/` ve `/Volumes/ProjectClaude/Burnrate/site/` (`1200×750` etkileşimli masaüstü sahnesi, bölüm çubuğu, oynat/duraklat ilerleme çizgisi, dock simgeleri ve anında elle deneme).
> Yayın hedefi: Ev sunucusu `macmini-server` üzerinde Docker (`nginx-unprivileged`, salt okunur, port açmaz) + Cloudflare Tunnel → **`https://lunula.kutluhangil.dev`** (`sunucu-yayin` skill'i).
> Dil: Tam **TR / EN** (varsayılan TR `/`, EN `/en/` veya anlık dil anahtarı, tüm metinler her iki dilde eksiksiz). İletişim adresi: `destek@kutluhangil.dev`.

---

## Teknoloji ve Klasör Yapısı (`site/`)

- **Stack:** React 19 + TypeScript + Vite + Tailwind CSS v4 (sıfır gereksiz ağır bağımlılık; referansın 60fps `requestAnimationFrame` scroll koreografisi ve 2B top fiziği saf TypeScript ile).
- **Konum:** `/Volumes/ProjectClaude/Lunula/site/` (kök dizin temiz kalır).
  - `site/src/styles/easel.css` — Referans sitenin birebir renk token'ları (`light` + `ea-dark`), sıkı başlık tipografisi, eğriler, hover mikro-etkileşimleri ve responsive kırılımlar.
  - `site/src/data/i18n.ts` — TR & EN tüm metinler, kart destesi içerikleri, canlı tur 8 bölümü, arşiv ve SSS/kurulum verileri.
  - `site/src/components/artwork/` — Referanstaki tüm kartların kırık görsel yerine yüksek kaliteli, gerçek Lunula ekran görüntüleri ve vektörel/HTML sahne görselleriyle (`docs/qa/shots/` + üretilmiş canlı SVG/Canvas kart sanatları) doldurulması.
  - `site/src/components/live-tour/` — Perde kalıbında etkileşimli **Lunula Canlı Deneme Ekranı**.
  - `site/deploy/` — `Dockerfile`, `nginx.conf` (CSP + `/health` + gzip), `compose.yaml` (`lunula-site` + `cloudflared`), `tunnel.env` (git dışı).
  - `Scripts/site-deploy.sh` — `npm run build` → Playwright E2E → `docker --context macmini compose up -d --build` → `https://lunula.kutluhangil.dev/health` doğrulaması.

---

## Faz Haritası (6 Faz)

- [x] **Faz 1 (`site-P1`) — Proje İskeleti, Easel CSS Sistemi, TR/EN Veri & Görsel Kart Varlıkları:**
  - `site/` altında React 19 + TypeScript + Vite + Tailwind v4 kurulumu.
  - Referans sitenin birebir `ea-*` stil mimarisi (`--bg`, `--ink`, `--card`, `--foot`, `ea-dark`, `cubic-bezier`, `ea-w` kelime-kelime bulanıklık açılışı, `prefers-reduced-motion` desteği).
  - `src/data/i18n.ts` içinde tüm Lunula v4.2 özelliklerini kapsayan TR/EN metin seti.
  - Kart destesi, bento, arşiv ve mozaik duvarı için sıfır kırık görsel: Lunula'nın gerçek ekran görüntüleri (`docs/qa/shots/`) + her kart için özel tasarlanmış yüksek çözünürlüklü Lunula arayüz kart görselleri (Now Playing, Burnrate AI Claude/Antigravity/Codex, Liquid Glass, Salla-Aç Pocket, Teleprompter, TOTP 2FA, Odak Sesleri, Pano, Takvim, Sistem Monitörü).

- [x] **Faz 2 (`site-P2`) — Header, Stage 1 (Hero + 3B Scroll Kart Destesi) & Kayan Entegrasyon Şeridi:**
  - Referansın birebir üst çubuğu (`ea-nav`): Lunula hilal logosu, 6 gezinti bağlantısı, TR/EN dil geçişi, GitHub ve Aydınlık/Karanlık tema düğmesi.
  - **Stage 1 (`3.4×vh`):** Açılışta sıçrayarak yelpazelenen 9 kartlı 3B deste (`ea-deck`), kaydırdıkça sahneye yayılma (`sf` → `ua` → `ec` matematiği), yüzen rozet etiketleri (`@claude`, `@antigravity`, `@codex`, `@sandbox`) ve soldan açılan ikinci manifesto sahnesi (`ea-show`).
  - **Bölüm 3 (`ea-trust`):** Sürekli akan entegrasyon & AI ajan şeridi (Claude Code, Antigravity, Codex, Gemini CLI, Cursor, Copilot CLI, Apple Music, Spotify, Apple Intelligence, Ollama, EventKit, Open-Meteo).

- [x] **Faz 3 (`site-P3`) — Perde Kalıbında Etkileşimli Lunula Canlı Deneme Ekranı (Live Tour):**
  - Referanstaki `ea-gate` (büyük yuvarlatılmış vitrin kartı) konumunda, tam etkileşimli **macOS 26 Masaüstü + Canlı Lunula Çentik Simülatörü**:
    - Gerçekçi macOS menü çubuğu + duvar kâğıdı + fiziksel **MacBook Çentiği / Hap Modu** geçişi.
    - **Görsel Stil (`Lunula` / `Alcove` / `Boring`)** ve **Yüzey (`Obsidyen` / `Liquid Glass`)** canlı anahtarları.
    - Fareyle çentiğin üzerine gelince su damlası gerilmesi + **Kompakt → Peek → Genişletilmiş (`Ana Sayfa` / `Raf` / `Araçlar`)** geçişi.
    - **Perde tarzı tur kontrolleri:** 8 bölümlü otomatik oynatıcı (Önceki / Oynat-Duraklat / Sonraki, canlı ilerleme çizgisi, altta 8 ikonlu Dock; kullanıcı tıklayınca otomatik akış durup tam kontrol kullanıcıya geçer):
      1. *Müzik & Sıradaki* (8-bant canlı spektrum, 2 parmak şarkı değiştirme, oynat/duraklat, ses kaydırıcısı)
      2. *Burnrate AI & Ajan Animasyonları* (Claude / Antigravity / Codex Marka Vektör & Piksel Maskot geçişi, USD/TRY/EUR API karşılığı, 5h/7d kota çubukları, canlı `İzin Ver / Reddet` onay banner'ı, kopuk metaball baloncuk)
      3. *Salla-Aç Pocket & 5-Cep Raf* (Etkileşimli dosya bırakma / Arka Plan Sil / Sıkıştır / OCR / AirDrop simülasyonu)
      4. *Ses Takipli Teleprompter* (Canlı altın kelime vurgulu akan metin)
      5. *Odak Zamanlayıcı & Ortam Sesi* (Pomodoro geri sayım, haptik dakika tekerleği, ortam sesi düğmeleri)
      6. *Kategorili Pano & Hızlı Notlar* (Filtre çipleri, 2FA kodu, JSON/HEX dönüşüm, satır içi not ekleme)
      7. *Touch ID TOTP 2FA & Mini AI* (30 sn canlı dairesel kod sayacı + Apple Intelligence akış önizlemesi)
      8. *Sandbox & %0.00 Boşta CPU* (Özel API'siz mimari ve 60 sn performans rozeti)

- [x] **Faz 4 (`site-P4`) — Stage 2 (Klasör/Sekme + Doodles), Çift Şerit, Asimetrik Bento & Arşiv Rayı:**
  - **Stage 2 (`3.8×vh`):** Kelime-kelime parlayan manifesto (`ea-whether` + gömülü çip görselleri), kaydırınca açılan iki sekmeli klasör (`Obsidyen` / `Liquid Glass` — `ea-folder`) içine yerleşen 6 kart, solda `ea-vision` ve yüzen çizgi ikonlar (`ea-doodles`).
  - **Çift Şerit (`ea-bands`):** Scroll ile zıt yönlere kayan 2 sıra yuvarlak ikon/kart şeridi.
  - **Bento (`ea-story`):** 4 asimetrik vitrin kartı (3'lü hover'da açılan kart yığını `ea-pile`, iki geniş görsel kart, siyah cihaz/çerçeve kartı `ea-phone`).
  - **Arşiv Rayı (`ea-market`):** Önceki/Sonraki oklarıyla ve ilerleme çizgisiyle kayan 8 modül kartı.

- [x] **Faz 5 (`site-P5`) — Stage 3 (15 Kartlı Mozaik Duvar), 3'lü Yelpaze Kurulum Kartları, 2B Fizik Topları & Footer:**
  - **Stage 3 (`3×vh`):** Tam ekrandan merkezdeki canlı turuncu vitrin kartına küçülen animasyon + etrafında açılan 14 kartlık mozaik duvarı + etkileşimli **Beğen (Like)** düğmesi.
  - **3'lü Yelpaze Kartlar (`ea-price`):** Referanstaki 3 eğik yelpaze kart → **Doğrudan DMG ($0)**, **Homebrew Cask (Popüler · $0)** ve **Kaynak Kod / MIT ($0)** tek tık kopyala komutuyla.
  - **Lime Şerit + 2B Fizik Motoru (`ea-lime` + `ea-balls`):** Dev `LNL` filigranı, kayan bant ve fareyle çarpınca fırlayıp zıplayan Lunula özellik ikon topları.
  - **İki Büyük Kapanış Kartı (`ea-duo`) + Footer (`ea-foot`):** Magenta GitHub kartı + beyaz Sürüm Günlüğü/Kancalar kartı + `destek@kutluhangil.dev` içeren 4 sütunlu footer.

- [x] **Faz 6 (`site-P6`) — Playwright E2E, Görsel Denetim, Cloudflare Tunnel (`lunula.kutluhangil.dev`) & Deploy:**
  - Masaüstü (`1440×900`) ve mobil (`390×844`) Playwright E2E testleri (0 konsol hatası, 0 kırık görsel, tema değişimi, dil değişimi, canlı tur etkileşimi, fizik topları, tüm bölümler görünür).
  - `site/deploy/{Dockerfile,nginx.conf,compose.yaml}` ve `Scripts/site-deploy.sh` kurulumu.
  - Mac'te `cloudflared tunnel create lunula` + `cloudflared tunnel route dns lunula lunula.kutluhangil.dev` + git dışı `site/deploy/tunnel.env` (sıfır sır sızıntısı).
  - `docker --context macmini compose -f site/deploy/compose.yaml up -d --build` ile sunucuya yayın, `https://lunula.kutluhangil.dev/health` `200 OK` doğrulaması, `~/.config/agents/macmini-server-envanter.md` ve `README.md` güncellemesi, commit + push.
