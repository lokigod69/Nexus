# Decisions
Newest first. Superseded decisions are marked, never deleted.

## 2026-12-07 — Migrate off Vercel + Turso onto Cloudflare Workers + Cloudflare D1 (`nexus-db`)
**Status:** active (supersedes the 2026-07-11 Vercel + Turso hosting setup)
**Decision:** Deployed Nexus directly on Cloudflare Workers via `@opennextjs/cloudflare` (`wrangler.jsonc`, `open-next.config.ts`) bound to Cloudflare D1 `nexus-db` (`277ca961-5f9b-4275-bb75-15fa8e8f060a`). `src/lib/db/index.ts` uses `drizzle-orm/d1` in production and runtime-dynamic `@libsql/client` locally when `NEXUS_LOCAL_DB=1` (avoiding OpenNext Windows symlink traps).
**Why:** Every other studio project already lives on Cloudflare Workers + D1 under the user's account; Turso is simply external SQLite and Vercel was pure legacy inertia. Unifying on Cloudflare eliminates two redundant vendors and gives instant Wrangler deploys from CLI.

## 2026-12-07 — Primed v3.5 visual worlds: WebGL2 Liquid Prism, Velvet Pour, X Signal, Porcelain Glass (OpenRunde)
**Status:** active (supersedes the Round 01 Obsidian/Washi/Phosphor skins from earlier today)
**Decision:** Dropped flat dark charcoal, beige paper, and retro green dither skins after owner critique ("worse than basic"). Built `LiquidPourCanvas.tsx` (WebGL2/GLSL ES 3.00 domain-warped FBM acrylic pour + birefringent phase interference) behind VisionOS crystal-glass cards (`prism` & `velvet`), an authentic OLED `#000000` X.com timeline mode (`x`), and elevated `porcelain` Constellation — all locked on self-hosted `OpenRunde` (`0px` shift on skin switch).
**Why:** Owner wants artful color-expressionist liquid-pour glossy transparency alongside X.com feed velocity and Porcelain Constellation clarity — never generic minimalist SaaS themes.

## 2026-12-07 — Two-stage ingestion: free zero-LLM harvest on capture + deferred local Ollama / on-demand batch Digest
**Status:** active (evolves the 2026-07-11 auto-enrich-everything flow)
**Decision:** Default captures save with `skipEnrich: true` and immediately run deterministic zero-LLM harvesting (`POST /api/captures/[id]/harvest` — FixTweet for X + embedded GitHub links, GitHub REST API, OpenGraph/Jina, lexicon detection, rule-based tags & project-registry matching). AI digestion runs on-demand per item, via batch `POST /api/digest`, or locally via `scripts/nexus-digest.mjs` (`npm run digest`) on the user's MacBook Pro / Mac mini running Ollama, which pulls undigested captures and `PATCH`es clean metadata back over HTTPS.
**Why:** Many quick mobile captures get deleted later; paying LLM tokens or hitting 429s on save broke the habit, while v2.3's raw save didn't even fetch titles/metadata. Pulling from a local Ollama worker eliminates both cloud spend and fragile Vercel-to-laptop tunnels.
**Rejected:** Mandatory cloud LLM call on every capture; exposing local Ollama over a public tunnel to Vercel.

## 2026-12-07 — Single-surface 4-skin Studio (Stream, Cupboard, 2D Constellation) locked via Design OS
**Status:** active (supersedes the single-theme dark 3-page v2.3 UI layout)
**Decision:** Replaced separate form-heavy `/`, `/inbox`, and `/library` screens with a unified single-surface Studio (`Stream`, `The Cupboard`, `Constellation`) + `⌘K` Command Overlay + 30d+ Dusty Sweep across 4 curated skins (`Obsidian Nocturne`, `Washi Paper`, `Porcelain Glass`, `Phosphor Archive`) back-engineered from 5 inspected Design OS renders (`design/DESIGN_SPEC.md`). Constellation is a pure deterministic 2D SVG map over drawers and tags — zero embeddings, zero 3D WebGL bloat.
**Why:** User prioritizes visual calm, progressive disclosure (controls hidden until hover/focus/tap), skin variety, and effortless decluttering without relapsing into v1's 16k-LOC 3D UMAP reactor.
**Rejected:** Embeddings/UMAP 3D visualization (banned by SecondBrainOS protocol & v1 failure); permanently visible card action toolbars.

## 2026-12-07 — Native iOS SwiftUI App + Share Extension over PWA share_target
**Status:** active
**Decision:** Scaffolded a native SwiftUI iOS app + `NexusShareExtension` (`ios/Nexus/`, XcodeGen manifest) backed by `mynexus.lol`'s REST API, sharing credentials, cached project drawers, skins, and an offline capture queue via App Group `group.lol.mynexus.shared`.
**Why:** iOS Safari does not support Web Share Target (`manifest.webmanifest` `share_target` only works on Android). The user has a Mac, Xcode, and Apple Developer account, making a native Share Extension the cleanest 1-tap X-to-Nexus path that works anywhere (including offline).
**Rejected:** Relying on iOS PWA `share_target` (unsupported by Safari); AirDrop-only capture (fails away from Mac mini).

## 2026-12-07 — Ecosystem Context Drop API (`/api/context`) + Universal CLI & Agent Skill
**Status:** active
**Decision:** Added `GET /api/context` (returning token-efficient Markdown or JSON), 1-click "Copy for Agent / Samantha" on every capture and drawer, `POST /api/captures/[id]/noosphere`, `scripts/nexus-cli.mjs`, and `skills/nexus/SKILL.md`.
**Why:** Bridges Nexus cleanly to Samantha (Context Drop), Noosphere, Claude Code, Antigravity, and Codex without introducing a heavy MCP server or cross-CLI lock-in.

## 2026-07-12 — Selectable enrichment model, client-side preference only
**Status:** active
**Decision:** added DeepSeek V4 Flash + DeepSeek V4 Pro (OpenRouter) to MODEL_REGISTRY;
`GET /api/models` exposes credential-gated options; `POST .../enrich` takes optional
`{modelId}` and, when given, tries ONLY that model (no fallback masking). The choice lives
in browser localStorage (`nexus-model`), not a DB/settings row.
**Why:** user wants to A/B which model writes the best summaries before committing; a forced
single-attempt call is the only way a comparison is honest — if it silently fell back to
gpt-4o-mini on failure, the user couldn't tell which model actually answered. Client-side
storage because this is a personal testing knob, not a durable product setting worth a
migration; "Auto" (the existing fallback chain) stays the default for everyone else.
**Rejected:** a server-side settings table (v1 pattern, explicitly dropped in the v2 rebuild
decision below — reintroducing it for a temporary comparison knob isn't worth the weight).

## 2026-07-12 — Ask Nexus: SQL retrieval + one completion, scoped to captures only
**Status:** active
**Decision:** POST /api/ask retrieves candidates with plain SQL (recent 15 ∪ keyword LIKE,
cap 30), sends ONE completion (same fallback chain as enrich) that must answer only from the
provided captures and cite reference ids; AI failure → 502, never a fabricated answer. No
embeddings, no conversation history, no streaming. Ask covers captures only — project memory
files live on the user's disk, which the cloud app cannot read.
**Why:** the user's real questions ("where did I put X?", "is this link still relevant?") are
answerable from capture metadata; PROTOCOL.md §10 forbids RAG machinery; single-shot keeps
cost and complexity near zero at personal scale. Deep project chat belongs to Claude Code
inside each project.
**Rejected:** embeddings/vector search (banned + unnecessary at this scale), persistent chat
threads (v1's conductor died of exactly this weight).

## 2026-07-12 — Multi-target routing via projects[] column (additive migration)
**Status:** active (supersedes the single `project` column from 2026-07-11)
**Decision:** `captures.projects` TEXT JSON array replaces `project`; migration is additive —
PRAGMA-guarded ALTER ADD + json_array backfill; the legacy column is never dropped. Pull
writes one raw file per target; a capture is acked only after ALL targets are written.
**Why:** one capture legitimately belongs to several brains (user's case: a design skill
relevant to two apps). Additive migration because prod Turso already held live v2.0 rows.
**Rejected:** a deliveries junction table (over-modeled for the scale), destructive
rename/drop (prod risk for zero benefit).

## 2026-07-12 — Keep Nexus an inbox, not a knowledge base (with Library as the memory view)
**Status:** active
**Decision:** the answer to "is this my second brain with chat?" is: Nexus is the front door
and the receipts drawer (Library = full history + search + where-it-went trails), the brains
themselves stay markdown-on-disk read by agents. Delete is exposed everywhere but only
affects Nexus's records; delivered raw/ files stay unless removed in the project itself.
**Why:** the protocol's whole premise — plain files any agent can read — would be undermined
by a parallel queryable store; the Library + Ask cover the genuine "where/what did I capture"
needs without rebuilding v1.

## 2026-07-11 — Runtime AI fallback chain for enrichment
**Status:** active
**Decision:** `enrichCapture` walks Ollama → OpenRouter free → gpt-4o-mini at runtime per call;
a provider error OR unparseable response falls through to the next model.
**Why:** the free OpenRouter model 429'd in three separate runs — with config-time selection
only, default config meant every enrichment failed. Amended into docs/SPEC.md same day.
**Rejected:** retry-same-model (free tier stays rate-limited), queueing (overkill at capture volume).

## 2026-07-11 — Acceptance test is the canonical spec
**Status:** active
**Decision:** `scripts/acceptance.mjs` > `src/types/index.ts` > `docs/SPEC.md`, in that order,
whenever they disagree. Implementation was delegated to two parallel subagents against this
contract (backend+CLI, frontend), with hard file boundaries; architect reviewed and signed off.
**Why:** delegation-protocol discipline — prose describes intent, the runnable test defines done.
Both delegations passed with zero functional rework.

## 2026-07-11 — Cloud inbox + local pull (not direct disk writes)
**Status:** active
**Decision:** captures live in Turso with a status lifecycle (inbox → routed → delivered /
archived); a zero-dependency local CLI (`npm run pull`) syncs the registry up from
SecondBrainOS/PROJECTS.md and writes routed captures into each project's `memory/raw/`.
**Why:** the cloud app can't reach D:\CODING; the brains' ground truth must stay plain files
on disk. The registry is synced upward so routing suggestions know the real project list.
**Rejected:** local-only app (loses phone capture — the main point), GitHub-API writes into
repos (heavier, couples Nexus to git hosting).

## 2026-07-11 — v2 keeps exactly two tables and never touches v1 data
**Status:** active
**Decision:** new `captures` + `projects` tables; the v1 tables (`signals`, `tags`, …) in the
same Turso DB are never DROPped or ALTERed.
**Why:** v1 data is the user's history; deleting it is not the rebuild's call to make.
Migration/export is an open question in STATE.md.

## 2026-07-11 — Rebuild as the Second Brain capture layer; delete v1 machinery
**Status:** active (supersedes all v1 architecture decisions below)
**Decision:** tear v1 down to a skeleton (kept: scraper lib, AI provider pattern, middleware
auth, Turso client) and rebuild as a two-screen capture app. No embeddings, UMAP, 3D universe,
triage, timeline, chat, conductor, or enrichment plugins.
**Why:** SecondBrainOS/PHASE2.md verdict — v1 was "the right instinct pointed at the wrong
layer": an ingestion app with no memory protocol underneath, which is why it went stale. With
17 project brains live, the protocol now defines where ingested things go; Nexus only needs
to be a beautiful front door to `memory/raw/`. Protocol §10 explicitly forbids RAG machinery.
**Rejected:** incremental slim-down of v1 (16k LOC of coupled machinery; rebuild was cheaper
and cleaner), a fresh repo (would orphan the wired-up Vercel project + Turso env).

## 2026-07-11 — Design: Apple fluid-interface rules + taste anti-slop + cuelume
**Status:** active
**Decision:** binding design contract in docs/SPEC.md — dark warm neutrals (#08080d family),
one amber accent (oklch 0.78 0.14 75), Outfit + JetBrains Mono, `motion` springs (damping 1.0
default, bounce only on commit exits), full reduced-motion fallbacks, cuelume sounds at exactly
three moments (capture press, enrich success, route tick) with a persisted mute.
**Why:** user asked for Apple-level cleanliness and wanted cuelume tested in a real project;
restraint (one accent, three sounds) is the actual Apple aesthetic.

## Pre-2026-07-11 (v1, superseded)
⚠️ superseded → see "Rebuild as the Second Brain capture layer" above.
v1 decisions (UMAP-from-embeddings 3D positions, Gemini 768-dim embeddings as BLOBs, signal
categories/status taxonomy, per-signal chat) are documented in `docs/v1/` and the git history
up to commit c165407.
