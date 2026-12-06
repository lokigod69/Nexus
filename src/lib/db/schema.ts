import { sqliteTable, text, integer } from 'drizzle-orm/sqlite-core';
import { sql } from 'drizzle-orm';

// ============================================================
// Captures — core Nexus entity (mirrors Capture in src/types).
// Additive v3 columns (author, og_image, meta, touched_at) are
// backfilled safely via PRAGMA-guarded ALTER TABLE in index.ts.
// Legacy v1 tables and v2.0 `project` column are never dropped.
// ============================================================

export const captures = sqliteTable('captures', {
  id: text('id')
    .primaryKey()
    .default(sql`(lower(hex(randomblob(8))))`),
  kind: text('kind').notNull(), // 'url' | 'text'
  content: text('content').notNull(), // verbatim paste, never rewritten
  url: text('url'),
  title: text('title'),
  summary: text('summary'),
  takeaway: text('takeaway'),
  tags: text('tags').notNull().default('[]'), // JSON string[]
  suggestedProject: text('suggested_project'),
  suggestedReason: text('suggested_reason'),
  // v2.1: multi-target routing. JSON string[] of confirmed project slugs.
  projects: text('projects').notNull().default('[]'),
  status: text('status').notNull().default('inbox'), // inbox | routed | delivered | archived
  enrichStatus: text('enrich_status').notNull().default('pending'), // pending | done | failed | skipped
  extract: text('extract'),
  source: text('source'),
  // v3: deterministic harvest + decay hygiene metadata (additive)
  author: text('author'),
  ogImage: text('og_image'),
  meta: text('meta').notNull().default('{}'), // JSON CaptureMeta
  createdAt: integer('created_at')
    .notNull()
    .default(sql`(unixepoch())`),
  touchedAt: integer('touched_at'),
  routedAt: integer('routed_at'),
  deliveredAt: integer('delivered_at'),
});

// ============================================================
// Projects — synced SecondBrainOS registry (mirrors BrainProject).
// Full-replace on PUT /api/projects.
// ============================================================

export const projects = sqliteTable('projects', {
  slug: text('slug').primaryKey(),
  name: text('name').notNull(),
  path: text('path').notNull(),
  description: text('description').notNull().default(''),
  syncedAt: integer('synced_at').notNull(),
});
