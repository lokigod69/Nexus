import { and, asc, desc, eq, inArray, ne, or, sql, type SQL } from 'drizzle-orm';
import { getDb } from './index';
import { captures, projects } from './schema';
import type {
  BrainProject,
  Capture,
  CaptureKind,
  CaptureMeta,
  CaptureStatus,
  EnrichStatus,
  PullItem,
  PullTarget,
} from '@/types';
import { GENERAL_PROJECT_SLUG } from '@/types';

type CaptureRow = typeof captures.$inferSelect;
type ProjectRow = typeof projects.$inferSelect;

const now = () => Math.floor(Date.now() / 1000);

function parseStringArray(raw: string | null): string[] {
  if (!raw) return [];
  try {
    const parsed = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      return parsed.filter((t): t is string => typeof t === 'string');
    }
  } catch {
    // fall through
  }
  return [];
}

function parseMeta(raw: string | null): CaptureMeta {
  if (!raw) return {};
  try {
    const parsed = JSON.parse(raw);
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as CaptureMeta;
    }
  } catch {
    // fall through
  }
  return {};
}

function rowToCapture(row: CaptureRow): Capture {
  return {
    id: row.id!,
    kind: row.kind as CaptureKind,
    content: row.content,
    url: row.url ?? null,
    title: row.title ?? null,
    summary: row.summary ?? null,
    takeaway: row.takeaway ?? null,
    tags: parseStringArray(row.tags),
    suggestedProject: row.suggestedProject ?? null,
    suggestedReason: row.suggestedReason ?? null,
    projects: parseStringArray(row.projects),
    status: row.status as CaptureStatus,
    enrichStatus: row.enrichStatus as EnrichStatus,
    extract: row.extract ?? null,
    source: row.source ?? null,
    author: row.author ?? null,
    ogImage: row.ogImage ?? null,
    meta: parseMeta(row.meta),
    createdAt: row.createdAt,
    touchedAt: row.touchedAt ?? null,
    routedAt: row.routedAt ?? null,
    deliveredAt: row.deliveredAt ?? null,
  };
}

function rowToProject(row: ProjectRow): BrainProject {
  return {
    slug: row.slug,
    name: row.name,
    path: row.path,
    description: row.description ?? '',
    syncedAt: row.syncedAt,
  };
}

function escapeLike(term: string): string {
  return term.replace(/[!%_]/g, (m) => `!${m}`);
}

function likeCondition(term: string): SQL {
  const pattern = `%${escapeLike(term.toLowerCase())}%`;
  const fields = [
    captures.title,
    captures.summary,
    captures.takeaway,
    captures.tags,
    captures.content,
    captures.author,
    captures.source,
  ];
  return or(
    ...fields.map(
      (f) => sql`lower(coalesce(${f}, '')) LIKE ${pattern} ESCAPE '!'`
    )
  )!;
}

export async function createCapture(data: {
  kind: CaptureKind;
  content: string;
  url: string | null;
  source: string | null;
  enrichStatus?: EnrichStatus;
  projects?: string[];
}): Promise<Capture> {
  const db = await getDb();
  const ts = now();
  const hasProjects = Array.isArray(data.projects) && data.projects.length > 0;
  const row = await db
    .insert(captures)
    .values({
      kind: data.kind,
      content: data.content,
      url: data.url,
      source: data.source,
      tags: '[]',
      projects: hasProjects ? JSON.stringify(data.projects) : '[]',
      status: hasProjects ? 'routed' : 'inbox',
      enrichStatus: data.enrichStatus ?? 'pending',
      meta: '{}',
      createdAt: ts,
      touchedAt: ts,
      routedAt: hasProjects ? ts : null,
    })
    .returning()
    .get();
  return rowToCapture(row!);
}

export async function getCapture(id: string): Promise<Capture | null> {
  const db = await getDb();
  const row = await db.select().from(captures).where(eq(captures.id, id)).get();
  return row ? rowToCapture(row) : null;
}

export async function getCapturesByIds(ids: string[]): Promise<Capture[]> {
  const db = await getDb();
  if (ids.length === 0) return [];
  const rows = await db
    .select()
    .from(captures)
    .where(inArray(captures.id, ids))
    .orderBy(desc(captures.createdAt))
    .all();
  return rows.map(rowToCapture);
}

export interface ListCapturesOptions {
  status?: CaptureStatus | 'all';
  limit?: number;
  q?: string;
  project?: string;
  tag?: string;
  enrichStatus?: EnrichStatus | 'undigested';
}

export async function listCaptures(
  statusOrOpts: CaptureStatus | 'all' | ListCapturesOptions = 'inbox',
  limitArg = 50,
  qArg?: string
): Promise<Capture[]> {
  const db = await getDb();
  const opts: ListCapturesOptions =
    typeof statusOrOpts === 'object'
      ? statusOrOpts
      : { status: statusOrOpts, limit: limitArg, q: qArg };

  const status = opts.status ?? 'inbox';
  const limit = opts.limit ?? 50;
  const conditions: SQL[] = [];

  if (status !== 'all') conditions.push(eq(captures.status, status));
  const term = opts.q?.trim();
  if (term) conditions.push(likeCondition(term));

  if (opts.project?.trim()) {
    const slug = opts.project.trim().toLowerCase();
    const quoted = `%"${escapeLike(slug)}"%`;
    conditions.push(
      or(
        sql`lower(coalesce(${captures.projects}, '[]')) LIKE ${quoted} ESCAPE '!'`,
        eq(captures.suggestedProject, slug)
      )!
    );
  }

  if (opts.tag?.trim()) {
    const tag = opts.tag.trim().toLowerCase();
    const quoted = `%"${escapeLike(tag)}"%`;
    conditions.push(
      sql`lower(coalesce(${captures.tags}, '[]')) LIKE ${quoted} ESCAPE '!'`
    );
  }

  if (opts.enrichStatus === 'undigested') {
    conditions.push(ne(captures.enrichStatus, 'done'));
  } else if (opts.enrichStatus) {
    conditions.push(eq(captures.enrichStatus, opts.enrichStatus));
  }

  let query = db.select().from(captures).$dynamic();
  if (conditions.length > 0) query = query.where(and(...conditions));

  const rows = await query.orderBy(desc(captures.createdAt)).limit(limit).all();
  return rows.map(rowToCapture);
}

export interface CaptureUpdate {
  title?: string;
  summary?: string | null;
  takeaway?: string | null;
  tags?: string[];
  suggestedProject?: string | null;
  suggestedReason?: string | null;
  projects?: string[];
  status?: CaptureStatus;
  enrichStatus?: EnrichStatus;
  extract?: string | null;
  source?: string | null;
  author?: string | null;
  ogImage?: string | null;
  meta?: CaptureMeta;
  touchedAt?: number | null;
  routedAt?: number | null;
  deliveredAt?: number | null;
}

export async function updateCapture(
  id: string,
  patch: CaptureUpdate
): Promise<Capture | null> {
  const db = await getDb();
  const { tags, projects: projectSlugs, meta, ...rest } = patch;
  const set: Record<string, unknown> = { ...rest };
  if (tags !== undefined) set.tags = JSON.stringify(tags);
  if (projectSlugs !== undefined) set.projects = JSON.stringify(projectSlugs);
  if (meta !== undefined) set.meta = JSON.stringify(meta);
  if (Object.keys(set).length === 0) return getCapture(id);

  const row = await db
    .update(captures)
    .set(set)
    .where(eq(captures.id, id))
    .returning()
    .get();
  return row ? rowToCapture(row) : null;
}

export async function routeCapture(
  id: string,
  projectSlugs: string[]
): Promise<Capture | null> {
  const ts = now();
  return updateCapture(id, {
    projects: projectSlugs,
    status: 'routed',
    routedAt: ts,
    touchedAt: ts,
  });
}

export async function deleteCapture(id: string): Promise<boolean> {
  const db = await getDb();
  const row = await db
    .delete(captures)
    .where(eq(captures.id, id))
    .returning()
    .get();
  return !!row;
}

export async function getDustyCaptures(days = 30): Promise<Capture[]> {
  const db = await getDb();
  const cutoff = now() - Math.max(1, Math.floor(days)) * 86400;
  const rows = await db
    .select()
    .from(captures)
    .where(
      and(
        inArray(captures.status, ['inbox', 'routed']),
        sql`coalesce(${captures.touchedAt}, ${captures.createdAt}) < ${cutoff}`
      )
    )
    .orderBy(asc(captures.createdAt))
    .limit(200)
    .all();
  return rows.map(rowToCapture);
}

export async function sweepCaptures(
  action: 'archive' | 'delete',
  ids?: string[],
  olderThanDays = 30
): Promise<number> {
  const db = await getDb();
  const targetIds =
    Array.isArray(ids) && ids.length > 0
      ? ids
      : (await getDustyCaptures(olderThanDays)).map((c) => c.id);

  if (targetIds.length === 0) return 0;

  if (action === 'delete') {
    const deleted = await db
      .delete(captures)
      .where(inArray(captures.id, targetIds))
      .returning({ id: captures.id })
      .all();
    return deleted.length;
  }

  const archived = await db
    .update(captures)
    .set({ status: 'archived', touchedAt: now() })
    .where(inArray(captures.id, targetIds))
    .returning({ id: captures.id })
    .all();
  return archived.length;
}

export async function listUndigestedCaptures(
  limit = 10,
  ids?: string[]
): Promise<Capture[]> {
  const db = await getDb();
  if (Array.isArray(ids) && ids.length > 0) {
    return getCapturesByIds(ids.slice(0, 25));
  }
  const rows = await db
    .select()
    .from(captures)
    .where(
      and(
        inArray(captures.status, ['inbox', 'routed']),
        ne(captures.enrichStatus, 'done')
      )
    )
    .orderBy(desc(captures.createdAt))
    .limit(Math.min(Math.max(limit, 1), 25))
    .all();
  return rows.map(rowToCapture);
}

function normalizeUrlForDup(raw: string): string {
  try {
    const u = new URL(raw);
    u.hash = '';
    for (const k of ['utm_source', 'utm_medium', 'utm_campaign', 'utm_term', 'utm_content', 's', 't', 'ref']) {
      u.searchParams.delete(k);
    }
    return `${u.hostname.replace(/^www\./, '').toLowerCase()}${u.pathname.replace(/\/+$/, '')}${u.search}`;
  } catch {
    return raw.trim().toLowerCase();
  }
}

export async function findPotentialDuplicate(capture: Capture): Promise<string | null> {
  const db = await getDb();
  const rows = await db
    .select({
      id: captures.id,
      url: captures.url,
      title: captures.title,
      createdAt: captures.createdAt,
    })
    .from(captures)
    .where(and(ne(captures.id, capture.id), ne(captures.status, 'archived')))
    .orderBy(desc(captures.createdAt))
    .limit(250)
    .all();

  const targetUrl = capture.url ? normalizeUrlForDup(capture.url) : null;
  const targetTitle = capture.title?.trim().toLowerCase() || null;

  for (const r of rows) {
    if (targetUrl && r.url && normalizeUrlForDup(r.url) === targetUrl) {
      return r.id;
    }
    if (targetTitle && targetTitle.length >= 16 && r.title?.trim().toLowerCase() === targetTitle) {
      return r.id;
    }
  }
  return null;
}

export async function getAskCandidates(
  keywords: string[],
  recentLimit = 15,
  cap = 30
): Promise<Capture[]> {
  const db = await getDb();
  const recent = await db
    .select()
    .from(captures)
    .orderBy(desc(captures.createdAt))
    .limit(recentLimit)
    .all();

  let matches: CaptureRow[] = [];
  if (keywords.length > 0) {
    matches = await db
      .select()
      .from(captures)
      .where(or(...keywords.map((k) => likeCondition(k))))
      .orderBy(desc(captures.createdAt))
      .limit(cap)
      .all();
  }

  const seen = new Set<string>();
  const combined: Capture[] = [];
  for (const row of [...recent, ...matches]) {
    if (!row.id || seen.has(row.id)) continue;
    seen.add(row.id);
    combined.push(rowToCapture(row));
    if (combined.length >= cap) break;
  }
  return combined;
}

/** Full-replace sync from the pull CLI (D1 & SQLite compatible — no interactive transaction). */
export async function syncProjects(
  list: Array<Omit<BrainProject, 'syncedAt'>>
): Promise<number> {
  const db = await getDb();
  const syncedAt = now();
  await db.delete(projects).run();
  for (const p of list) {
    await db
      .insert(projects)
      .values({
        slug: p.slug,
        name: p.name,
        path: p.path,
        description: p.description ?? '',
        syncedAt,
      })
      .run();
  }
  return list.length;
}

export async function listProjects(): Promise<BrainProject[]> {
  const db = await getDb();
  const rows = await db.select().from(projects).orderBy(asc(projects.name)).all();
  return rows.map(rowToProject);
}

export async function getPullItems(): Promise<PullItem[]> {
  const db = await getDb();
  const rows = await db
    .select()
    .from(captures)
    .where(eq(captures.status, 'routed'))
    .orderBy(asc(captures.routedAt))
    .all();

  const registry = await db.select().from(projects).all();
  const bySlug = new Map(registry.map((p) => [p.slug, p]));

  return rows.map((row) => {
    const capture = rowToCapture(row);
    const targets: PullTarget[] = capture.projects.map((slug) => {
      const project =
        slug === GENERAL_PROJECT_SLUG ? undefined : bySlug.get(slug);
      return {
        slug,
        name: project?.name ?? null,
        path: project?.path ?? null,
      };
    });
    return { capture, targets };
  });
}

export async function ackCaptures(ids: string[]): Promise<number> {
  const db = await getDb();
  if (ids.length === 0) return 0;
  const rows = await db
    .update(captures)
    .set({ status: 'delivered', deliveredAt: now() })
    .where(and(inArray(captures.id, ids), eq(captures.status, 'routed')))
    .returning()
    .all();
  return rows.length;
}
