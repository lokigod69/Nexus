# Nexus v3.5 Native iOS App + Share Sheet Extension

Native SwiftUI + 120Hz Metal companion for **`https://nexus.deepbluedodo.com`** (fallback `https://nexus.laqy69.workers.dev`) with a native iOS **Share Sheet Extension** so sharing from X, Safari, or GitHub captures in one tap without ever leaving the app.

## Highlights
- **120Hz Metal Liquid Acrylic Pour (`Shared/LiquidPour.metal` + `LiquidPourBackdrop.swift`):** 1:1 port of the web studio's double domain-warped FBM liquid acrylic pour, birefringent thin-film RGB phase retardation (`vec3(0.88, 1.0, 1.14)`), wet-gloss specular sheen, and expanding `u_pulse` capture wave ripple driven by `TimelineView(.animation)` (automatically freezes cleanly under Reduce Motion).
- **4 Synchronized Visual Worlds:** `Liquid Prism`, `Velvet Pour`, `X Signal` (pure OLED `#000000` timeline + bordered GitHub repo cards + white `Capture` pill), and `Porcelain Glass` (micro-dot alabaster + sapphire glass).
- **3 Native Spatial Views:**
  - **Stream:** Custom VisionOS crystal-glass `ScrollView` + `LazyVStack` cards with rubber-banded swipe gestures (swipe right → Copy for Agent, swipe left → Prune), long-press menus, and spring inline dossiers.
  - **Cupboard:** Glossy refractive 2-column drawer cabinet with recessed thumb-notches, `Dusty · 30d+` drawer, and 1-tap Copy Drawer Context.
  - **Constellation:** Interactive 2D SwiftUI `Canvas` cubic-Bezier star map with pan/pinch zoom, concentric Drawer anchors, 4-point star Capture nodes, and a floating frosted bottom inspector.
- **1-Tap iOS Share Extension (`ShareCaptureSheet.swift`):** Translucent smoked/crystal sheet rising over X/Safari/GitHub with zero-latency `@handle` / `owner/repo` preview, 1-tap horizontal Cupboard drawer chips synced via App Group (`group.com.deepbluedodo.nexus`), optional thought, and bulletproof offline queue fallback.
- **Iridescent Liquid-Orb App Icon:** 1024px Metal-rendered Light, Dark, and Tinted app icon set.

## Build & Install

```bash
cd ios/Nexus
xcodegen generate
open Nexus.xcodeproj
```

- Bundle IDs: `com.deepbluedodo.nexus` & `com.deepbluedodo.nexus.share`
- App Group: `group.com.deepbluedodo.nexus`
- Team ID: `ZL69STWQHV` (Deep Blue Dodo LLC)
