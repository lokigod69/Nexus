# Mac Agent Handoff — Native Nexus iOS App + Share Sheet Extension (Push SwiftUI & Metal to the Max)

Copy-paste the prompt block below straight into **Antigravity / Codex** on your Mac. The repo is already pushed to `main` and the backend is already live on Cloudflare Workers + D1 at **`https://nexus.deepbluedodo.com`**.

---

```text
You are finishing and elevating the macOS/Xcode native iOS build of **Nexus v3.5** (SwiftUI + 120Hz Metal + native iOS Share Sheet Extension) — push native SwiftUI/Metal craft to the absolute max, zero generic iOS form screens.

## Live Backend & Repo Context
- Repo: https://github.com/lokigod69/Nexus (run `git pull origin main` first).
- Live Cloudflare Workers + D1 API: `https://nexus.deepbluedodo.com` (fallback `https://nexus.laqy69.workers.dev`).
- Auth header: `x-nexus-token: <NEXUS_PASSWORD>` (persisted in shared App Group `UserDefaults` so both the main app and the Share Extension share credentials, cached Cupboard drawers, visual skin, and offline capture queue).
- Existing scaffold lives in `ios/Nexus/`:
  - `ios/Nexus/project.yml` (XcodeGen manifest — two targets: `Nexus` + `NexusShareExtension`)
  - `ios/Nexus/Shared/{NexusTheme,NexusModels,NexusStore,NexusClient}.swift`
  - `ios/Nexus/App/{NexusApp,ContentView,SettingsSheet}.swift`
  - `ios/Nexus/ShareExtension/{ShareViewController,ShareCaptureSheet}.swift`
- Reference the web studio's live WebGL2 shader in `src/components/studio/LiquidPourCanvas.tsx` and tokens in `src/app/globals.css` + `design/DESIGN_SPEC.md` so iOS matches the web studio 1:1.

## Your Mission on Mac (Push Swift to the Max)
1. Pull latest `main` in the Nexus repo.
2. **Real 120Hz Metal Liquid Acrylic Pour Shader (`Shared/LiquidPour.metal` + `LiquidPourBackdrop.swift`):**
   - Port the exact domain-warped FBM liquid acrylic pour + birefringent thin-film RGB phase retardation (`vec3(0.88, 1.0, 1.14)`) + wet-gloss specular highlight + expanding `u_pulse` capture ripple from `src/components/studio/LiquidPourCanvas.tsx` into a real SwiftUI `.colorEffect(ShaderLibrary.liquidPour(...))` driven by `TimelineView(.animation)` (automatically frozen to one crisp frame under `accessibilityReduceMotion`).
   - Support both **`Liquid Prism`** (pastel cyan, lilac, peach-coral, rose quartz, pearl daylight pour) and **`Velvet Pour`** (midnight `#05050A` oil-over-water glowing pastel ribbons) behind true glossy VisionOS-grade translucent cards (`.ultraThinMaterial` + crisp specular top-edge `LinearGradient` stroke bevels + soft colored ambient shadows).
   - Also keep **`X Signal`** (pure OLED `#000000`, crisp `#2F3336` hairlines, circular avatars, bordered GitHub repo cards, white `Capture` pill) and **`Porcelain Glass`** (micro-dot alabaster + sapphire glass) sharp and distinct.
3. **Elevate Main App & Share Extension Craft:**
   - Replace SwiftUI's stock `List` look in `ContentView.swift` with custom glossy refractive cards over the live Metal canvas (`ScrollView` + `LazyVStack` with smooth `.spring(duration: 0.34, bounce: 0.14)` transitions, swipe/long-press progressive disclosure, and haptic `sensoryFeedback`).
   - Add a 3rd view tab (**Constellation** — native interactive SwiftUI `Canvas` 2D Bezier star map of drawers + captures with tap-to-inspect frosted bottom sheet, mirroring `src/components/studio/ConstellationView.tsx`).
   - Make `ShareCaptureSheet.swift` (iOS Share Sheet Extension) feel instantaneous and unmistakably Apple Design Award grade: translucent smoked/crystal sheet rising cleanly over X/Safari/GitHub, instant URL/domain/handle preview, 1-tap horizontal drawer chips (auto-loaded from App Group cached projects), optional 1-line note, tactile haptic `Capture to Nexus →` pill, and bulletproof offline App Group queue fallback.
   - Add an iridescent liquid-orb app icon (generated cleanly into `Assets.xcassets/AppIcon.appiconset`) so Nexus looks iconic on the iPhone Home Screen and inside the iOS Share Sheet!
4. **Signing, XcodeGen & Real Builds:**
   - Inspect my local Apple Developer Team (`security find-identity -v -p codesigning` / match existing studio setup like `com.deepbluedodo.samantha`).
   - Set `DEVELOPMENT_TEAM` and align `bundleIdPrefix` + App Group ID consistently across `project.yml`, both `.entitlements` files, and `NexusStore.appGroupID`.
   - Ensure `xcodegen` is installed (`brew install xcodegen`), run `cd ios/Nexus && xcodegen generate`.
   - Compile BOTH `Nexus` and `NexusShareExtension` cleanly with `xcodebuild` for iOS Simulator AND verify Release ARM64 device build with zero errors.
5. **Visual Simulator QA + iPhone Install:**
   - Boot an iPhone Simulator, capture and visually inspect screenshots of **Liquid Prism**, **Velvet Pour**, **X Signal**, **Cupboard**, and **Constellation** — fix any clipping, contrast, or safe-area issues.
   - If my iPhone is connected (`xcrun devicectl list devices`), install directly onto my iPhone so I can open Settings → paste my token (`https://nexus.deepbluedodo.com` is already default) → pin **Nexus** in the iOS Share Sheet and test capturing a real X post!
6. Commit & push the finalized iOS Xcode/Metal upgrades back to `origin/main` and report back clearly so we can continue syncing on Windows.
```
