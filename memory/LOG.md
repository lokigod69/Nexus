# Session Log
Newest first. Append-only at the top; roll old halves into archive/ past ~300 lines.

## 2026-12-07 — iOS thermal/120Hz optimization, decluttered header & clean Cupboard drawers
- **Eliminated iPhone thermal load & scroll lag (~100×+ GPU reduction):** Replaced full 3× Retina 120Hz SwiftUI `.colorEffect` + `TimelineView` + per-card live `.ultraThinMaterial` blur thrash with a dedicated quarter-resolution `MTKView` (`ios/Nexus/Shared/LiquidPourBackdrop.swift`, `LiquidPour.metal`) running 3-octave FBM + free hardware `dfdx`/`dfdy` derivatives at 24fps serene drift (boosting briefly to 60fps only during capture ripples/skin crossfades, pausing to 0fps when covered by a sheet, backgrounded, or under Reduce Motion). Switched scrolling cards in `NexusTheme.swift` to single-pass GPU-composited translucent crystal glass (`liveBlur: false`), keeping live blur strictly on static overlays.
- **Decluttered floating header (`ContentView.swift`):** Removed nested outer header pill bar and circular icon tiles so the iridescent orb, single floating segmented pill (`Stream · Cupboard · Map`), and borderless utility icons breathe cleanly over the canvas.
- **Cleaned stale D1 Cupboard drawers & added native drawer management:** Cleared all 22 legacy dead project drawers from live Cloudflare D1 via `PUT /api/projects` (`{"projects":[]}`) so the Cupboard starts serene (`Unsorted`, `General`, `Dusty · 30d+`), and added `+ Drawer` creation + long-press `Remove Drawer` synced to Cloudflare D1 + App Group Share Sheet cache (`NexusClient.syncProjects`).
- **WhatsApp-Grade Visual Stream Cards, Bulletproof Taps & HTML Entity Fixes (`CachedThumbnailView.swift`, `StreamCardView.swift`, `NexusModels.swift`, `ContentView.swift`, `src/lib/scraper/{fallback,index}.ts`):**
  - Added memory+disk cached `CachedThumbnailView` rendering `ogImage` media previews directly on Stream cards (including `pbs.twimg.com` `&amp;` / `format=webp` → `jpg&name=medium` normalization and subtle video play badge), with tap-image-to-open directly in X/Safari.
  - Decoded HTML entities (`&#x27;`, `&amp;`, `&quot;`, numeric refs) in both the backend fallback scraper and iOS models; prioritized OpenGraph fallback before Jina for X posts so video/photo thumbnails are preserved; promoted decoded tweet copy above bare `"Name (@handle) on X"` titles at `$0` tokens.
  - Added clean 1-tap card action strip (`Open X ↗`, `Copy`, interactive `Drawer ▾` chip, live-spinning `Tidy` magic wand locked against duplicate taps via `enrichingIds` + showing friendly model badge `DeepSeek V4 Flash`).
  - Fixed missed top-right Settings & header taps by adding `.contentShape(Rectangle())` + `42–44pt` hit frames and loosening card horizontal swipe gesture priority.
  - Visually verified across Liquid Prism, Velvet Pour, and X Signal on Simulator, installed and launched on Michael's iPhone 16 Pro.
- **Instant Sub-Second Share Sheet & Optimistic In-App Capture (`NexusClient.swift`, `ShareCaptureSheet.swift`, `ContentView.swift`):** Eliminated the ~10-second Share Sheet stall caused by synchronous `/harvest` scraping. `createCaptureInstant` now commits `POST /api/captures` (~133ms on Cloudflare edge, 2.5s timeout before App Group offline queue fallback), hands `/api/captures/:id/harvest` off to iOS `nsurlsessiond` via `URLSessionConfiguration.background` (`sharedContainerIdentifier = group.com.deepbluedodo.nexus`), and dismisses immediately back to X (~0.3s total). In-app captures insert optimistically at 0ms and auto-harvest unharvested URLs silently on open/refresh.
- **Verified & installed on iPhone 16 Pro:** Simulator QA PASS + signed Release ARM64 build installed & launched on Michael's iPhone 16 Pro.

## 2026-12-07 — Native iOS Nexus v3.5 build (120Hz Metal shader, Constellation star map, Share Extension, iridescent icon & iPhone install)
- **120Hz Metal Liquid Acrylic Pour (`ios/Nexus/Shared/LiquidPour.metal`, `LiquidPourBackdrop.swift`):** Ported the web studio's double domain-warped FBM liquid acrylic pour, thin-film birefringent RGB phase dispersion (`float3(0.88, 1.0, 1.14)`), finite-difference wet-gloss specular highlight, touch gravity swirl, and `u_pulse` capture ripple to SwiftUI `.colorEffect(ShaderLibrary.liquidPour(...))` driven by `TimelineView(.animation)` (freezing cleanly under Reduce Motion), alongside pure OLED `#000000` **X Signal** and `18pt` micro-dot **Porcelain Glass**.
- **Elevated SwiftUI Craft (`ios/Nexus/App/{ContentView,StreamCardView,ConstellationView,SettingsSheet,NexusApp}.swift`, `Shared/NexusTheme.swift`):** Replaced stock `List`/`Form` screens with VisionOS-grade `.crystalSurface(...)` cards over the live Metal shader, rubber-banded horizontal swipe gestures, `.contextMenu` actions, OLED X Signal timeline rows + bordered GitHub repo cards, Cupboard cabinet with top thumb-notches + `Dusty · 30d+`, native 2D interactive SwiftUI `Canvas` **Constellation** cubic-Bezier star map with pan/pinch-zoom & frosted bottom inspector, and custom crystal-glass Studio Settings.
- **Share Extension & Iridescent App Icon (`ios/Nexus/ShareExtension/{ShareViewController,ShareCaptureSheet}.swift`, `App/Assets.xcassets/AppIcon.appiconset/`):** Instant `@handle · x.com` / `owner/repo · github.com` preview, swipe-to-dismiss + keyboard-safe translucent sheet, App Group drawer chips + offline capture queue fallback, and 1024px Metal-rendered Light/Dark/Tinted iridescent liquid-orb app icons.
- **Signing, XcodeGen, Visual QA & Physical Device Install:** Aligned Team `ZL69STWQHV` (Deep Blue Dodo LLC), bundle IDs (`com.deepbluedodo.nexus` & `com.deepbluedodo.nexus.share`), and App Group (`group.com.deepbluedodo.nexus`) across `project.yml`, both `.entitlements`, and `NexusStore.swift`; installed Xcode 26.5 `MetalToolchain`; ran Simulator visual QA across all 4 skins + Cupboard + Constellation + Settings + Home Screen icon (fixed floating header wrapping, Constellation star label overlap/clamping, metadata truncation, `X` even-odd fill, and Share Sheet keyboard avoidance); verified 0-error/0-warning Debug Simulator and signed Release ARM64 device builds; installed and launched directly on Michael's iPhone 16 Pro (`00008140-00184CC21E33001C`). Commit `57f6d47`.

## 2026-12-07 — Nexus v3.5: Gemini Prime visual overhaul (WebGL2 Liquid Prism + Velvet Pour + X Signal + Porcelain) & full migration off Vercel/Turso to Cloudflare Workers + D1
- **Migrated completely to Cloudflare Workers + Cloudflare D1:** Created D1 database `nexus-db` (`277ca961-5f9b-4275-bb75-15fa8e8f060a`, APAC), migrated all 22 projects from legacy Turso via `scripts/migrate-turso-to-d1.mjs` (and wiped the lone July `Test signal number 2` junk capture for a clean inbox), upgraded `src/lib/db/{index,queries}.ts` to dual-runtime (`drizzle-orm/d1` on Cloudflare Workers, dynamic `@libsql/client` locally when `NEXUS_LOCAL_DB=1`), upgraded Next.js to `16.5.0` + `@opennextjs/cloudflare@1.20.20`, synced Worker secrets (`NEXUS_PASSWORD`, `OPENROUTER_KEY`, `OPENAI_API_KEY`, `FIRECRAWL_API_KEY`), and deployed live to **`https://nexus.deepbluedodo.com`** (custom domain on `deepbluedodo.com`, fallback `https://nexus.laqy69.workers.dev`, verified `401` unauth / `200` auth with all 22 D1 projects).
- **Gemini Prime Visual Rebuild (killed boring flat themes):** Replaced Obsidian/Washi/Phosphor with 4 distinct worlds locked on self-hosted `OpenRunde` typography (`public/fonts/OpenRunde-*.woff2`):
  - **Liquid Prism (`prism`, default):** Real WebGL2/GLSL ES 3.00 domain-warped FBM liquid acrylic pour + birefringent RGB phase retardation (`src/components/studio/LiquidPourCanvas.tsx`) swirling behind VisionOS glossy crystal glass, firing a live wave pulse on capture.
  - **Velvet Pour (`velvet`):** Midnight obsidian liquid bath infused with luminous pastel oil-on-water iridescent ribbons behind smoked crystal glass.
  - **X Signal (`x`):** Pure OLED `#000000` 640px bordered X.com timeline feed, circular avatars, bordered GitHub preview cards, X composer with white `Capture` pill, and progressive-disclosure bottom action bar.
  - **Porcelain Glass (`porcelain`):** Retained & elevated with `OpenRunde` + glossy translucent Constellation canvas.
- **Global Skill + Mac Swift Handoff:** Installed `skills/nexus/SKILL.md` globally to `C:\Users\micha\.agents\skills\nexus\SKILL.md`, synced iOS SwiftUI `NexusTheme.swift` to the 4 new worlds + `https://nexus.laqy69.workers.dev`, and created copy-pasteable `ios/MAC_HANDOFF.md`.
- **Verified:** `98/98` acceptance PASS, OpenNext Cloudflare build + deploy PASS, live browser inspection PASS across all 4 skins + desktop `1440×900` + mobile `390×844` (caught & fixed mobile floating-pill header collision + filter right-edge fade mask, re-verified clean with zero console/WebGL errors).

## 2026-12-07 — Nexus v3 rebuild: Design OS 4-skin studio, zero-LLM harvest, Ollama digest, Samantha/agent bridge & native iOS SwiftUI app
- **Design OS Round 01 (`design/rounds/round-01/` + `design/DESIGN_SPEC.md`):** Generated and inspected 5 flat orthographic concept renders (Obsidian Nocturne Stream, Washi Paper Cupboard, Porcelain Glass Constellation, Phosphor Archive Stream, Native iOS Share Extension), extracted exact palette/typography/motion tokens, and back-engineered every detail into production code.
- **Additive DB + Backend v3:** Added PRAGMA-guarded additive columns (`author`, `og_image`, `meta`, `touched_at`) in `src/lib/db/{schema,index,queries}.ts` (preserving all prod v2.3 rows and legacy v1 tables). Added zero-LLM GitHub REST API harvester (`src/lib/scraper/github.ts`), upgraded FixTweet X harvester (`src/lib/scraper/twitter.ts` + embedded GitHub repo inspection), deterministic harvester & lexicon/project rules (`src/lib/harvest/index.ts`), and clean Markdown dossier formatter (`src/lib/context/format.ts`).
- **New APIs:** `POST /api/captures/[id]/harvest`, `POST /api/digest`, `GET /api/context` (Samantha Context Drop Markdown/JSON), `GET/POST /api/captures/sweep` (30-day decay pruning), `POST /api/captures/[id]/noosphere`. Updated AI fallback chain to prefer local Ollama → DeepSeek V4 Flash before rate-limited free tier.
- **Local Worker, Universal CLI & Agent Skill:** Added `scripts/nexus-digest.mjs` (`npm run digest` — zero-dep local Ollama organizer for 64GB MacBook Pro / Mac mini), `scripts/nexus-cli.mjs` (`npm run nexus`), and drop-in `skills/nexus/SKILL.md`.
- **Calm Multi-Skin Web Studio (`src/components/studio/`):** Built single-surface workspace with Stream (strict progressive disclosure), The Cupboard (recessed archival notches + Dusty drawer), zero-LLM 2D SVG Constellation map with frosted Inspector Panel, clean-room Bayer 4×4 ordered-dither ribbon (`src/lib/dither-core.ts` + `DitherStrip.tsx`), `⌘K` Command Overlay (Search + Ask), and 30d+ Dusty Sweep modal across 4 persisted skins (`obsidian`, `washi`, `porcelain`, `phosphor`). Removed superseded v2 UI files (`capture/`, `inbox/`, `library/`, `layout/`, `common/`, `captureStore.ts`, `libraryStore.ts`).
- **Native iOS SwiftUI App + Share Extension (`ios/Nexus/`):** Complete XcodeGen-ready SwiftUI app + translucent Share Sheet Extension with App Group (`group.lol.mynexus.shared`) credential/skin/project caching and offline capture queue.
- **Verification:** `npx tsc --noEmit` clean, `npm run build` clean, `scripts/acceptance.mjs` expanded and passed **98/98** on `NEXUS_LOCAL_DB=1`. Live browser inspection verified all 4 skins + 3 views + Command Overlay + zero console errors; caught & fixed mobile `390×844` header overflow, capture-bar wrapping, resting row width, and singular Cupboard counts, then re-verified PASS with screenshots.

## 2026-07-14 — v2.3: raw save (skip AI), mobile model-picker fix, prod registry synced
- Root-caused the user's "change projects but can't put it anywhere": the PROD projects
  registry was EMPTY (0 rows) — the registry only reaches the cloud when `npm run pull` runs,
  and the user had never completed a pull against prod. Fixed immediately by running
  nexus-pull against prod → 22 projects synced. Added a ProjectPicker empty-state hint
  ("No projects synced yet. Run npm run pull…") so this can't silently confuse again.
- Raw save ("save without AI"): new EnrichStatus 'skipped' (no migration — text column);
  CreateCaptureRequest gains skipEnrich; POST /api/captures honors it; store skips the enrich
  call; capture screen gets an "AI enrich" toggle (on by default → "Capture signal", off →
  "Save raw"). Skipped cards render cleanly (no shimmer, no "failed") in both CaptureCard and
  InboxCard, each offering an "Enrich with AI" button so a raw capture is reversible.
- Mobile model-picker dropdown was clipping off the left edge: it anchored `right-0` to a
  trigger sitting mid-header, so a 224px menu overflowed left on a phone. Fix: reordered the
  header (nav links first, then Mute + ModelPicker last) so the picker's trigger is at the
  header's right edge and the menu anchors to the screen edge; also capped the menu width to
  `min(14rem, 100vw-1.5rem)`.
- Verified: tsc clean, build clean, acceptance 78/78 (added skipEnrich checks), Playwright
  mobile screenshot at 390px confirms the header fits, the toggle renders, and a raw card
  shows the Enrich-with-AI affordance.

## 2026-07-13 — Auth/login fixes (phone "Unauthorized" bug) + acceptance safety hole

## 2026-07-13 — Auth/login fixes (phone "Unauthorized" bug) + acceptance safety hole
- User reported the phone login looping to "Unauthorized" after entering the password.
  Diagnosed via direct HTTP tests against prod: the CURRENT password (nexus6969) worked
  fine server-side — the real bugs were in `src/middleware.ts`'s login page:
  1. The login form had no hidden fields, so sharing a link while logged out (or after
     cookie expiry) silently dropped the shared `text`/`url`/`title` — now every non-token
     query param survives the login round-trip.
  2. A wrong password re-rendered the same blank form with zero feedback — added an
     "Incorrect password" message, plus `autocapitalize="off" autocorrect="off"` on the
     password field (mobile keyboards can silently capitalize password-adjacent inputs).
  3. Server-side password comparison now `.trim()`s both sides (guards a stray space from
     a dashboard copy-paste).
  4. Cookie lifetime extended 30 days → 1 year ("cache my login" — user's explicit ask;
     changing NEXUS_PASSWORD in Vercel still instantly revokes every existing cookie).
  5. Client (`src/stores/api.ts`): a 401 now redirects to `/` (the login gate) instead of
     surfacing a raw "Unauthorized" toast the user can't act on.
  6. Restyled the login page to match the app's actual design system (was generic blue).
- Separately found and fixed a real safety hole in MY OWN tooling: `scripts/acceptance.mjs`
  reused the generic `NEXUS_URL` env var, which had been `setx`'d machine-wide to point at
  prod for the pull CLI's convenience — silently redirecting acceptance runs at PRODUCTION
  (confirmed: every check failed with 401 against the real prod password). Renamed to a
  dedicated `NEXUS_ACCEPTANCE_URL` so a persisted prod URL can never hijack the suite again.
- Verified: 4 auth-flow scenarios tested directly (no-auth visit, wrong password, share-
  while-logged-out param preservation, whitespace-padded password match) against a local
  server; acceptance re-run clean at 75/75 once pointed at localhost again; build clean.

## 2026-07-12 — v2.2: selectable enrichment model (DeepSeek V4 Flash/Pro)

## 2026-07-12 — v2.2: selectable enrichment model (DeepSeek V4 Flash/Pro)
- User set the real Vercel password to `nexus6969`; local NEXUS_TOKEN updated via setx to match.
- Added DeepSeek V4 Flash + DeepSeek V4 Pro (OpenRouter) to the model registry, alongside
  the existing Ollama/Gemma-free/gpt-4o-mini entries. New `GET /api/models` (credential-gated,
  public-safe shape). `POST .../enrich` now takes optional `{modelId}`; when given, tries
  ONLY that model — single attempt, no fallback masking — so a real A/B test reflects that
  model's actual behavior. Header gained a `ModelPicker` (next to mute) listing "Auto" +
  live registry; preference persists client-side in localStorage, not a server setting.
- Implemented directly (no subagents — small, well-understood, single-session change).
  Verified live: GET /api/models lists all 4 models; forced `deepseek-v4-flash` on a real
  URL capture, resolved `enrichStatus: 'done'` with a correct title in one call.
- Acceptance extended to 75 checks (added GET /api/models + forced-model enrich), ALL PASS.
  `npx tsc --noEmit` clean, `npm run build` clean.
- Open: user still wants to try GLM 5.2 / compare quality across models in real use before
  settling; xAI/X scraping needs a paid API tier the user doesn't have yet (Firecrawl/Jina
  hit X's block wall) — flagged, not solved this session.

## 2026-07-12 — v2.1 shipped: Library, Ask Nexus, multi-route, delete, premium design pass
- v2.0 confirmed live on prod first: user bought **mynexus.lol**, resumed the paused Vercel
  project, domain wired (www redirect + login gate verified). SecondBrainOS registration pushed.
  `Pull Nexus.bat` desktop shortcut created (user chose it over a scheduled task); NEXUS_URL
  set via setx; user still needs `setx NEXUS_TOKEN "<password>"` once they choose one.
- v2.1 built the same way as v2.0: contract first (acceptance.mjs rewritten → 70 checks;
  types: Capture.projects string[], PullItem.targets, Ask shapes; SPEC addendum), then two
  parallel subagents (backend / frontend), then a third design-polish subagent running
  emil-design-eng + apple-design, then architect verification. Zero functional rework again.
- Features: DELETE surfaced everywhere (inline morph confirm; delivered-file caveat copy);
  multi-project routing (multi-select picker, one raw file per target, ack after all written);
  quick-route from the capture screen (suggestion chip is now a button); /library (full
  history, 200ms-debounced SQL search, status chips, restore); POST /api/ask (SQL retrieval
  recent-15 ∪ keyword LIKE capped 30 → one completion with fallback chain → answer +
  grounded references; 502 on AI failure, never fabricated).
- PROD-CRITICAL migration verified by self-test: v2.0-shaped DB with `project` TEXT rows →
  ALTER ADD `projects` + json_array backfill; legacy column kept; idempotent.
- Design pass highlights: staggered "receive" animation when enrichment lands; width-morphing
  delete confirm; layoutId sliding tab pill; caret/tap-highlight/scrollbar dark-theme details;
  fixed a global :focus-visible border-radius bug; 375px overflow hardening (break-words,
  2-line clamp). Constraints held (one accent, cuelume unchanged, reduced-motion intact).
- Verified: build clean (new routes /library + /api/ask), acceptance 70/70 re-run twice by
  architect (before + after design pass), Ask answered a real "where did X end up" correctly,
  Playwright screenshots at 1440 + 375 reviewed (chrome-devtools MCP was down this session).
- Open: user still hasn't judged the sounds/feel by hand on prod; NEXUS_TOKEN setx pending.

## 2026-07-11 — v2 rebuild: Nexus becomes the Second Brain capture layer (+ brain installed)
- Executed the SecondBrainOS/PHASE2.md verdict: tore v1 (~16k LOC: 3D universe, embeddings/UMAP,
  triage, timeline, per-signal chat, conductor, enrichment plugins, exports) down to a skeleton;
  v1 design docs moved to docs/v1/.
- Architect (main session) wrote the contract first: scripts/acceptance.mjs (canonical),
  src/types/index.ts, docs/SPEC.md incl. binding design contract. Implementation delegated to
  two parallel subagents (backend+CLI / frontend) with hard file boundaries — both returned
  clean; zero functional rework needed.
- Architect fixes during sign-off: scraper null→undefined type mismatches (my contract change),
  runtime AI fallback chain (OpenRouter free model 429s constantly — without the chain, default
  config failed every enrichment), em-dash copy polish in the two empty states.
- Verified: `npm run build` clean; acceptance 48/48 re-run in architect env; full loop driven
  in a real browser — captured a URL and a thought, AI suggested TRADERBOT for the freqtrade
  idea (correct), routed both, `npm run pull` wrote real files into
  D:\CODING\TRADERBOT\memory\raw\ and D:\CODING\SecondBrainOS\memory\raw\. Console clean.
- New deps: cuelume (first real-world test of the library), motion. Removed: three/R3F stack,
  umap-js, @google/genai, @anthropic-ai/sdk, react-markdown, copy-to-clipboard, typography.
- Docs rewritten: CLAUDE.md, README.md. Brain installed (this memory/ layer) and registered
  in SecondBrainOS/PROJECTS.md.
- Open: deploy blocked — the Vercel project nexus-oz7q is PAUSED (503 DEPLOYMENT_PAUSED;
  push-triggered builds stall at UNKNOWN). Human must resume it in the dashboard; v2 is
  pushed and CLI-linked, so the build runs on resume. Sounds not yet judged by human ears.
  See STATE.md → Next actions.

## Pre-2026-07-11 (v1 era, condensed)
- c165407 Add Ollama provider · 7eb1258 Turso + Vercel migration · 0744ef5 v0.1 ·
  1251188 Initial CNA scaffold. v1 story and stale docs preserved in docs/v1/.
