#!/usr/bin/env bash
# Builds Lunula's website (site/), runs Playwright E2E tests, deploys to macmini-server
# via Cloudflare Tunnel (lunula -> https://lunula.kutluhangil.dev), and checks /health.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SITE="$ROOT/site"

[[ -f "$SITE/deploy/tunnel.env" ]] || { echo "error: site/deploy/tunnel.env missing" >&2; exit 1; }

cd "$SITE"
echo "==> Building site"
npm run build
echo "==> Running Playwright E2E"
npx playwright test

echo "==> Deploying to macmini-server (Docker context: macmini)"
docker --context macmini compose -f deploy/compose.yaml up -d --build

echo "==> Checking https://lunula.kutluhangil.dev/health"
for _ in $(seq 1 20); do
  if curl -fsS --max-time 5 https://lunula.kutluhangil.dev/health >/dev/null 2>&1; then
    echo "live: https://lunula.kutluhangil.dev"
    exit 0
  fi
  sleep 3
done
echo "health check failed; logs: ssh kutluhan@macmini-server 'docker logs lunula-site-cloudflared-1 2>&1 | tail'" >&2
exit 1
