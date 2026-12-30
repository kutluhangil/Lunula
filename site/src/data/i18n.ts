export type Lang = "tr" | "en"

export interface TourChapter {
  id:
    | "music"
    | "burnrate"
    | "pocket"
    | "teleprompter"
    | "timer"
    | "clipboard"
    | "totp"
    | "sandbox"
  name: string
  line: string
  duration: number
  shellBg: string
}

export interface SiteCopy {
  nav: {
    links: { label: string; href: string; dot?: boolean }[]
    themeLight: string
    themeDark: string
    langSwitch: string
    githubLabel: string
  }
  hero: {
    line1: string
    line2: string
    sub: string
    primaryCta: string
    secondaryCta: string
    tags: [string, string, string, string]
  }
  show: {
    eyebrow: string
    line1: string
    accentLine: string
    line3: string
    body: string
    primaryCta: string
    secondaryCta: string
  }
  gate: {
    eyebrow: string
    line1: string
    line2: string
    tag: string
    tryHint: string
    play: string
    pause: string
    prev: string
    next: string
    of: string
    notchMode: string
    pillMode: string
    styleLabel: string
    materialLabel: string
    obsidian: string
    glass: string
    chapters: TourChapter[]
  }
  trust: {
    headingLead: string
    headingAccent: string
    sub: string
    items: string[]
  }
  vision: {
    whetherA: string
    whetherB: string
    whetherMint: string
    whetherMid: string
    whetherBrand: string
    whetherC: string
    whetherEnd: string
    folderTop: string
    folderAction: string
    folderBottom: string
    infoTitle1: string
    infoTitle2: string
    infoBadge: string
    infoBody: string
    heading1: string
    heading2: string
    sub: string
    cta: string
    tags: [string, string, string]
  }
  bands: {
    heading1: string
    heading2: string
    sub: string
  }
  story: {
    eyebrowLead: string
    eyebrowAccent: string
    heading1: string
    heading2: string
    cards: {
      playLabel: string
      c1Title: string
      c1Body: string
      c1Cta: string
      c2Title: string
      c2Body: string
      c2Cta: string
      c3Title: string
      c3Body: string
      c3Cta: string
      phoneKicker: string
      phoneTop: string
      phoneBold: string
      phoneSub: string
      phoneFoot: string
    }
  }
  archive: {
    eyebrowLead: string
    eyebrowAccent: string
    heading1: string
    heading2: string
    sub: string
    viewAll: string
    prev: string
    next: string
    items: { id: string; title: string }[]
  }
  mosaic: {
    eyebrowLead: string
    eyebrowAccent: string
    heading1: string
    heading2: string
    sub: string
    like: string
    liked: string
    byTitle: string
    bySub: string
  }
  install: {
    heading: string
    sub: string
    copied: string
    dmg: {
      badge: string
      title: string
      meta: string
      downloadCta: string
      downloadUrl: string
      shaLabel: string
      sha256: string
      copySha: string
      copyCmd: string
      quarantineCmd: string
      stepsTitle: string
      steps: [string, string, string]
      masNote: string
    }
    cards: [
      { label: string; badge?: string; price: string; unit: string; sub: string; cmd: string },
      { label: string; badge: string; price: string; unit: string; sub: string; cmd: string },
      { label: string; badge?: string; price: string; unit: string; sub: string; cmd: string },
    ]
  }
  lime: {
    watermark: string
    marqueeLead: string
    marqueeMid: string
    marqueeEnd: string
    dragHint: string
  }
  duo: {
    leftTitle1: string
    leftTitle2: string
    leftBody: string
    leftCta: string
    rightTitle1: string
    rightTitle2: string
    rightBody: string
    rightCta: string
  }
  footer: {
    headline: string
    desc: string
    col1: { label: string; href: string; badge?: "new" | "soon" }[]
    col2: { label: string; href: string; badge?: "new" | "soon" }[]
    col3: { label: string; href: string; badge?: "new" | "soon" }[]
    copyright: string
  }
}

export const COPY: Record<Lang, SiteCopy> = {
  tr: {
    nav: {
      links: [
        { label: "Canlı Deneme", href: "#canli-tur" },
        { label: "Özellikler", href: "#hikaye", dot: true },
        { label: "AI & Burnrate", href: "#vizyon" },
        { label: "Kurulum", href: "#kurulum" },
        { label: "Arşiv", href: "#arsiv" },
        { label: "İletişim", href: "mailto:destek@kutluhangil.dev" },
      ],
      themeLight: "Aydınlık tema",
      themeDark: "Karanlık tema",
      langSwitch: "EN",
      githubLabel: "GitHub deposunu aç",
    },
    hero: {
      line1: "Çentiğinizde yaşayan",
      line2: "küçük ay.",
      sub: "App Sandbox açık, sıfır özel API, boştayken %0.00 CPU. Müzik, Burnrate AI ajan animasyonları, 5-cep raf ve teleprompter tek adada.",
      primaryCta: "Canlı Dene",
      secondaryCta: "Ücretsiz İndir",
      tags: ["@claude", "@antigravity", "@codex", "@sandbox"],
    },
    show: {
      eyebrow: "MACOS 15 SEQUOIA + 26 TAHOE · SWIFT 6",
      line1: "Hız, gizlilik,",
      accentLine: "& AI ajanları",
      line3: "tek çentikte.",
      body: "Özel API olmadan, arka plan yoklaması olmadan; MacBook çentiğini ve harici ekranları yaşayan bir kontrol merkezine çevirir.",
      primaryCta: "Canlı Denemeyi Aç",
      secondaryCta: "Nasıl çalışır?",
    },
    gate: {
      eyebrow: "CANLI UYGULAMA DENEMESİ · LUNULA v4.4",
      line1: "İndirmeden önce",
      line2: "çentiği dene.",
      tag: "@lunula",
      tryHint: "Üstteki çentiğe dokun, stil ve yüzeyi değiştir veya bölümleri gez.",
      play: "Turu oynat",
      pause: "Turu duraklat",
      prev: "Önceki bölüm",
      next: "Sonraki bölüm",
      of: "/",
      notchMode: "MacBook Çentiği",
      pillMode: "Hap Modu",
      styleLabel: "Stil",
      materialLabel: "Yüzey",
      obsidian: "Obsidyen",
      glass: "Liquid Glass",
      chapters: [
        {
          id: "music",
          name: "Şimdi Çalıyor, ±15sn & Spektrum",
          line: "İki parmak yatay kaydırmayla şarkı değiştir, Podcast ±15 sn moduna geç, 8-bant canlı spektrum ve Apple Music Sıradaki listesini gör.",
          duration: 6200,
          shellBg: "#ee6a4b",
        },
        {
          id: "burnrate",
          name: "Burnrate AI, Soru/Plan Onayı & Kota Uyarıları",
          line: "Claude, Antigravity, Codex, Mistral ve Grok için canlı animasyonlar, %80/%95/Reset kota uyarıları, çentikten tıklanabilir soru/plan onayı, Retro 8-Bit ses ve SSH uzaktan köprü.",
          duration: 7200,
          shellBg: "#25211e",
        },
        {
          id: "pocket",
          name: "Salla-Aç Pocket & 5-Cep Raf",
          line: "Dosya sürüklerken imleci salla: Raf, AirDrop, Vision Arka Plan Sil, Sıkıştır ve OCR cepleri anında açılır.",
          duration: 6400,
          shellBg: "#2f5bff",
        },
        {
          id: "teleprompter",
          name: "Ses Takipli Teleprompter",
          line: "Konuştukça kelimeleri altın vurguyla takip eden kamera-altı akıllı prompter ve çoklu senaryo kitaplığı.",
          duration: 6400,
          shellBg: "#1b2838",
        },
        {
          id: "timer",
          name: "Odak Zamanlayıcı & Ortam Sesi",
          line: "Haptik dakika tekerleği, 7 günlük seri grafiği ve 0 KB prosedürel AVAudioEngine yağmur / kahve gürültüsü.",
          duration: 6200,
          shellBg: "#9b2c1f",
        },
        {
          id: "clipboard",
          name: "Temiz Link Pano, QR Tarama & ⌘K Çevirici",
          line: "UTM temizleyici, düz metin kopyalama, 1-tık AI düzeltme, Vision QR tarama ve ⌘K içinde anlık birim/döviz + emoji arama.",
          duration: 6200,
          shellBg: "#16382b",
        },
        {
          id: "totp",
          name: "Touch ID 2FA & Apple Intelligence",
          line: "Anahtarsız cihaz içi FoundationModels Mini AI ve yalnız Keychain'de saklanan yerel CryptoKit TOTP kodları.",
          duration: 6400,
          shellBg: "#2e1f47",
        },
        {
          id: "sandbox",
          name: "macOS 15+, Harici Ekran, RSS & SDK'lar",
          line: "Sıfır özel API, %0.00 boşta CPU, özelleştirilebilir Ana Sayfa kartları, harici ekran saat/kota halkası, talep üzerine HTTPS RSS akışı, lunula-js ve LunulaKit SDK.",
          duration: 6000,
          shellBg: "#141416",
        },
      ],
    },
    trust: {
      headingLead: "Kullandığın araçlarla",
      headingAccent: "doğrudan konuşur.",
      sub: "Tek satır loopback köprü veya kqueue log izleyiciyle tüm AI ajanları, medya oynatıcılar ve macOS servisleri çentikte.",
      items: [
        "Claude Code",
        "Antigravity",
        "OpenAI Codex",
        "Gemini CLI",
        "Cursor",
        "Copilot CLI",
        "Apple Music",
        "Spotify",
        "Apple Intelligence",
        "Ollama",
        "EventKit",
        "Open-Meteo",
      ],
    },
    vision: {
      whetherA: "Kod yazarken",
      whetherB: "dosya ve müziği",
      whetherMint: "akışkan",
      whetherMid: "bir adada topla.",
      whetherBrand: "limitlerini izle,",
      whetherC: "Sıfır özel API,",
      whetherEnd: "sıfır gürültü.",
      folderTop: "Liquid Glass",
      folderAction: "v4.4 Canlı",
      folderBottom: "Obsidyen #000",
      infoTitle1: "Tasarım ve",
      infoTitle2: "Sandbox Birlikte",
      infoBadge: "Sürüm 4.4 · macOS 15+",
      infoBody: "App Sandbox ilk commit'ten beri açık. Boşta %0.00 CPU, 0 uyanma, lunula-js & LunulaKit SDK ve tek bağımlılık.",
      heading1: "macOS için",
      heading2: "yerli ve akışkan vizyon.",
      sub: "Su damlası fiziği, Obsidyen ve macOS 26 Liquid Glass çift yüzeyi, 3 görsel stil (Lunula, Alcove, Boring) ve her ekran için ayrı pencere.",
      cta: "Özelliklere bak",
      tags: ["@burnrate", "@mcp", "@liquidglass"],
    },
    bands: {
      heading1: "Tüm iş akışın",
      heading2: "çentiğin etrafında",
      sub: "Müzik, AI ajan onayları, dosya dönüştürme, 2FA ve takvim tek bir sakin yüzeyde birleşir.",
    },
    story: {
      eyebrowLead: "HER MODÜL",
      eyebrowAccent: "BİR HİKÂYE",
      heading1: "Tek çentikte",
      heading2: "tam kontrol",
      cards: {
        playLabel: "Canlı Köprü · 127.0.0.1",
        c1Title: "01 — Burnrate AI & Ajan Onayları",
        c1Body: "Claude, Antigravity ve Codex çalışırken canlı Marka Vektör animasyonları, USD/TRY/EUR API karşılığı, 5h/7d kota çubukları ve ⌘↩/⌘⌫ ile çentikten onay.",
        c1Cta: "Canlı dene",
        c2Title: "03 — Salla-Aç Pocket & Dosya Laboratuvarı",
        c2Body: "Dosya sürüklerken imleci salla: Vision arka plan silme, PDF birleştirme, 720p video/görsel sıkıştırma, M4A ses ayırma, OCR ve AirDrop tek bırakışta.",
        c2Cta: "Pocket'ı gör",
        c3Title: "02 — Liquid Glass, Alcove & Boring",
        c3Body: "Saf #000000 Obsidyen ya da macOS 26 Liquid Glass seç; su damlası fiziği ve kopuk metaball baloncuklarla masaüstünle doğal bütünleşsin.",
        c3Cta: "Stilleri dene",
        phoneKicker: "04 · GİZLİLİK & SES",
        phoneTop: "Kamera altında göz teması",
        phoneBold: "Ses Takipli Teleprompter",
        phoneSub: "ve Touch ID korumalı yerel TOTP 2FA",
        phoneFoot: "Cihaz içi Speech · sıfır bulut",
      },
    },
    archive: {
      eyebrowLead: "DAHA YAKINDAN",
      eyebrowAccent: "KEŞFET",
      heading1: "Modül",
      heading2: "Arşivi",
      sub: "v1.0'dan v4.4'e kadar tek bir hafif Swift uygulamasında toplanan tüm çentik araçları.",
      viewAll: "Canlı Tur",
      prev: "Önceki modül",
      next: "Sonraki modül",
      items: [
        { id: "ai-burn", title: "Burnrate AI & Limitler" },
        { id: "music", title: "Şimdi Çalıyor & Spektrum" },
        { id: "pocket", title: "5-Cep Salla-Aç Pocket" },
        { id: "teleprompter", title: "Ses Takipli Teleprompter" },
        { id: "totp", title: "Touch ID TOTP 2FA" },
        { id: "ambient", title: "0 KB Odak Sesleri" },
        { id: "clipboard", title: "Kategorili Pano & QR" },
        { id: "mcp", title: "Dahili MCP Sunucusu" },
      ],
    },
    mosaic: {
      eyebrowLead: "ÖNE ÇIKAN",
      eyebrowAccent: "SÜRÜM v4.4",
      heading1: "Lunula v4.4,",
      heading2: "yakından.",
      sub: "macOS 15+ desteği, etkileşimli AI soru/plan onayı, %80/%95 kota uyarıları, özelleştirilebilir ana kartlar, harici ekran saat/kota halkası, RSS akışı ve SDK'lar.",
      like: "Beğen",
      liked: "Beğenildi",
      byTitle: "Lunula v4.4",
      bySub: "Kutluhan Gül · MIT Açık Kaynak",
    },
    install: {
      heading: "Ücretsiz & Açık Kaynak",
      sub: "Abonelik yok, reklam yok, telemetri yok. Doğrudan DMG indir, Homebrew ile kur ya da Swift 6 ile kendin derle.",
      copied: "Panoya kopyalandı",
      dmg: {
        badge: "v4.4.0 · Doğrudan DMG Paketi",
        title: "Lunula-4.4.0.dmg",
        meta: "16.2 MB · macOS 15 Sequoia + 26 Tahoe · Apple Silicon · App Sandbox + Hardened Runtime",
        downloadCta: "Lunula-4.4.0.dmg İndir",
        downloadUrl: "https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg",
        shaLabel: "SHA-256",
        sha256: "f22c11bc83016c017f211b45e5a96fe8d1543ac0a40444278826ab727637627d",
        copySha: "SHA-256 Kopyala",
        copyCmd: "Komutu Kopyala",
        quarantineCmd: "xattr -cr /Applications/Lunula.app",
        stepsTitle: "3 Adımda Kurulum",
        steps: [
          "Lunula-4.4.0.dmg dosyasını açıp Lunula.app simgesini Applications (Uygulamalar) klasörüne sürükleyin.",
          "Mac App Store yayını öncesi ad-hoc imzalı DMG için ilk açılışta Terminal’de aşağıdaki komutu bir kez çalıştırın:",
          "Lunula’yı açın — başlangıçta hiçbir sistem izni istemez; yalnızca etkinleştirdiğiniz araçlar izin sorar.",
        ],
        masNote: "Mac App Store sürümü hazırlıkları tamamlandı (temporary-exception’sız saf Sandbox arşivi); yakında App Store’da.",
      },
      cards: [
        {
          label: "Doğrudan DMG",
          price: "0",
          unit: "16.2 MB",
          sub: "Lunula-4.4.0.dmg · macOS 15+",
          cmd: "https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg",
        },
        {
          label: "Homebrew Cask",
          badge: "Önerilen",
          price: "0",
          unit: "brew",
          sub: "Tek komutla kur ve güncelle",
          cmd: "brew install --cask ./Casks/lunula.rb",
        },
        {
          label: "Kaynak Kod",
          price: "0",
          unit: "Swift 6",
          sub: "XcodeGen + 500+ test yeşil",
          cmd: "git clone https://github.com/kutluhangil/Lunula.git && cd Lunula && ./Scripts/bootstrap.sh",
        },
      ],
    },
    lime: {
      watermark: "LNL",
      marqueeLead: "Çentikte yaşayan her araç",
      marqueeMid: "boşta %0.00 CPU",
      marqueeEnd: "ile sessizce bekler · ",
      dragHint: "Fareni topların üstünden geçir",
    },
    duo: {
      leftTitle1: "GitHub'da",
      leftTitle2: "açık kaynak",
      leftBody: "4 yerel Swift paketi, mimari bekçisi, 476+ otomatik test ve ilk commit'ten beri açık App Sandbox.",
      leftCta: "Depoyu İncele",
      rightTitle1: "AI Kancaları",
      rightTitle2: "& MCP Rehberi",
      rightBody: "Claude Code, Antigravity, Codex, Gemini CLI, Cursor ve Copilot CLI için hazır tek-tık kanca betikleri.",
      rightCta: "Kancaları Gör",
    },
    footer: {
      headline: "Çentiğiniz, kontrolünüzde.",
      desc: "Lunula, macOS 15 Sequoia ve macOS 26 Tahoe için App Sandbox'lı ve ücretsiz olarak geliştirilen yerel çentik adasıdır. Sorularınız için:",
      col1: [
        { label: "Canlı Deneme", href: "#canli-tur", badge: "new" },
        { label: "Özellikler", href: "#hikaye" },
        { label: "AI & Burnrate", href: "#vizyon" },
        { label: "Modül Arşivi", href: "#arsiv" },
        { label: "Kurulum", href: "#kurulum" },
      ],
      col2: [
        { label: "GitHub Deposu", href: "https://github.com/kutluhangil/Lunula" },
        { label: "Otomasyon & MCP", href: "https://github.com/kutluhangil/Lunula/blob/main/docs/automation.md", badge: "new" },
        { label: "Burnrate Kardeş App", href: "https://burnrate.kutluhangil.dev" },
        { label: "Mac App Store", href: "#kurulum", badge: "soon" },
      ],
      col3: [
        { label: "Gizlilik Politikası", href: "/privacy/" },
        { label: "MIT Lisansı", href: "https://github.com/kutluhangil/Lunula/blob/main/LICENSE" },
        { label: "Sürüm Günlüğü", href: "https://github.com/kutluhangil/Lunula/blob/main/CHANGELOG.md" },
        { label: "Destek", href: "mailto:destek@kutluhangil.dev" },
      ],
      copyright: "© 2026 Kutluhan Gül · MIT Lisansı · macOS 15+",
    },
  },
  en: {
    nav: {
      links: [
        { label: "Live Demo", href: "#canli-tur" },
        { label: "Features", href: "#hikaye", dot: true },
        { label: "AI & Burnrate", href: "#vizyon" },
        { label: "Install", href: "#kurulum" },
        { label: "Archive", href: "#arsiv" },
        { label: "Contact", href: "mailto:destek@kutluhangil.dev" },
      ],
      themeLight: "Light theme",
      themeDark: "Dark theme",
      langSwitch: "TR",
      githubLabel: "Open GitHub repository",
    },
    hero: {
      line1: "The little moon",
      line2: "beside your notch.",
      sub: "App Sandbox on from day one, zero private APIs, 0.00% idle CPU. Music, Burnrate AI agent animations, 5-pocket shelf and teleprompter in one island.",
      primaryCta: "Try Live Demo",
      secondaryCta: "Download Free",
      tags: ["@claude", "@antigravity", "@codex", "@sandbox"],
    },
    show: {
      eyebrow: "MACOS 15 SEQUOIA + 26 TAHOE · SWIFT 6",
      line1: "Speed, privacy,",
      accentLine: "& AI agents",
      line3: "in one notch.",
      body: "No private APIs, no background polling — turns your MacBook notch and external displays into a living command center.",
      primaryCta: "Launch Live Demo",
      secondaryCta: "How it works?",
    },
    gate: {
      eyebrow: "INTERACTIVE LIVE TOUR · LUNULA v4.4",
      line1: "Try the island",
      line2: "before you install.",
      tag: "@lunula",
      tryHint: "Hover or click the notch above, switch styles & glass, or step through chapters.",
      play: "Play tour",
      pause: "Pause tour",
      prev: "Previous chapter",
      next: "Next chapter",
      of: "of",
      notchMode: "MacBook Notch",
      pillMode: "Pill Mode",
      styleLabel: "Style",
      materialLabel: "Surface",
      obsidian: "Obsidian",
      glass: "Liquid Glass",
      chapters: [
        {
          id: "music",
          name: "Now Playing, ±15s & Spectrum",
          line: "Two-finger horizontal track swipe, ±15s Podcast skip mode, 8-band live audio spectrum, synced lyrics and Apple Music Playing Next.",
          duration: 6200,
          shellBg: "#ee6a4b",
        },
        {
          id: "burnrate",
          name: "Burnrate AI, Q&A / Plan Review & Quota Alerts",
          line: "Provider-branded animations for Claude, Antigravity, Codex, Mistral & Grok, 80%/95%/Reset alerts, clickable notch Q&A & Markdown plan reviews, Retro 8-Bit cues & SSH forwarding.",
          duration: 7200,
          shellBg: "#25211e",
        },
        {
          id: "pocket",
          name: "Shake-to-Summon 5-Pocket Shelf",
          line: "Shake cursor while dragging files to summon Shelf, AirDrop, Vision Remove BG, Compress and OCR pockets.",
          duration: 6400,
          shellBg: "#2f5bff",
        },
        {
          id: "teleprompter",
          name: "Voice-Tracked Teleprompter",
          line: "Keep eye contact under the camera while on-device speech highlights your script word by word.",
          duration: 6400,
          shellBg: "#1b2838",
        },
        {
          id: "timer",
          name: "Focus Timer & Ambient Audio",
          line: "Haptic minute wheel, 7-day streak chart and zero-asset procedural AVAudioEngine rain & brown noise.",
          duration: 6200,
          shellBg: "#9b2c1f",
        },
        {
          id: "clipboard",
          name: "Clean Links, QR Scan & ⌘K Converter",
          line: "Auto-strip UTM tracking params, Plain Text copy, 1-click AI proofread, Vision QR scanner, plus ⌘K unit/currency converter & emoji search.",
          duration: 6200,
          shellBg: "#16382b",
        },
        {
          id: "totp",
          name: "Touch ID 2FA & Apple Intelligence",
          line: "Zero-key on-device FoundationModels Mini AI and Keychain-only RFC 6238 TOTP authenticator.",
          duration: 6400,
          shellBg: "#2e1f47",
        },
        {
          id: "sandbox",
          name: "macOS 15+, External Idle, RSS & SDKs",
          line: "Zero private APIs, 0.00% idle CPU, customizable Home cards, external display clock/quota ring, on-demand HTTPS RSS feed, lunula-js & LunulaKit SDK.",
          duration: 6000,
          shellBg: "#141416",
        },
      ],
    },
    trust: {
      headingLead: "Speaks natively with",
      headingAccent: "your daily stack.",
      sub: "Loopback 127.0.0.1 bridge and sandboxed kqueue log watcher keep every AI agent, player and macOS service in sync.",
      items: [
        "Claude Code",
        "Antigravity",
        "OpenAI Codex",
        "Gemini CLI",
        "Cursor",
        "Copilot CLI",
        "Apple Music",
        "Spotify",
        "Apple Intelligence",
        "Ollama",
        "EventKit",
        "Open-Meteo",
      ],
    },
    vision: {
      whetherA: "While shipping, watch",
      whetherB: "keep files and music in a",
      whetherMint: "fluid",
      whetherMid: "living island.",
      whetherBrand: "limits live,",
      whetherC: "Zero private APIs,",
      whetherEnd: "zero noise.",
      folderTop: "Liquid Glass",
      folderAction: "v4.4 Live",
      folderBottom: "Obsidian #000",
      infoTitle1: "Where Craft",
      infoTitle2: "Meets Sandbox",
      infoBadge: "Release 4.4 · macOS 15+",
      infoBody: "App Sandbox enabled since commit one. 0.00% idle CPU, zero wake-ups, lunula-js & LunulaKit SDKs.",
      heading1: "A native vision",
      heading2: "for the MacBook notch.",
      sub: "Water-droplet pointer physics, Obsidian and macOS 26 Liquid Glass materials, three visual styles (Lunula, Alcove, Boring) and per-display windows.",
      cta: "Explore features",
      tags: ["@burnrate", "@mcp", "@liquidglass"],
    },
    bands: {
      heading1: "Every workflow",
      heading2: "around the notch",
      sub: "Music, AI approvals, file transforms, 2FA and calendar live calmly at the top of your screen.",
    },
    story: {
      eyebrowLead: "EVERY MODULE",
      eyebrowAccent: "TELLS A STORY",
      heading1: "One notch,",
      heading2: "total control",
      cards: {
        playLabel: "Loopback Bridge · 127.0.0.1",
        c1Title: "01 — Burnrate AI & Agent Approvals",
        c1Body: "Provider-branded animations for Claude, Antigravity and Codex, USD/TRY/EUR API equivalents, 5h/7d quota bars and ⌘↩/⌘⌫ approvals right in the notch.",
        c1Cta: "Try it live",
        c2Title: "03 — Shake-to-Summon Pocket & File Lab",
        c2Body: "Shake while dragging files for instant Vision background removal, PDF merge, 720p video/image compression, M4A extract, OCR and AirDrop.",
        c2Cta: "See Pocket",
        c3Title: "02 — Liquid Glass, Alcove & Boring",
        c3Body: "Switch between pure #000000 Obsidian and macOS 26 Liquid Glass with water-droplet elasticity and metaball detached bubbles.",
        c3Cta: "Switch styles",
        phoneKicker: "04 · VOICE & SECURITY",
        phoneTop: "Natural eye contact under the camera",
        phoneBold: "Voice-Tracked Teleprompter",
        phoneSub: "plus Touch ID local TOTP 2FA",
        phoneFoot: "On-device Speech · zero cloud",
      },
    },
    archive: {
      eyebrowLead: "GET MORE",
      eyebrowAccent: "CLOSER",
      heading1: "Module",
      heading2: "Archive",
      sub: "Every tool crafted from v1.0 to v4.4 inside one lightweight native Swift app.",
      viewAll: "Live Tour",
      prev: "Previous module",
      next: "Next module",
      items: [
        { id: "ai-burn", title: "Burnrate AI & Limits" },
        { id: "music", title: "Now Playing & Spectrum" },
        { id: "pocket", title: "5-Pocket Shake Shelf" },
        { id: "teleprompter", title: "Voice Teleprompter" },
        { id: "totp", title: "Touch ID TOTP 2FA" },
        { id: "ambient", title: "0 KB Focus Audio" },
        { id: "clipboard", title: "Categorized Clipboard" },
        { id: "mcp", title: "Built-in MCP Server" },
      ],
    },
    mosaic: {
      eyebrowLead: "FEATURED",
      eyebrowAccent: "RELEASE v4.4",
      heading1: "Lunula v4.4,",
      heading2: "up close.",
      sub: "macOS 15+ support, interactive AI Q&A & plan review, 80%/95% quota alerts, custom Home cards, external idle modes, RSS micro-feed & SDKs.",
      like: "Like",
      liked: "Liked",
      byTitle: "Lunula v4.4",
      bySub: "by Kutluhan Gül · MIT Open Source",
    },
    install: {
      heading: "Free & Open Source",
      sub: "No subscription, no ads, no telemetry. Download the DMG directly, install via Homebrew Cask, or build with Swift 6.",
      copied: "Copied to clipboard",
      dmg: {
        badge: "v4.4.0 · Direct DMG Package",
        title: "Lunula-4.4.0.dmg",
        meta: "16.2 MB · macOS 15 Sequoia + 26 Tahoe · Apple Silicon · App Sandbox + Hardened Runtime",
        downloadCta: "Download Lunula-4.4.0.dmg",
        downloadUrl: "https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg",
        shaLabel: "SHA-256",
        sha256: "f22c11bc83016c017f211b45e5a96fe8d1543ac0a40444278826ab727637627d",
        copySha: "Copy SHA-256",
        copyCmd: "Copy Command",
        quarantineCmd: "xattr -cr /Applications/Lunula.app",
        stepsTitle: "Install in 3 Steps",
        steps: [
          "Open Lunula-4.4.0.dmg and drag Lunula.app into your Applications folder.",
          "For this pre-App Store ad-hoc signed DMG, clear the download quarantine flag once in Terminal:",
          "Launch Lunula — zero startup permission prompts; permissions are requested only when you enable a tool.",
        ],
        masNote: "Mac App Store build is ready (pure Sandbox archive with zero temporary exceptions) — coming to the App Store soon.",
      },
      cards: [
        {
          label: "Direct DMG",
          price: "0",
          unit: "16.2 MB",
          sub: "Lunula-4.4.0.dmg · macOS 15+",
          cmd: "https://github.com/kutluhangil/Lunula/releases/download/v4.4.0/Lunula-4.4.0.dmg",
        },
        {
          label: "Homebrew Cask",
          badge: "Popular",
          price: "0",
          unit: "brew",
          sub: "Install & update in one line",
          cmd: "brew install --cask ./Casks/lunula.rb",
        },
        {
          label: "Build from Source",
          price: "0",
          unit: "Swift 6",
          sub: "XcodeGen + 500+ passing tests",
          cmd: "git clone https://github.com/kutluhangil/Lunula.git && cd Lunula && ./Scripts/bootstrap.sh",
        },
      ],
    },
    lime: {
      watermark: "LNL",
      marqueeLead: "Every notch utility",
      marqueeMid: "0.00% idle CPU",
      marqueeEnd: "quiet until you reach for it · ",
      dragHint: "Move cursor through the physics orbs",
    },
    duo: {
      leftTitle1: "Open source",
      leftTitle2: "on GitHub",
      leftBody: "Four local Swift packages, mechanical architecture guard, 476+ automated tests and App Sandbox from commit one.",
      leftCta: "View Repository",
      rightTitle1: "AI Hooks",
      rightTitle2: "& MCP Guide",
      rightBody: "Ready-to-use bidirectional hook scripts for Claude Code, Antigravity, Codex, Gemini CLI, Cursor and Copilot CLI.",
      rightCta: "Read Automation Docs",
    },
    footer: {
      headline: "Your notch, your control.",
      desc: "Lunula is a free, App Sandboxed native notch island for macOS 15 Sequoia & macOS 26 Tahoe. Write any time:",
      col1: [
        { label: "Live Demo", href: "#canli-tur", badge: "new" },
        { label: "Features", href: "#hikaye" },
        { label: "AI & Burnrate", href: "#vizyon" },
        { label: "Module Archive", href: "#arsiv" },
        { label: "Install", href: "#kurulum" },
      ],
      col2: [
        { label: "GitHub Repo", href: "https://github.com/kutluhangil/Lunula" },
        { label: "Automation & MCP", href: "https://github.com/kutluhangil/Lunula/blob/main/docs/automation.md", badge: "new" },
        { label: "Burnrate Companion", href: "https://burnrate.kutluhangil.dev" },
        { label: "Mac App Store", href: "#kurulum", badge: "soon" },
      ],
      col3: [
        { label: "Privacy Policy", href: "/privacy/" },
        { label: "MIT License", href: "https://github.com/kutluhangil/Lunula/blob/main/LICENSE" },
        { label: "Changelog", href: "https://github.com/kutluhangil/Lunula/blob/main/CHANGELOG.md" },
        { label: "Support", href: "mailto:destek@kutluhangil.dev" },
      ],
      copyright: "© 2026 Kutluhan Gül · MIT License · macOS 15+",
    },
  },
}
