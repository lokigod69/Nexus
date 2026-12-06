# Nexus v3.5 — Design OS Specification (Primed Multi-World Studio)
Locked: 2026-12-07 · Source rounds: `design/rounds/round-01/` + `design/rounds/round-02/`

## 1. Visual Thesis — "Living Pigment Behind Crystal Membranes"
- **Zero-shift locked typography:** Self-hosted `OpenRunde` (`400`, `500`, `600`, `700` `.woff2` in `public/fonts/`) paired with `JetBrains Mono` for tabular counts & metadata. Switching skins never changes font metrics (`0px` layout shift).
- **WebGL2 Liquid Expressionist Canvas (`src/components/studio/LiquidPourCanvas.tsx`):** Multi-octave domain-warped FBM liquid viscosity + birefringent RGB phase retardation (`vec3(0.88, 1.0, 1.14)`) with subtle pointer gravity and an expanding wave pulse (`u_pulse`) triggered whenever the user drops a capture. Automatically pauses when hidden or under `prefers-reduced-motion: reduce`.
- **Progressive Disclosure:** Stream action rails stay invisible at rest on desktop and materialize smoothly on hover/focus/tap; narrow viewports reveal controls inside tap-to-expand dossiers so titles use 100% width.

## 2. Locked Four-World Token Matrix

| Skin (`data-skin`) | Ground / Backdrop | Glass / Surface | Primary Ink | Accent | Signature Detail |
|---|---|---|---|---|---|
| **`prism`** (default) | Live WebGL2 pastel acrylic pour (cyan, lilac, peach-coral, rose, pearl) | `rgba(255,255,255,0.56)` + `blur(28px) saturate(205%)` + crisp white top specular rim | `#0F1222` | `#7C3AED` | Floating crystal-glass pills + iridescent pearl brand orb + capture wave pulse |
| **`velvet`** | Live WebGL2 midnight `#05050A` oil-on-water glowing pastel ribbons | `rgba(16,17,29,0.52)` + `blur(30px) saturate(195%)` + pearl top specular bevel | `#F7F8FC` | `#7DF3FF` | Smoked crystal glass over glowing orchid/aqua/coral poured resin |
| **`x`** | Pure OLED `#000000` | `#000000` inside `640px` `#2F3336` bordered timeline column | `#E7E9EA` | `#1D9BF0` | X.com composer + white `Capture` pill + circular avatars + bordered GitHub cards |
| **`porcelain`** | `#F2F4F8` + `18px` micro-dot gallery grid | `rgba(255,255,255,0.82)` + `blur(22px)` | `#131722` | `#295CA8` | Concentric Drawer anchors + 4-point star 2D Constellation map + frosted Inspector |
