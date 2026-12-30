export interface BridgeDescriptor {
  port: number;
  token: string;
  pid: number;
  path: string;
}

export interface LunulaClientOptions {
  port?: number;
  token?: string;
  host?: string;
  bridgePath?: string;
  fetchImpl?: typeof fetch;
}

export interface StatusPayload {
  id: string;
  title: string;
  subtitle?: string;
  symbol?: string;
  accentHex?: string;
  progress?: number;
  duration?: number;
  badge?: string;
  sparkline?: number[];
}

export interface ApprovalPayload {
  id: string;
  agent: string;
  tool?: string;
  command: string;
  timeoutSeconds?: number;
}

export interface ApprovalResponse {
  decision: 'allow' | 'deny' | 'timeout';
}

export interface QuestionPayload {
  id: string;
  agent: string;
  question: string;
  options: string[];
  timeoutSeconds?: number;
}

export interface QuestionResponse {
  choice: string | null;
  cancelled: boolean;
}

export interface PlanPayload {
  id: string;
  agent: string;
  title: string;
  markdownSummary: string;
  fileCount?: number;
  timeoutSeconds?: number;
}

export interface PlanDecisionResponse {
  approved: boolean;
  decision: 'allow' | 'deny' | 'timeout';
}

export interface UsagePayload {
  provider: string;
  tokensUsed: number;
  costUSD: number;
  windowLimitPercent: number;
  resetLabel?: string;
  model?: string;
  inputTokens?: number;
  outputTokens?: number;
  cacheReadTokens?: number;
  cacheWriteTokens?: number;
  fiveHourPercent?: number;
  sevenDayPercent?: number;
  fiveHourResetLabel?: string;
  sevenDayResetLabel?: string;
  projectName?: string;
  eventID?: string;
}

export interface AgentStatePayload {
  id: string;
  provider: string;
  agent?: string;
  phase: 'thinking' | 'tool' | 'awaitingApproval' | 'done' | 'error' | 'idle';
  project?: string;
  tool?: string;
  command?: string;
  sourceAppBundleID?: string;
  tokens?: number;
  costUSD?: number;
  duration?: number;
}

export function defaultBridgePaths(): string[];
export function discoverBridge(explicitPath?: string): BridgeDescriptor | null;

export class LunulaBridgeError extends Error {
  status: number;
  constructor(message: string, status?: number);
}

export class LunulaClient {
  constructor(options?: LunulaClientOptions);
  health(): Promise<boolean>;
  showStatus(payload: StatusPayload): Promise<{ ok: boolean }>;
  endStatus(id: string): Promise<{ ok: boolean }>;
  requestApproval(payload: ApprovalPayload): Promise<ApprovalResponse>;
  askQuestion(payload: QuestionPayload): Promise<QuestionResponse>;
  reviewPlan(payload: PlanPayload): Promise<PlanDecisionResponse>;
  reportUsage(payload: UsagePayload): Promise<{ ok: boolean }>;
  reportAgentState(payload: AgentStatePayload): Promise<{ ok: boolean }>;
}

export default LunulaClient;
