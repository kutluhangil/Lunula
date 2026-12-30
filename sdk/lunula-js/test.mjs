import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { LunulaClient, discoverBridge } from './index.mjs';

function startMockBridge(token) {
  const received = [];
  const server = http.createServer((req, res) => {
    if (req.headers.authorization !== `Bearer ${token}`) {
      res.writeHead(401, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'unauthorized' }));
      return;
    }
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      const raw = Buffer.concat(chunks).toString('utf8');
      const body = raw ? JSON.parse(raw) : null;
      received.push({ method: req.method, url: req.url, body });
      res.writeHead(200, { 'Content-Type': 'application/json' });
      if (req.url === '/v1/health') {
        res.end(JSON.stringify({ ok: true }));
      } else if (req.url === '/v1/approval') {
        res.end(JSON.stringify({ decision: 'allow' }));
      } else if (req.url === '/v1/question') {
        res.end(JSON.stringify({ choice: body.options[0], cancelled: false }));
      } else if (req.url === '/v1/plan') {
        res.end(JSON.stringify({ approved: true, decision: 'allow' }));
      } else {
        res.end(JSON.stringify({ ok: true }));
      }
    });
  });

  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ server, port: addr.port, received });
    });
  });
}

test('discoverBridge reads explicit descriptor file and LunulaClient calls every endpoint', async () => {
  const token = 'test-session-token-1234';
  const { server, port, received } = await startMockBridge(token);
  const dir = mkdtempSync(join(tmpdir(), 'lunula-js-test-'));
  const bridgeFile = join(dir, 'agent-bridge.json');
  writeFileSync(bridgeFile, JSON.stringify({ port, token, pid: process.pid }), { mode: 0o600 });

  try {
    const desc = discoverBridge(bridgeFile);
    assert.equal(desc?.port, port);
    assert.equal(desc?.token, token);

    const client = new LunulaClient({ bridgePath: bridgeFile });
    assert.equal(await client.health(), true);

    await client.showStatus({ id: 'ci-1', title: 'Build OK', progress: 1 });
    await client.endStatus('ci-1');

    const approval = await client.requestApproval({ id: 'ap-1', agent: 'Claude', command: 'npm test' });
    assert.equal(approval.decision, 'allow');

    const answer = await client.askQuestion({
      id: 'q-1',
      agent: 'Codex',
      question: 'Deploy now?',
      options: ['Yes', 'Later'],
    });
    assert.equal(answer.choice, 'Yes');
    assert.equal(answer.cancelled, false);

    const plan = await client.reviewPlan({
      id: 'p-1',
      agent: 'Antigravity',
      title: 'Refactor auth',
      markdownSummary: '- Split token store\n- Add tests',
      fileCount: 3,
    });
    assert.equal(plan.approved, true);

    await client.reportUsage({
      provider: 'claude',
      tokensUsed: 12000,
      costUSD: 0.42,
      windowLimitPercent: 45,
      fiveHourPercent: 45,
    });

    await client.reportAgentState({
      id: 'sess-1',
      provider: 'claude',
      phase: 'thinking',
      project: 'Lunula',
    });

    assert.deepEqual(
      received.map((r) => `${r.method} ${r.url}`),
      [
        'GET /v1/health',
        'POST /v1/activity',
        'POST /v1/activity/end',
        'POST /v1/approval',
        'POST /v1/question',
        'POST /v1/plan',
        'POST /v1/usage',
        'POST /v1/agent/state',
      ]
    );
  } finally {
    server.close();
    rmSync(dir, { recursive: true, force: true });
  }
});
