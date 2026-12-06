# Architecture
Last updated: 2026-12-07

## Overview
Next.js 16.5 App Router (TS strict, Tailwind v4) deployed natively on **Cloudflare Workers** (`https://nexus.deepbluedodo.com`, fallback `https://nexus.laqy69.workers.dev`) via `@opennextjs/cloudflare` and backed by **Cloudflare D1** (`nexus-db`), with local SQLite (`NEXUS_LOCAL_DB=1`) for dev/acceptance, paired with a native SwiftUI iOS App + Share Sheet Extension (`ios/Nexus/`), local Ollama batch digester (`scripts/nexus-digest.mjs`), SecondBrainOS pull CLI (`scripts/nexus-pull.mjs`), and universal agent CLI + global Agent Skill (`scripts/nexus-cli.mjs`, `skills/nexus/SKILL.md`).

## Key components

| Piece | Path | Notes |
|---|---|---|
| Cloudflare config | `wrangler.jsonc`, `open-next.config.ts` | Worker `nexus`, D1 binding `DB` (`nexus-db`), `nodejs_compat`, `npm run cf:deploy` |
| Dual DB client | `src/lib/db/index.ts` | `drizzle-orm/d1` on Cloudflare Workers; dynamic `@libsql/client` when `NEXUS_LOCAL_DB=1` |
| Schema & queries | `src/lib/db/{schema,queries}.ts` | D1-compatible queries (`captures`, `projects`), SQL LIKE search, duplicate detection, 30d+ dusty sweep |
| Harvesters (\$0) | `src/lib/scraper/{twitter,github,index,fallback,jina,firecrawl}.ts` + `src/lib/harvest/index.ts` | FixTweet (+ embedded GitHub repo lookup), GitHub REST API, OpenGraph/Jina, lexicon detector, rule-based tags & project hints |
| AI Digest & Ask | `src/lib/ai/{provider,enrich,ask,prompts,ollama,openrouter,openai}.ts` | Ollama → DeepSeek V4 Flash → Gemma Free → GPT-4o Mini; single enrich, batch `/api/digest`, one-shot `/api/ask` |
| WebGL2 Liquid Engine | `src/components/studio/LiquidPourCanvas.tsx` | GLSL ES 3.00 domain-warped FBM liquid acrylic pour + birefringent phase interference (`prism` & `velvet`), pointer drift + capture wave pulse |
| 4-World Studio UI | `src/components/studio/` + `src/app/globals.css` + `public/fonts/OpenRunde-*.woff2` | `Liquid Prism`, `Velvet Pour`, `X Signal`, `Porcelain Glass`; `Stream`, `The Cupboard`, `Constellation`, `⌘K` Command Overlay, `Dusty Sweep` |
| CLIs & Skill | `scripts/{nexus-pull,nexus-digest,nexus-cli,migrate-turso-to-d1}.mjs` + `skills/nexus/SKILL.md` | Zero-dep Node >= 18 CLIs; skill mirrored globally at `~/.agents/skills/nexus/SKILL.md` |
| Native iOS App | `ios/Nexus/` + `ios/MAC_HANDOFF.md` | XcodeGen `project.yml`, SwiftUI app + `NexusShareExtension`, App Group offline queue, 4 matching skins |

## Conventions
- Local dev & `scripts/acceptance.mjs` MUST run with `NEXUS_LOCAL_DB=1` so they use throwaway SQLite rather than remote DBs.
- Production deploys via `npm run cf:deploy` (Cloudflare Workers + D1); secrets managed via `wrangler secret`.
