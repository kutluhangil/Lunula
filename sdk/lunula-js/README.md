# `lunula-js` — Zero-Dependency SDK for Lunula

Drive the [Lunula](https://lunula.kutluhangil.dev) macOS notch island directly from Node.js, Bun, Deno, or TypeScript scripts — zero external packages, automatic `agent-bridge.json` discovery, and full support for interactive approvals, multiple-choice questions, plan reviews, live agent animations, and Burnrate usage telemetry.

## Quick Start

```js
import { LunulaClient } from './sdk/lunula-js/index.mjs';

const lunula = new LunulaClient();

// 1. Show a live status pill
await lunula.showStatus({
  id: 'deploy-1',
  title: 'Deploying v4.4',
  subtitle: 'macmini-server',
  progress: 0.65,
  accentHex: '32D74B',
});

// 2. Ask a clickable multiple-choice question inside the notch
const { choice } = await lunula.askQuestion({
  id: 'q-1',
  agent: 'Build Bot',
  question: 'Target environment?',
  options: ['Staging', 'Production'],
});

// 3. Review a Markdown plan right in the notch
const { approved } = await lunula.reviewPlan({
  id: 'plan-1',
  agent: 'Claude Code',
  title: 'Database migration',
  markdownSummary: '- Add `sessions` index\n- Zero-downtime backfill',
  fileCount: 4,
});

// 4. Dismiss activity
await lunula.endStatus('deploy-1');
```

## Bridge Discovery Order

1. `LUNULA_BRIDGE_FILE` environment variable
2. `~/.config/lunula/agent-bridge.json` (used by `examples/hooks/ssh-remote-bridge.sh`)
3. `~/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json`
4. `~/Library/Application Support/Lunula/agent-bridge.json`

## Run Tests

```bash
node --test sdk/lunula-js/test.mjs
```
