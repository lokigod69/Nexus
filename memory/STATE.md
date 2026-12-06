# Current State
Last updated: 2026-12-07

## What this is
Nexus v3.5 is the liquid-glass capture studio, visual Cupboard, and 2D Constellation front door for the Second Brain ecosystem — now running **100% natively on Cloudflare Workers + Cloudflare D1** (off Vercel and Turso). Zero-LLM instant harvesting on every capture (\$0), local Ollama or on-demand cloud batch Tidy & Digest, 4 primed non-basic skins with live WebGL2 fluid pour shaders, universal CLI + global Agent Skill, and a native iOS SwiftUI app + Share Sheet Extension with a ready-to-paste Mac agent handoff.

## Live in production right now (verified 2026-12-07)
- **Cloudflare Workers:** `https://nexus.deepbluedodo.com` (custom domain bound to Worker `nexus`, fallback `https://nexus.laqy69.workers.dev`, deployed via `@opennextjs/cloudflare`, password gate verified `401` unauth / `200` auth).
- **Cloudflare D1:** `nexus-db` (`277ca961-5f9b-4275-bb75-15fa8e8f060a`, APAC) — cleaned to 0 stale legacy project drawers so Cupboard shows only `Unsorted`, `General`, `Dusty · 30d+` until active projects are added via iOS `+ Drawer` or `PUT /api/projects`. Local dev/acceptance continues using SQLite via `NEXUS_LOCAL_DB=1`.
- **Secrets synced to Cloudflare Worker:** `NEXUS_PASSWORD`, `OPENROUTER_KEY`, `OPENAI_API_KEY`, `FIRECRAWL_API_KEY`.
- **4 Primed Non-Basic Visual Worlds (`OpenRunde` self-hosted typography, 0px layout shift):**
  1. **Liquid Prism (`prism`, default):** Live WebGL2/GLSL ES 3.00 color-expressionist pastel acrylic pour + birefringent thin-film interference (`LiquidPourCanvas.tsx`) swirling behind glossy VisionOS crystal-glass panels, rippling on capture.
  2. **Velvet Pour (`velvet`):** Midnight obsidian liquid bath infused with luminous pastel oil-on-water iridescent ribbons behind smoked crystal glass.
  3. **X Signal (`x`):** Pure OLED `#000000` 640px X.com timeline feed, circular avatars, bordered GitHub repo preview cards, X-style composer + white `Capture` pill.
  4. **Porcelain Glass (`porcelain`):** Gallery alabaster micro-dot grid + optical sapphire + 2D Bezier Constellation star map + frosted Inspector Panel.
- **Zero-LLM Harvest + Local Ollama Digest + Bridges:** `POST /api/captures/[id]/harvest`, `POST /api/digest`, `GET /api/context` (Samantha Context Drop), `GET/POST /api/captures/sweep` (30d+ decay), `POST /api/captures/[id]/noosphere`, `npm run digest` (`scripts/nexus-digest.mjs`), `npm run nexus` (`scripts/nexus-cli.mjs`), `npm run pull`.
- **Global Skill installed:** `C:\Users\micha\.agents\skills\nexus\SKILL.md` (and tracked in `skills/nexus/SKILL.md`).
- **Native iOS SwiftUI + 120Hz Metal App + Share Extension:** `ios/Nexus/` (`com.deepbluedodo.nexus`, `com.deepbluedodo.nexus.share`, App Group `group.com.deepbluedodo.nexus`, Team `ZL69STWQHV`) — 120Hz `LiquidPour.metal`, VisionOS glass Stream/Cupboard/Settings, interactive 2D Bezier Constellation star map, keyboard-safe Share Sheet Extension, and 1024px Metal iridescent liquid-orb app icon. Installed & launched on Michael's iPhone 16 Pro (`57f6d47`).
- **Verified:** `npx tsc --noEmit` clean, `opennextjs-cloudflare build` & `deploy` clean, **98/98** acceptance checks PASS (`NEXUS_LOCAL_DB=1`), live browser QA PASS across all 4 skins + desktop `1440×900` + mobile `390×844` (zero console/WebGL errors, zero overlap), iOS Debug Simulator + signed Release ARM64 device builds clean (0 errors/0 warnings) + visual Simulator QA PASS across all skins and views.

## Next actions
1. **iPhone first sign-in:** Open **Settings** in Nexus on iPhone → paste `NEXUS_PASSWORD` token (`https://nexus.deepbluedodo.com` is default) → **Save** → pin **Nexus** in the iOS Share Sheet from X.
2. **Local CLI default (optional):** Run `setx NEXUS_URL "https://nexus.deepbluedodo.com"` on Windows so `npm run pull` / `npm run digest` / `npm run nexus` hit Cloudflare by default.
3. **Local Ollama digest:** Run `npm run digest -- --url https://nexus.deepbluedodo.com` whenever your MacBook Pro / Mac mini is running Ollama.
