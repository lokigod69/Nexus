// ============================================================
// Nexus v3 — Shared Contract
// The canonical shape of everything: DB rows, API bodies, AI
// results, zero-LLM harvesters, digest reports, context drops,
// and CLI/iOS payloads. Backward-compatible with v2.3.
// ============================================================

// ------------------------------------------------------------
// Capture lifecycle: inbox → routed → delivered, or → archived.
//   inbox     = captured, awaiting a routing decision
//   routed    = target project confirmed; waiting for `nexus pull`
//   delivered = pull CLI wrote it into <project>/memory/raw/ and acked
//   archived  = deliberately dropped (kept, never pulled)
// ------------------------------------------------------------

export type CaptureStatus = 'inbox' | 'routed' | 'delivered' | 'archived';
export type CaptureKind = 'url' | 'text';
/** 'skipped' = saved without AI (instant zero-LLM harvest). Terminal like
 *  done/failed; still routable and eligible for batch Tidy & Digest. */
export type EnrichStatus = 'pending' | 'done' | 'failed' | 'skipped';

export type SkinId = 'prism' | 'velvet' | 'x' | 'porcelain';

/** Structured zero-LLM harvest + digest metadata persisted as JSON text. */
export interface CaptureMeta {
  /** Unix seconds when deterministic zero-LLM harvester last ran. */
  harvestedAt?: number;
  /** Source type inferred without AI. */
  sourceType?: 'x' | 'github' | 'web' | 'lexicon' | 'note';
  /** GitHub repo metadata (from public GitHub REST API, 0 LLM tokens). */
  repoFullName?: string;
  stars?: number;
  language?: string;
  topics?: string[];
  /** X/Twitter rich metadata (from FixTweet API, 0 LLM tokens). */
  handle?: string;
  likes?: number;
  retweets?: number;
  quotedAuthor?: string;
  quotedText?: string;
  /** Links found embedded inside a tweet or plain note. */
  embeddedUrls?: string[];
  /** Estimated reading time or term count for notes/vocab dumps. */
  termCount?: number;
  readingMinutes?: number;
  /** Model id that produced the AI digest/enrichment (e.g. 'ollama-qwen3.5'). */
  digestedBy?: string;
  /** Unix seconds when AI digest ran. */
  digestedAt?: number;
  /** Optional id of an older/similar capture flagged during tidy/digest. */
  duplicateOf?: string;
  /** Unix seconds when forwarded to Noosphere. */
  noosphereSentAt?: number;
}

export interface Capture {
  id: string;
  kind: CaptureKind;
  /** Exactly what the user pasted/typed. Never rewritten. */
  content: string;
  url: string | null;
  title: string | null;
  summary: string | null;
  takeaway: string | null;
  tags: string[];
  /** AI- or rule-suggested project slug (from the synced registry) or 'general'. */
  suggestedProject: string | null;
  /** One short sentence: why Nexus thinks it belongs there. */
  suggestedReason: string | null;
  /** Human-confirmed target project slugs (1+ = routed; a capture can be
   *  delivered to several brains). Empty array = not routed. */
  projects: string[];
  status: CaptureStatus;
  enrichStatus: EnrichStatus;
  /** Trimmed scraped markdown (URL captures), max ~8000 chars. */
  extract: string | null;
  /** Display source, e.g. 'github.com', 'x.com'. */
  source: string | null;
  /** Author display name / handle / repo owner (harvested deterministically). */
  author: string | null;
  /** Preview image / thumbnail URL if available. */
  ogImage: string | null;
  /** Structured harvest & digest metadata. */
  meta: CaptureMeta;
  createdAt: number; // unix seconds
  /** Last meaningful touch (defaults to createdAt); drives 30d dusty decay. */
  touchedAt: number | null;
  routedAt: number | null;
  deliveredAt: number | null;
}

/** One row of the synced SecondBrainOS project registry. */
export interface BrainProject {
  /** kebab-case, derived from the project name, stable across syncs. */
  slug: string;
  name: string;
  /** Local path on the user's machine, e.g. 'D:\\CODING\\TRADERBOT'. */
  path: string;
  description: string;
  syncedAt: number;
}

/** Special routing target: pull writes to SecondBrainOS/memory/raw/. */
export const GENERAL_PROJECT_SLUG = 'general';

// ------------------------------------------------------------
// API contract. All routes JSON in/out, guarded by middleware
// (cookie for the browser, x-nexus-token header for CLI & iOS).
// Errors: { error: string } with a 4xx/5xx status.
// ------------------------------------------------------------

/** POST /api/captures — instant create; harvest/enrichment run separately. */
export interface CreateCaptureRequest {
  content: string; // raw paste; server detects url vs text
  /** true → save without AI (starts enrichStatus 'skipped', ready for free harvest). */
  skipEnrich?: boolean;
  /** Optional immediate drawer routing (used by iOS Share Extension drawer chips). */
  projects?: string[];
  /** Optional quick note appended alongside a shared URL (iOS Share Extension). */
  note?: string;
}
export interface CreateCaptureResponse {
  capture: Capture;
}

/** POST /api/captures/[id]/harvest — free, deterministic zero-LLM harvest
 *  (FixTweet for X + embedded links, GitHub REST API, OpenGraph/Jina, and
 *  rule-based tags/project hints). Never consumes AI tokens, never 500s. */
export interface HarvestResponse {
  capture: Capture;
  harvested: boolean;
}

/** POST /api/captures/[id]/enrich — scrape (or reuse harvest) + one AI call. */
export interface EnrichRequest {
  modelId?: string;
}
export interface EnrichResponse {
  capture: Capture; // enrichStatus 'done' | 'failed'
}

/** POST /api/digest — batch "Tidy & Digest" over un-digested inbox captures
 *  using local Ollama or an on-demand cloud model. */
export interface DigestRequest {
  ids?: string[];
  limit?: number;
  modelId?: string;
  /** If true, captures with a clear non-general project match are auto-routed. */
  autoRoute?: boolean;
}
export interface DigestReport {
  processed: number;
  succeeded: number;
  failed: number;
  modelUsed: string | null;
  free: boolean;
  duplicatesFlagged: number;
  byProject: Record<string, number>;
  summary: string;
  captures: Capture[];
}

/** GET /api/models — selectable enrichment/digest models. */
export interface ModelOption {
  id: string;
  name: string;
  provider: AIProviderType;
  free: boolean;
}
export interface ListModelsResponse {
  models: ModelOption[];
}

/** GET /api/captures?status=<CaptureStatus|all>&q=<text>&project=<slug>&tag=<tag>&limit=50 */
export interface ListCapturesResponse {
  captures: Capture[];
}

/** PATCH /api/captures/[id] — route, archive, restore, edit, or local-worker writeback. */
export interface UpdateCaptureRequest {
  projects?: string[];
  status?: Extract<CaptureStatus, 'inbox' | 'archived'>;
  title?: string;
  summary?: string | null;
  takeaway?: string | null;
  tags?: string[];
  suggestedProject?: string | null;
  suggestedReason?: string | null;
  enrichStatus?: EnrichStatus;
  author?: string | null;
  ogImage?: string | null;
  extract?: string | null;
  meta?: CaptureMeta;
  touch?: boolean;
}
export interface UpdateCaptureResponse {
  capture: Capture;
}

/** GET /api/captures/sweep?days=30 & POST /api/captures/sweep */
export interface SweepListResponse {
  days: number;
  captures: Capture[];
}
export interface SweepRequest {
  action: 'archive' | 'delete';
  ids?: string[];
  olderThanDays?: number;
}
export interface SweepResponse {
  action: 'archive' | 'delete';
  affected: number;
}

/** GET /api/context — Samantha Context Drop & universal agent bridge. */
export interface ContextResponse {
  count: number;
  generatedAt: string;
  markdown: string;
  captures: Capture[];
}

/** POST /api/captures/[id]/noosphere — one-tap Noosphere handoff. */
export interface NoosphereResponse {
  sent: boolean;
  endpoint: string | null;
  markdown: string;
  payload: {
    source: 'nexus';
    id: string;
    title: string;
    url: string | null;
    summary: string | null;
    takeaway: string | null;
    tags: string[];
    content: string;
    extract: string | null;
  };
}

/** GET /api/projects — registry for the routing picker & Cupboard drawers. */
export interface ListProjectsResponse {
  projects: BrainProject[];
}

/** PUT /api/projects — full-replace registry sync from the pull CLI. */
export interface SyncProjectsRequest {
  projects: Array<Omit<BrainProject, 'syncedAt'>>;
}
export interface SyncProjectsResponse {
  count: number;
}

/** GET /api/pull — everything routed and not yet delivered. */
export interface PullTarget {
  slug: string;
  name: string | null;
  path: string | null;
}
export interface PullItem {
  capture: Capture;
  targets: PullTarget[];
}
export interface PullResponse {
  items: PullItem[];
}

/** POST /api/pull/ack — mark captures delivered. */
export interface AckRequest {
  ids: string[];
}
export interface AckResponse {
  acked: number;
}

/** POST /api/ask — one-shot question over the full capture history. */
export interface AskRequest {
  question: string;
}
export interface AskReference {
  id: string;
  title: string | null;
  status: CaptureStatus;
  projects: string[];
  url: string | null;
}
export interface AskResponse {
  answer: string;
  references: AskReference[];
}

// ------------------------------------------------------------
// AI layer (src/lib/ai).
// ------------------------------------------------------------

export type AIProviderType = 'openai' | 'openrouter' | 'ollama';

export interface ModelDefinition {
  id: string;
  name: string;
  provider: AIProviderType;
  modelId: string;
  costInput: number;
  costOutput: number;
  contextWindow: number;
  free: boolean;
}

export interface AIProvider {
  name: AIProviderType;
  setActiveModel(modelId: string): void;
  complete(systemPrompt: string, userPrompt: string): Promise<string>;
}

export interface EnrichInput {
  kind: CaptureKind;
  content: string;
  url: string | null;
  scraped: ScrapedContent | null;
  projects: Array<Pick<BrainProject, 'slug' | 'name' | 'description'>>;
}

export interface EnrichmentResult {
  title: string;
  summary: string;
  takeaway: string;
  tags: string[];
  suggestedProject: string;
  suggestedReason: string;
  modelUsed?: string;
}

// ------------------------------------------------------------
// Scraper / Harvester (src/lib/scraper)
// ------------------------------------------------------------

export interface ScrapedContent {
  title: string;
  content: string;
  description?: string;
  url: string;
  siteName?: string;
  ogImage?: string;
  author?: string;
  publishedDate?: string;
  favicon?: string;
  meta?: Partial<CaptureMeta>;
}
