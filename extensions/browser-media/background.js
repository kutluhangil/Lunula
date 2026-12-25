// Background service worker for bidirectional control with Lunula's loopback bridge (127.0.0.1).
// Metadata falls back to `lunula://` in content.js whenever the extension is not paired with a bridge token.

let activeTabId = null;
let pollTimer = null;

async function getBridgeConfig() {
  const { lunulaPort, lunulaToken } = await chrome.storage.local.get(["lunulaPort", "lunulaToken"]);
  const port = Number(lunulaPort);
  if (!port || !lunulaToken) return null;
  return { port, token: String(lunulaToken) };
}

async function postBridge(path, body) {
  const cfg = await getBridgeConfig();
  if (!cfg) return false;
  try {
    const res = await fetch(`http://127.0.0.1:${cfg.port}${path}`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${cfg.token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body || {}),
    });
    return res.ok;
  } catch {
    return false;
  }
}

async function pollCommandOnce() {
  if (activeTabId === null) return;
  const cfg = await getBridgeConfig();
  if (!cfg) return;
  try {
    const res = await fetch(`http://127.0.0.1:${cfg.port}/v1/media/command`, {
      method: "GET",
      headers: { Authorization: `Bearer ${cfg.token}` },
    });
    if (!res.ok) return;
    const data = await res.json();
    if (data && data.command && activeTabId !== null) {
      chrome.tabs.sendMessage(activeTabId, { type: "lunula-command", command: data.command }).catch(() => {});
    }
  } catch {
    // Bridge offline; wait until next media event.
  }
}

function ensurePolling() {
  if (pollTimer !== null) return;
  pollTimer = setInterval(pollCommandOnce, 1200);
}

function stopPollingIfIdle() {
  if (activeTabId === null && pollTimer !== null) {
    clearInterval(pollTimer);
    pollTimer = null;
  }
}

chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  if (message?.type === "lunula-media-update") {
    if (sender?.tab?.id != null) activeTabId = sender.tab.id;
    postBridge("/v1/media/update", message.payload).then((ok) => {
      if (ok) ensurePolling();
      sendResponse({ handled: ok });
    });
    return true;
  }
  if (message?.type === "lunula-media-clear") {
    if (sender?.tab?.id === activeTabId) {
      activeTabId = null;
      stopPollingIfIdle();
    }
    postBridge("/v1/media/clear", {}).then((ok) => sendResponse({ handled: ok }));
    return true;
  }
  return false;
});
