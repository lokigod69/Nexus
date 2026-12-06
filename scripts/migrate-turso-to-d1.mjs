#!/usr/bin/env node
// One-shot migration helper: copies live `captures` and `projects` rows from
// legacy Turso (.env.local) into Cloudflare D1 (`nexus-db`) via Wrangler.
// Never prints secrets. Safe to re-run (uses INSERT OR IGNORE).

import { existsSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { spawnSync } from 'node:child_process';
import { createClient } from '@libsql/client';

function loadEnvLocal() {
  const envPath = join(process.cwd(), '.env.local');
  if (!existsSync(envPath)) return {};
  const map = {};
  for (const line of readFileSync(envPath, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
    if (!m) continue;
    let val = m[2].trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    map[m[1]] = val;
  }
  return map;
}

function sqlVal(v) {
  if (v === null || v === undefined) return 'NULL';
  if (typeof v === 'number') return Number.isFinite(v) ? String(v) : 'NULL';
  return `'${String(v).replace(/'/g, "''")}'`;
}

async function main() {
  const env = { ...loadEnvLocal(), ...process.env };
  if (!env.TURSO_DATABASE_URL) {
    console.log('No TURSO_DATABASE_URL found in .env.local — nothing to migrate.');
    return;
  }

  const client = createClient({
    url: env.TURSO_DATABASE_URL,
    authToken: env.TURSO_AUTH_TOKEN,
  });

  const [capRes, projRes] = await Promise.all([
    client.execute('SELECT * FROM captures'),
    client.execute('SELECT * FROM projects'),
  ]);

  console.log(`Read ${capRes.rows.length} capture(s) and ${projRes.rows.length} project(s) from legacy Turso.`);

  const statements = [];

  for (const p of projRes.rows) {
    statements.push(
      `INSERT OR REPLACE INTO projects (slug, name, path, description, synced_at) VALUES (${sqlVal(p.slug)}, ${sqlVal(p.name)}, ${sqlVal(p.path)}, ${sqlVal(p.description ?? '')}, ${sqlVal(Number(p.synced_at) || Math.floor(Date.now() / 1000))});`
    );
  }

  for (const c of capRes.rows) {
    const projectsJson =
      c.projects && String(c.projects).startsWith('[')
        ? String(c.projects)
        : c.project
          ? JSON.stringify([String(c.project)])
          : '[]';

    statements.push(
      `INSERT OR IGNORE INTO captures (id, kind, content, url, title, summary, takeaway, tags, suggested_project, suggested_reason, projects, status, enrich_status, extract, source, author, og_image, meta, created_at, touched_at, routed_at, delivered_at) VALUES (${[
        sqlVal(c.id),
        sqlVal(c.kind),
        sqlVal(c.content),
        sqlVal(c.url),
        sqlVal(c.title),
        sqlVal(c.summary),
        sqlVal(c.takeaway),
        sqlVal(c.tags ?? '[]'),
        sqlVal(c.suggested_project),
        sqlVal(c.suggested_reason),
        sqlVal(projectsJson),
        sqlVal(c.status ?? 'inbox'),
        sqlVal(c.enrich_status ?? 'done'),
        sqlVal(c.extract),
        sqlVal(c.source),
        sqlVal(c.author ?? null),
        sqlVal(c.og_image ?? null),
        sqlVal(c.meta ?? '{}'),
        sqlVal(Number(c.created_at) || Math.floor(Date.now() / 1000)),
        sqlVal(c.touched_at ?? c.created_at ?? null),
        sqlVal(c.routed_at ?? null),
        sqlVal(c.delivered_at ?? null),
      ].join(', ')});`
    );
  }

  if (statements.length === 0) {
    console.log('Nothing to import.');
    return;
  }

  const tmpSql = join(tmpdir(), `nexus-d1-migrate-${Date.now()}.sql`);
  writeFileSync(tmpSql, statements.join('\n') + '\n', 'utf8');

  try {
    const run = spawnSync(
      process.platform === 'win32' ? 'npx.cmd' : 'npx',
      ['wrangler', 'd1', 'execute', 'nexus-db', '--remote', '--file', tmpSql, '--yes'],
      { stdio: 'inherit', shell: process.platform === 'win32' }
    );
    if (run.status !== 0) {
      throw new Error(`wrangler d1 execute exited with code ${run.status}`);
    }
    console.log(`Successfully migrated ${capRes.rows.length} captures + ${projRes.rows.length} projects into Cloudflare D1 (nexus-db)!`);
  } finally {
    try { unlinkSync(tmpSql); } catch { /* ignore */ }
  }
}

main().catch((err) => {
  console.error('Migration failed:', err.message);
  process.exit(1);
});
