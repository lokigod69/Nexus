import { drizzle as drizzleD1 } from 'drizzle-orm/d1';
import type { BaseSQLiteDatabase } from 'drizzle-orm/sqlite-core';
import * as schema from './schema';

export type NexusDb = BaseSQLiteDatabase<'async', unknown, typeof schema>;

type D1Like = Parameters<typeof drizzleD1>[0];

let localDbPromise: Promise<NexusDb> | null = null;
let d1Initialized = false;

const BOOTSTRAP_STATEMENTS = [
  `CREATE TABLE IF NOT EXISTS captures (
    id TEXT PRIMARY KEY DEFAULT (lower(hex(randomblob(8)))),
    kind TEXT NOT NULL,
    content TEXT NOT NULL,
    url TEXT,
    title TEXT,
    summary TEXT,
    takeaway TEXT,
    tags TEXT NOT NULL DEFAULT '[]',
    suggested_project TEXT,
    suggested_reason TEXT,
    projects TEXT NOT NULL DEFAULT '[]',
    status TEXT NOT NULL DEFAULT 'inbox',
    enrich_status TEXT NOT NULL DEFAULT 'pending',
    extract TEXT,
    source TEXT,
    author TEXT,
    og_image TEXT,
    meta TEXT NOT NULL DEFAULT '{}',
    created_at INTEGER NOT NULL DEFAULT (unixepoch()),
    touched_at INTEGER,
    routed_at INTEGER,
    delivered_at INTEGER
  )`,
  `CREATE TABLE IF NOT EXISTS projects (
    slug TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    path TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    synced_at INTEGER NOT NULL
  )`,
];

async function tryGetCloudflareD1(): Promise<D1Like | null> {
  if (process.env.NEXUS_LOCAL_DB === '1') return null;
  try {
    const mod = await import('@opennextjs/cloudflare');
    const ctx = await mod.getCloudflareContext({ async: true });
    const env = ctx?.env as Record<string, unknown> | undefined;
    if (env && env.DB) {
      return env.DB as D1Like;
    }
  } catch {
    // Not running inside Cloudflare Workers runtime — fall back to local SQLite/libsql
  }
  return null;
}

async function ensureD1Tables(d1: D1Like): Promise<void> {
  if (d1Initialized) return;
  try {
    const raw = d1 as unknown as {
      prepare: (sql: string) => { run: () => Promise<unknown> };
    };
    for (const stmt of BOOTSTRAP_STATEMENTS) {
      await raw.prepare(stmt).run();
    }
  } catch (err) {
    console.warn('[db/d1] bootstrap warning:', err);
  }
  d1Initialized = true;
}

async function getLocalOrLibsqlDb(): Promise<NexusDb> {
  if (!localDbPromise) {
    localDbPromise = (async () => {
      // Runtime-only dynamic specifier so Cloudflare Workers / OpenNext tracer
      // never bundles or symlinks native libSQL addons into the edge Worker.
      const libsqlPkg = ['@libsql', 'client'].join('/');
      const drizzleLibsqlPkg = ['drizzle-orm', 'libsql'].join('/');
      const [{ createClient }, { drizzle: drizzleLibsql }] = await Promise.all([
        import(/* webpackIgnore: true */ libsqlPkg),
        import(/* webpackIgnore: true */ drizzleLibsqlPkg),
      ]);

      const forceLocal = process.env.NEXUS_LOCAL_DB === '1';
      const isTurso = !forceLocal && !!process.env.TURSO_DATABASE_URL;

      const client = createClient(
        isTurso
          ? {
              url: process.env.TURSO_DATABASE_URL!,
              authToken: process.env.TURSO_AUTH_TOKEN,
            }
          : {
              url: `file:${process.env.DATABASE_PATH || './data/nexus.db'}`,
            }
      );

      for (const stmt of BOOTSTRAP_STATEMENTS) {
        await client.execute(stmt);
      }

      const info = await client.execute(`select name from pragma_table_info('captures')`);
      const cols = info.rows.map((r: Record<string, unknown>) => String(r.name));
      if (!cols.includes('projects')) {
        await client.execute(
          `ALTER TABLE captures ADD COLUMN projects TEXT NOT NULL DEFAULT '[]'`
        );
        if (cols.includes('project')) {
          await client.execute(
            `UPDATE captures SET projects = json_array(project) WHERE project IS NOT NULL AND projects = '[]'`
          );
        }
      }
      if (!cols.includes('author')) {
        await client.execute(`ALTER TABLE captures ADD COLUMN author TEXT`);
      }
      if (!cols.includes('og_image')) {
        await client.execute(`ALTER TABLE captures ADD COLUMN og_image TEXT`);
      }
      if (!cols.includes('meta')) {
        await client.execute(
          `ALTER TABLE captures ADD COLUMN meta TEXT NOT NULL DEFAULT '{}'`
        );
      }
      if (!cols.includes('touched_at')) {
        await client.execute(`ALTER TABLE captures ADD COLUMN touched_at INTEGER`);
      }

      return drizzleLibsql(client, { schema }) as unknown as NexusDb;
    })();
  }
  return localDbPromise;
}

/**
 * Dual-runtime Drizzle database handle:
 * - Cloudflare Workers prod: native Cloudflare D1 binding (`env.DB`)
 * - Local dev / acceptance (`NEXUS_LOCAL_DB=1`): local file SQLite via `@libsql/client`
 */
export async function getDb(): Promise<NexusDb> {
  const d1 = await tryGetCloudflareD1();
  if (d1) {
    await ensureD1Tables(d1);
    return drizzleD1(d1, { schema }) as unknown as NexusDb;
  }
  return getLocalOrLibsqlDb();
}
