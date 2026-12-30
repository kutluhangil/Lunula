(() => {
  const MIN_INTERVAL_MS = 1500;
  let lastKey = "";
  let lastSentAt = 0;

  function pickArtwork(metadata) {
    if (!metadata || !Array.isArray(metadata.artwork) || metadata.artwork.length === 0) return "";
    const httpsItems = metadata.artwork.filter((a) => typeof a?.src === "string" && a.src.startsWith("https://"));
    if (httpsItems.length === 0) return "";
    return httpsItems[httpsItems.length - 1].src;
  }

  function findActiveMedia() {
    const els = Array.from(document.querySelectorAll("video, audio"));
    return els.find((el) => !el.paused && el.readyState >= 2) || els[0] || null;
  }

  function dispatchLunula(url) {
    const link = document.createElement("a");
    link.href = url;
    link.style.display = "none";
    document.body.appendChild(link);
    link.click();
    link.remove();
  }

  function clickSelector(selectors) {
    for (const sel of selectors) {
      const btn = document.querySelector(sel);
      if (btn && typeof btn.click === "function") {
        btn.click();
        return true;
      }
    }
    return false;
  }

  function executeCommand(command) {
    const media = findActiveMedia();
    if (!command || !command.action) return;
    switch (command.action) {
      case "playPause":
        if (media) {
          if (media.paused) media.play().catch(() => {});
          else media.pause();
        }
        break;
      case "next":
        clickSelector([
          ".ytp-next-button",
          "tp-yt-paper-icon-button.next-button",
          '[data-testid="control-button-skip-forward"]',
          ".skipControl__next",
        ]);
        break;
      case "previous":
        if (!clickSelector([
          ".ytp-prev-button",
          "tp-yt-paper-icon-button.previous-button",
          '[data-testid="control-button-skip-back"]',
          ".skipControl__previous",
        ]) && media) {
          media.currentTime = 0;
        }
        break;
      case "seek":
        if (media && Number.isFinite(command.seconds) && command.seconds >= 0) {
          media.currentTime = command.seconds;
        }
        break;
      case "skipDelta":
        if (media && Number.isFinite(command.seconds)) {
          const maxTime = Number.isFinite(media.duration) && media.duration > 0 ? media.duration : Infinity;
          media.currentTime = Math.min(maxTime, Math.max(0, media.currentTime + command.seconds));
        }
        break;
      case "setRate":
        if (media && Number.isFinite(command.rate) && command.rate >= 0.5 && command.rate <= 3.0) {
          media.playbackRate = command.rate;
        }
        break;
      default:
        break;
    }
    setTimeout(() => sendUpdate(true), 120);
  }

  function sendUpdate(force = false) {
    const media = findActiveMedia();
    const meta = navigator.mediaSession?.metadata;
    const title = (meta?.title || document.title.replace(/ - YouTube( Music)?$/, "") || "").trim();
    if (!media || !title) return;

    const artist = (meta?.artist || location.hostname.replace(/^www\./, "")).trim();
    const album = (meta?.album || "").trim();
    const isPlaying = !media.paused && !media.ended;
    const duration = Number.isFinite(media.duration) && media.duration > 0 ? Math.floor(media.duration) : null;
    const position = Number.isFinite(media.currentTime) && media.currentTime >= 0 ? Math.floor(media.currentTime) : 0;
    const artwork = pickArtwork(meta);

    const key = `${title}|${artist}|${isPlaying ? 1 : 0}|${duration ?? ""}`;
    const now = Date.now();
    if (!force && key === lastKey && now - lastSentAt < MIN_INTERVAL_MS) return;
    if (!force && now - lastSentAt < MIN_INTERVAL_MS && key.split("|")[0] === lastKey.split("|")[0]) return;

    lastKey = key;
    lastSentAt = now;

    const payload = { title, artist, album: album || null, isPlaying, duration, position, artworkURL: artwork || null };
    const fallbackURL = () => {
      const params = new URLSearchParams({
        title,
        artist,
        playing: isPlaying ? "1" : "0",
        position: String(position),
      });
      if (album) params.set("album", album);
      if (duration !== null) params.set("duration", String(duration));
      if (artwork) params.set("artwork", artwork);
      dispatchLunula(`lunula://media/update?${params.toString()}`);
    };

    if (typeof chrome !== "undefined" && chrome.runtime?.sendMessage) {
      chrome.runtime.sendMessage({ type: "lunula-media-update", payload }, (resp) => {
        if (chrome.runtime.lastError || !resp?.handled) fallbackURL();
      });
    } else {
      fallbackURL();
    }
  }

  if (typeof chrome !== "undefined" && chrome.runtime?.onMessage) {
    chrome.runtime.onMessage.addListener((message) => {
      if (message?.type === "lunula-command") executeCommand(message.command);
    });
  }

  function bindMedia(el) {
    if (el.dataset.lunulaBound === "1") return;
    el.dataset.lunulaBound = "1";
    for (const evt of ["play", "pause", "loadedmetadata", "seeked"]) {
      el.addEventListener(evt, () => sendUpdate(evt === "play" || evt === "pause"), { passive: true });
    }
    el.addEventListener("ended", () => sendUpdate(true), { passive: true });
  }

  const observer = new MutationObserver(() => {
    document.querySelectorAll("video, audio").forEach(bindMedia);
  });
  observer.observe(document.documentElement, { childList: true, subtree: true });
  document.querySelectorAll("video, audio").forEach(bindMedia);

  window.addEventListener("beforeunload", () => {
    if (!lastKey) return;
    if (typeof chrome !== "undefined" && chrome.runtime?.sendMessage) {
      chrome.runtime.sendMessage({ type: "lunula-media-clear" }, () => {
        if (chrome.runtime.lastError) dispatchLunula("lunula://media/clear");
      });
    } else {
      dispatchLunula("lunula://media/clear");
    }
  });
})();
