import { existsSync, readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

/**
 * Default candidate paths for Lunula's 0600 loopback bridge descriptor.
 * Checks env override, SSH-forwarded remote bridge, App Sandboxed container, and non-sandbox fallback.
 */
export function defaultBridgePaths() {
  const home = homedir();
  const candidates = [];
  if (process.env.LUNULA_BRIDGE_FILE) {
    candidates.push(process.env.LUNULA_BRIDGE_FILE);
  }
  candidates.push(
    join(home, '.config', 'lunula', 'agent-bridge.json'),
    join(
      home,
      'Library',
      'Containers',
      'com.kutluhangul.lunula',
      'Data',
      'Library',
      'Application Support',
      'Lunula',
      'agent-bridge.json'
    ),
    join(home, 'Library', 'Application Support', 'Lunula', 'agent-bridge.json')
  );
  return candidates;
}

/**
 * Discover and parse Lunula's active `agent-bridge.json` descriptor (`{ port, token, pid }`).
 * @param {string} [explicitPath]
 */
export function discoverBridge(explicitPath) {
  const candidates = explicitPath ? [explicitPath] : defaultBridgePaths();
  for (const filePath of candidates) {
    if (!filePath || !existsSync(filePath)) continue;
    try {
      const parsed = JSON.parse(readFileSync(filePath, 'utf8'));
      if (typeof parsed.port === 'number' && typeof parsed.token === 'string' && parsed.token.length > 0) {
        return { port: parsed.port, token: parsed.token, pid: parsed.pid ?? 0, path: filePath };
      }
    } catch {
      // Try next candidate
    }
  }
  return null;
}

export class LunulaBridgeError extends Error {
  /**
   * @param {string} message
   * @param {number} [status]
   */
  constructor(message, status = 0) {
    super(message);
    this.name = 'LunulaBridgeError';
    this.status = status;
  }
}

export class LunulaClient {
  /**
   * @param {{ port?: number, token?: string, host?: string, bridgePath?: string, fetchImpl?: typeof fetch }} [options]
   */
  constructor(options = {}) {
    this.host = options.host ?? '127.0.0.1';
    this.bridgePath = options.bridgePath;
    this.fetchImpl = options.fetchImpl ?? globalThis.fetch;
    this._explicitPort = options.port;
    this._explicitToken = options.token;
  }

  _resolveConnection() {
    if (this._explicitPort && this._explicitToken) {
      return { port: this._explicitPort, token: this._explicitToken };
    }
    const found = discoverBridge(this.bridgePath);
    if (!found) {
      throw new LunulaBridgeError(
        'Lunula bridge descriptor (agent-bridge.json) not found. Make sure Lunula is running with Custom Activities enabled.'
      );
    }
    return found;
  }

  async _request(method, path, body) {
    const { port, token } = this._resolveConnection();
    const url = `http://${this.host}:${port}${path}`;
    const headers = {
      Authorization: `Bearer ${token}`,
      Host: `${this.host}:${port}`,
    };
    const init = { method, headers };
    if (body !== undefined) {
      headers['Content-Type'] = 'application/json';
      init.body = JSON.stringify(body);
    }
    const res = await this.fetchImpl(url, init);
    const text = await res.text();
    let json = null;
    try {
      json = text ? JSON.parse(text) : null;
    } catch {
      json = { raw: text };
    }
    if (!res.ok) {
      throw new LunulaBridgeError(
        json?.error ? `Lunula bridge error: ${json.error}` : `HTTP ${res.status}`,
        res.status
      );
    }
    return json;
  }

  /** Check whether Lunula's loopback bridge is reachable and authorized. */
  async health() {
    const res = await this._request('GET', '/v1/health');
    return Boolean(res?.ok);
  }

  /** Show or update a live status activity pill inside the notch. */
  async showStatus(payload) {
    return this._request('POST', '/v1/activity', payload);
  }

  /** Dismiss an active status activity by ID. */
  async endStatus(id) {
    return this._request('POST', '/v1/activity/end', { id });
  }

  /** Long-poll interactive Allow / Deny approval inside the notch. */
  async requestApproval(payload) {
    return this._request('POST', '/v1/approval', payload);
  }

  /** Long-poll interactive multiple-choice question inside the notch. */
  async askQuestion(payload) {
    return this._request('POST', '/v1/question', payload);
  }

  /** Long-poll interactive Markdown plan review (Approve / Revise) inside the notch. */
  async reviewPlan(payload) {
    return this._request('POST', '/v1/plan', payload);
  }

  /** Report AI token usage, API-equivalent cost, and 5h/7d quota percentages. */
  async reportUsage(payload) {
    return this._request('POST', '/v1/usage', payload);
  }

  /** Update live AI coding agent phase (`thinking`, `tool`, `awaitingApproval`, `done`, `error`). */
  async reportAgentState(payload) {
    return this._request('POST', '/v1/agent/state', payload);
  }
}

export default LunulaClient;
