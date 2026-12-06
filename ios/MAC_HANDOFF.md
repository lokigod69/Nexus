# Mac Agent Handoff — Build & Install Native Nexus iOS App + Share Extension

Copy-paste the prompt block below straight into **Antigravity / Codex** on your Mac (`git pull` in `Nexus` first!). It contains every path, bundle ID, App Group, and verification step so the Mac agent finishes signing, compiling, Simulator verification, and deploying to your iPhone with zero back-and-forth.

---

```text
You are finishing the macOS/Xcode half of the Nexus v3.5 native iOS app + Share Sheet Extension.

## Context
- Repo: https://github.com/lokigod69/Nexus (pull `main` first).
- iOS project lives in `ios/Nexus/` with an XcodeGen spec (`ios/Nexus/project.yml`), shared models/networking/App Group store (`ios/Nexus/Shared/`), main SwiftUI app (`ios/Nexus/App/`), and native iOS Share Extension (`ios/Nexus/ShareExtension/`).
- Backend API is live on Cloudflare Workers (check `memory/STATE.md` for the live URL — either `https://nexus.laqy69.workers.dev` or your custom domain `https://www.mynexus.lol`).
- The 4 visual skins in `NexusTheme.swift` mirror the web studio (`Liquid Prism`, `Velvet Pour`, `X Signal`, `Porcelain Glass`).

## Your Mission on Mac
1. Pull latest `main` in the Nexus repo.
2. Verify `xcodegen` is installed (`brew install xcodegen` if missing), then run:
   ```bash
   cd ios/Nexus && xcodegen generate
   ```
3. Inspect my local Apple Developer signing team (`security find-identity -v -p codesigning` / existing projects like Samantha `com.deepbluedodo.samantha`), set `DEVELOPMENT_TEAM` in `ios/Nexus/project.yml` (and align `bundleIdPrefix` to `com.deepbluedodo` if needed to reuse my existing App Group provisioning cleanly, keeping `NexusStore.appGroupID` and both `.entitlements` files strictly identical!).
4. Upgrade the `Liquid Prism` & `Velvet Pour` backdrops in `NexusTheme.swift` with a lightweight iOS 17+ SwiftUI `MeshGradient` / Metal `.colorEffect` liquid pour shader (120Hz smooth, respecting `accessibilityReduceMotion`) so iOS matches the web WebGL2 liquid expressionist gloss 1:1.
5. Build BOTH targets (`Nexus` and `NexusShareExtension`) cleanly with `xcodebuild` for iOS Simulator AND verify ARM64 device build with zero errors/warnings.
6. Boot an iPhone Simulator, capture a screenshot of the Stream view in `Liquid Prism`, `Velvet Pour`, and `X Signal`, plus verify the Share Extension sheet opens cleanly from Safari/X share sheet.
7. If my iPhone is connected via USB/Wi-Fi (`xcrun devicectl list devices`), install directly onto my iPhone (`xcrun devicectl device install app ...`) and confirm the App Group + Share Extension work end-to-end.
8. Report exact build results, bundle IDs, and any manual iPhone trust step (if needed).
```
