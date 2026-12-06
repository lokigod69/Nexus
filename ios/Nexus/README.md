# Nexus Native iOS App + Share Sheet Extension

Native SwiftUI companion for `https://www.mynexus.lol` with an authentic iOS **Share Sheet Extension** (so sharing from X, Safari, or GitHub on iPhone captures in one tap without ever leaving the app).

## Features
- **1-Tap iOS Share Extension (`ShareCaptureSheet.swift`):** Translucent native bottom sheet rising over X/Safari with instant source detection, 1-tap horizontal Cupboard drawer chips (`Auto` + synced project brains), optional note, and `$0` instant zero-LLM harvest.
- **Offline-Resilient Queue:** Captures made at a cafe, beach, or airplane queue cleanly in App Group storage (`group.lol.mynexus.shared`) and auto-sync the next time Nexus opens.
- **4 Synchronized Skins:** Mirrors Web Studio's `Obsidian Nocturne`, `Washi Paper`, `Porcelain Glass`, and `Phosphor Archive` palettes.
- **1-Tap Copy for Agent / Swipe Actions:** Swipe right on any Stream row to copy a Markdown dossier for Claude/Samantha/Antigravity, swipe left to prune.

## Build on Your Mac (60 Seconds)

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) once:
   ```bash
   brew install xcodegen
   ```
2. Generate the Xcode project:
   ```bash
   cd ios/Nexus
   xcodegen generate
   open Nexus.xcodeproj
   ```
3. In Xcode:
   - Select both the **Nexus** and **NexusShareExtension** targets → **Signing & Capabilities** → select your **Apple Developer Team**.
   - Ensure the **App Groups** capability (`group.lol.mynexus.shared`) is registered under your team (or update the group ID consistently in `project.yml` and `Shared/NexusStore.swift`).
4. Connect your iPhone and press **⌘R** to install.
5. Open **Nexus** once → tap the sliders icon → enter `https://www.mynexus.lol` and your `NEXUS_PASSWORD` token → tap **Save**.
6. Open **X** on your iPhone → tap **Share** on any post → tap **Nexus** (pin it to Favorites in the iOS Share Sheet!).
