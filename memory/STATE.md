# Current State
Last updated: 2026-12-07

## What this is
Nexus v3.5 is the liquid-glass capture studio, visual Cupboard, and 2D Constellation front door for the Second Brain ecosystem — now running **100% natively on Cloudflare Workers + Cloudflare D1** (off Vercel and Turso). Zero-LLM instant harvesting on every capture (\$0), local Ollama or on-demand cloud batch Tidy & Digest, 4 primed non-basic skins with live WebGL2 fluid pour shaders, universal CLI + global Agent Skill, and a native iOS SwiftUI app + Share Sheet Extension with a ready-to-paste Mac agent handoff.

## Live in production right now (verified 2026-12-07)
- **Cloudflare Workers:** `https://nexus.laqy69.workers.dev` (deployed via `@opennextjs/cloudflare`, 118ms startup, password gate verified `401` unauth / `200` auth).
- **Cloudflare D1:** `nexus-db` (`277ca961-5f9b-4275-bb75-15fa8e8f060a`, APAC) — all 22 projects + live capture migrated cleanly from legacy Turso (`scripts/migrate-turso-to-d1.mjs`). Local dev/acceptance continues using SQLite via `NEXUS_LOCAL_DB=1`.
- **Secrets synced to Cloudflare Worker:** `NEXUS_PASSWORD`, `OPENROUTER_KEY`, `OPENAI_API_KEY`, `FIRECRAWL_API_KEY`.
- **4 Primed Non-Basic Visual Worlds (`OpenRunde` self-hosted typography, 0px layout shift):**
  1. **Liquid Prism (`prism`, default):** Live WebGL2/GLSL ES 3.00 color-expressionist pastel acrylic pour + birefringent thin-film interference (`LiquidPourCanvas.tsx`) swirling behind glossy VisionOS crystal-glass panels, rippling on capture.
  2. **Velvet Pour (`velvet`):** Midnight obsidian liquid bath infused with luminous pastel oil-on-water iridescent ribbons behind smoked crystal glass.
  3. **X Signal (`x`):** Pure OLED `#000000` 640px X.com timeline feed, circular avatars, bordered GitHub repo preview cards, X-style composer + white `Capture` pill.
  4. **Porcelain Glass (`porcelain`):** Gallery alabaster micro-dot grid + optical sapphire + 2D Bezier Constellation star map + frosted Inspector Panel.
- **Zero-LLM Harvest + Local Ollama Digest + Bridges:** `POST /api/captures/[id]/harvest`, `POST /api/digest`, `GET /api/context` (Samantha Context Drop), `GET/POST /api/captures/sweep` (30d+ decay), `POST /api/captures/[id]/noosphere`, `npm run digest` (`scripts/nexus-digest.mjs`), `npm run nexus` (`scripts/nexus-cli.mjs`), `npm run pull`.
- **Global Skill installed:** `C:\Users\micha\.agents\skills\nexus\SKILL.md` (and tracked in `skills/nexus/SKILL.md`).
- **Native iOS SwiftUI App + Share Extension:** `ios/Nexus/` (4 matching skins + App Group offline queue) + copy-pasteable Mac agent handoff in `ios/MAC_HANDOFF.md`.
- **Verified:** `npx tsc --noEmit` clean, `opennextjs-cloudflare build` & `deploy` clean, **98/98** acceptance checks PASS (`NEXUS_LOCAL_DB=1`), live browser QA PASS across all 4 skins + desktop `1440×900` + mobile `390×844` (zero console/WebGL errors, zero overlap).

## Next actions
1. **Optional custom domain on Cloudflare:** Attach `nexus.deepbluedodo.com` (already a Cloudflare zone) or move `mynexus.lol` nameservers from Porkbun → Cloudflare to retire the old Vercel deployment completely, then run `setx NEXUS_URL "https://nexus.laqy69.workers.dev"` (or your custom domain).
2. **Mac iOS build:** Paste the prompt in `ios/MAC_HANDOFF.md` to your Mac agent to compile, sign, and install the native SwiftUI Share Extension onto your iPhone.
3. **Local Ollama digest:** Run `npm run digest -- --url https://nexus.laqy69.workers.dev` whenever your MacBook Pro / Mac mini is running Ollama.
