const portEl = document.getElementById("port");
const tokenEl = document.getElementById("token");
const statusEl = document.getElementById("status");

chrome.storage.local.get(["lunulaPort", "lunulaToken"], ({ lunulaPort, lunulaToken }) => {
  if (lunulaPort) portEl.value = lunulaPort;
  if (lunulaToken) tokenEl.value = lunulaToken;
});

document.getElementById("save").addEventListener("click", () => {
  const lunulaPort = portEl.value.trim();
  const lunulaToken = tokenEl.value.trim();
  chrome.storage.local.set({ lunulaPort, lunulaToken }, () => {
    statusEl.textContent = lunulaPort && lunulaToken ? "Paired with Lunula" : "Cleared (using lunula://)";
  });
});
