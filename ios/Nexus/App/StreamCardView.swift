import SwiftUI
import UIKit

/// Dual-personality Stream Row engineered for `ScrollView` + `LazyVStack` (zero stock `List`):
///  - **Liquid Prism / Velvet Pour / Porcelain Glass**: VisionOS glossy refractive crystal cards
///    with top-edge specular stroke bevel, soft ambient shadows, rubber-banded swipe actions,
///    long-press context menu, and `.spring(duration: 0.34, bounce: 0.14)` inline expansion.
///  - **X Signal**: Authentic pure OLED `#000000` timeline post with circular left avatar badge,
///    bold handle + stats + drawer pill, embedded bordered GitHub repo card, and X-style bottom bar.
struct StreamCardView: View {
    let capture: Capture
    let projectMap: [String: String]
    let skin: NexusSkin
    let isExpanded: Bool
    var dustyMode: Bool = false

    let onToggleExpand: () -> Void
    let onInspect: () -> Void
    let onCopyAgent: () -> Void
    let onCopySamantha: () -> Void
    let onTidy: () -> Void
    let onRouteQuick: ([String]) -> Void
    let onArchiveToggle: () -> Void
    let onPrune: () -> Void

    @State private var swipeOffset: CGFloat = 0
    @State private var copiedFeedback = false
    @State private var hapticCount = 0

    private var primaryDrawerLabel: String? {
        guard let slug = capture.primaryDrawerSlug else { return nil }
        return slug == "general" ? "General" : (projectMap[slug] ?? slug)
    }

    private var isDusty: Bool {
        dustyMode || capture.isDusty
    }

    var body: some View {
        ZStack {
            // Rubber-banded swipe reveal underlay
            swipeBackdrop

            Group {
                if skin == .x {
                    xSignalRow
                } else {
                    crystalGlassCard
                }
            }
            .offset(x: swipeOffset)
            .highPriorityGesture(horizontalSwipeGesture)
        }
        .opacity(isDusty && !isExpanded ? 0.62 : 1.0)
        .contextMenu {
            Button {
                triggerCopyAgent()
            } label: {
                Label("Copy for Agent", systemImage: "doc.on.doc")
            }

            Button {
                onCopySamantha()
            } label: {
                Label("Copy for Samantha", systemImage: "paperplane")
            }

            Button {
                onInspect()
            } label: {
                Label("Inspect & Route Drawer", systemImage: "tray.full")
            }

            Button {
                onTidy()
            } label: {
                Label(capture.enrichStatus == "done" ? "Re-digest with AI" : "Tidy with AI", systemImage: "wand.and.stars")
            }

            if let urlStr = capture.url, let url = URL(string: urlStr) {
                Link(destination: url) {
                    Label("Open Link", systemImage: "arrow.up.right")
                }
            }

            Divider()

            Button {
                onArchiveToggle()
            } label: {
                Label(capture.status == "archived" ? "Restore" : "Archive", systemImage: capture.status == "archived" ? "arrow.uturn.backward" : "archivebox")
            }

            Button(role: .destructive) {
                onPrune()
            } label: {
                Label("Prune Capture", systemImage: "trash")
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: hapticCount)
    }

    // MARK: - Swipe Action Underlay & Gesture

    @ViewBuilder
    private var swipeBackdrop: some View {
        if abs(swipeOffset) > 4 {
            HStack {
                if swipeOffset > 0 {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Copy Agent")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(skin.accentInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(skin.accent, in: Capsule())
                    .opacity(min(1, Double(swipeOffset) / 56.0))
                    .padding(.leading, 8)
                }

                Spacer()

                if swipeOffset < 0 {
                    HStack(spacing: 6) {
                        Text("Prune")
                            .font(.system(size: 12.5, weight: .semibold))
                        Image(systemName: "trash.fill")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(skin.danger, in: Capsule())
                    .opacity(min(1, Double(-swipeOffset) / 56.0))
                    .padding(.trailing, 8)
                }
            }
        }
    }

    private var horizontalSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 24, coordinateSpace: .local)
            .onChanged { value in
                let dx = value.translation.width
                let dy = value.translation.height
                // Yield cleanly to vertical ScrollView scrolling
                guard abs(dx) > abs(dy) * 1.35 else { return }
                // Hyperbolic Apple rubber-banding beyond +/- 92pt
                let clamped = rubberband(dx, limit: 112)
                swipeOffset = clamped
            }
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > abs(dy) * 1.2 else {
                    withAnimation(.spring(duration: 0.32, bounce: 0.16)) { swipeOffset = 0 }
                    return
                }
                if dx > 74 {
                    triggerCopyAgent()
                } else if dx < -84 {
                    onPrune()
                }
                withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                    swipeOffset = 0
                }
            }
    }

    private func rubberband(_ delta: CGFloat, limit: CGFloat) -> CGFloat {
        let absD = abs(delta)
        let c: CGFloat = 0.55
        let resisted = (absD * limit * c) / (limit + c * absD)
        return delta >= 0 ? resisted : -resisted
    }

    // MARK: - Crystal Glass Mode (Liquid Prism / Velvet Pour / Porcelain Glass)

    private var crystalGlassCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggleExpand) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(capture.displayTitle)
                            .font(skin.displayFont(size: 15.5, weight: .semibold))
                            .tracking(-0.2)
                            .foregroundStyle(skin.ink)
                            .lineLimit(isExpanded ? 4 : 2)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 4)

                        if capture.meta?.duplicateOf != nil {
                            Text("dup")
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(skin.accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(skin.accentSoft, in: Capsule())
                        }

                        if capture.enrichStatus == "done" {
                            Circle()
                                .fill(skin.accent)
                                .frame(width: 6.5, height: 6.5)
                                .shadow(color: skin.accentGlow, radius: 4)
                        }
                    }

                    HStack(spacing: 6) {
                        SourceGlyphView(capture: capture, size: 12, color: skin.inkMuted)

                        Text(capture.metadataLine)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.86)

                        Spacer(minLength: 4)

                        if let drawerLabel = primaryDrawerLabel {
                            Text(drawerLabel)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(capture.isConfirmedDrawer ? skin.inkSecondary : skin.inkMuted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    (capture.isConfirmedDrawer ? skin.elevated : skin.surface).opacity(0.85),
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule().stroke(
                                        capture.isConfirmedDrawer ? skin.lineStrong : skin.line,
                                        lineWidth: 0.75
                                    )
                                )
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13.5)
                .contentShape(Rectangle())
            }
            .buttonStyle(TactilePressStyle(pressedScale: 0.985))

            if isExpanded {
                expandedCrystalDossier
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .crystalSurface(
            skin: skin,
            cornerRadius: skin.cardRadius,
            elevated: isExpanded,
            isDusty: isDusty,
            highlightAccent: isExpanded
        )
    }

    private var expandedCrystalDossier: some View {
        VStack(alignment: .leading, spacing: 11) {
            Rectangle()
                .fill(skin.line.opacity(0.75))
                .frame(height: 0.7)

            if let takeaway = capture.takeaway, !takeaway.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text("✦")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(skin.accent)
                    Text(takeaway)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(skin.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let summary = capture.summary, !summary.isEmpty {
                Text(summary)
                    .font(.system(size: 13.5))
                    .foregroundStyle(skin.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if capture.kind == "text" && capture.content != capture.displayTitle {
                Text(String(capture.content.prefix(320)))
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundStyle(skin.inkSecondary)
                    .lineLimit(5)
            }

            if let suggested = capture.suggestedProject, !capture.isConfirmedDrawer {
                Button {
                    onRouteQuick([suggested])
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10.5))
                        Text("File to \(projectMap[suggested] ?? suggested)")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(skin.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(skin.accentSoft, in: Capsule())
                    .overlay(Capsule().stroke(skin.accent.opacity(0.45), lineWidth: 0.8))
                }
                .buttonStyle(TactilePressStyle())
            }

            if !capture.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(capture.tags.prefix(5), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(skin.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(skin.elevated.opacity(0.75), in: Capsule())
                                .overlay(Capsule().stroke(skin.line, lineWidth: 0.7))
                        }
                    }
                }
            }

            // Progressive disclosure pill action rail
            HStack(spacing: 8) {
                Button {
                    triggerCopyAgent()
                } label: {
                    Label(copiedFeedback ? "Copied" : "Copy Agent", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(skin.accentInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(skin.accent, in: Capsule())
                }
                .buttonStyle(TactilePressStyle())

                Button(action: onInspect) {
                    Label("Route", systemImage: "tray.full")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(skin.ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(skin.elevated, in: Capsule())
                        .overlay(Capsule().stroke(skin.lineStrong, lineWidth: 0.7))
                }
                .buttonStyle(TactilePressStyle())

                Button(action: onTidy) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(skin.inkSecondary)
                        .frame(width: 32, height: 32)
                        .background(skin.elevated, in: Circle())
                        .overlay(Circle().stroke(skin.line, lineWidth: 0.7))
                }
                .buttonStyle(TactilePressStyle())

                Spacer(minLength: 0)

                Button(action: onPrune) {
                    Image(systemName: "trash")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(skin.danger)
                        .frame(width: 32, height: 32)
                        .background(skin.danger.opacity(0.12), in: Circle())
                }
                .buttonStyle(TactilePressStyle())
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    // MARK: - X Signal Mode (Pure OLED #000000 Timeline Craft)

    private var xSignalRow: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggleExpand) {
                HStack(alignment: .top, spacing: 12) {
                    // Circular left source avatar
                    ZStack {
                        Circle()
                            .fill(Color(hex: 0x16181C))
                            .frame(width: 40, height: 40)
                            .overlay(Circle().stroke(Color(hex: 0x2F3336), lineWidth: 1))
                        SourceGlyphView(capture: capture, size: 17, color: Color(hex: 0xE7E9EA))
                    }
                    .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        // Header: bold handle · stats · time · Drawer chip
                        HStack(spacing: 5) {
                            Text(capture.xDisplayHandle)
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(skin.ink)
                                .lineLimit(1)

                            if let stars = capture.formattedStars {
                                Text("· ★ \(stars)")
                                    .font(.system(size: 12.5, design: .monospaced))
                                    .foregroundStyle(skin.inkMuted)
                                    .lineLimit(1)
                            } else if let terms = capture.meta?.termCount, terms > 0 {
                                Text("· \(terms) terms")
                                    .font(.system(size: 12.5, design: .monospaced))
                                    .foregroundStyle(skin.inkMuted)
                                    .lineLimit(1)
                            }

                            Text("· \(capture.relativeTimestamp)")
                                .font(.system(size: 13))
                                .foregroundStyle(skin.inkMuted)
                                .lineLimit(1)

                            Spacer(minLength: 2)

                            if let drawerLabel = primaryDrawerLabel {
                                Text(drawerLabel)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(skin.inkSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2.5)
                                    .overlay(Capsule().stroke(Color(hex: 0x2F3336), lineWidth: 1))
                                    .lineLimit(1)
                            }
                        }

                        // Body: Embedded Bordered GitHub Repo Card OR Crisp X Post Copy
                        if capture.isGitHub {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(capture.displayTitle)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(skin.ink)
                                    .lineLimit(2)

                                if let copy = capture.takeaway ?? capture.summary, !copy.isEmpty {
                                    Text(copy)
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(skin.inkSecondary)
                                        .lineLimit(2)
                                }

                                if let lang = capture.meta?.language, !lang.isEmpty {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(Color.languageDotColor(lang))
                                            .frame(width: 9, height: 9)
                                        Text(lang)
                                            .font(.system(size: 12))
                                            .foregroundStyle(skin.inkMuted)
                                    }
                                    .padding(.top, 2)
                                }
                            }
                            .padding(.horizontal, 13)
                            .padding(.vertical, 11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(hex: 0x08090C), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color(hex: 0x2F3336), lineWidth: 1))
                            .padding(.top, 2)
                        } else {
                            Text(capture.displayTitle)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(skin.ink)
                                .multilineTextAlignment(.leading)
                                .lineLimit(isExpanded ? 5 : 2)

                            if let copy = capture.takeaway ?? capture.summary, !copy.isEmpty {
                                Text(copy)
                                    .font(.system(size: 14))
                                    .foregroundStyle(skin.inkSecondary)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(isExpanded ? 6 : 2)
                            }
                        }

                        // X-style bottom action bar
                        HStack(spacing: 0) {
                            xActionButton(icon: copiedFeedback ? "checkmark" : "doc.on.doc", label: copiedFeedback ? "Copied" : "Copy", active: copiedFeedback) {
                                triggerCopyAgent()
                            }
                            Spacer()
                            xActionButton(icon: "tray.full", label: "Drawer", active: false, action: onInspect)
                            Spacer()
                            xActionButton(icon: "wand.and.stars", label: "Tidy", active: capture.enrichStatus == "done", action: onTidy)
                            Spacer()
                            xActionButton(icon: "trash", label: "Prune", active: false, destructive: true, action: onPrune)
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(Color.black)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Rectangle()
                .fill(Color(hex: 0x2F3336))
                .frame(height: 0.7)
        }
    }

    private func xActionButton(
        icon: String,
        label: String,
        active: Bool,
        destructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4.5) {
                Image(systemName: icon)
                    .font(.system(size: 12.5))
                Text(label)
                    .font(.system(size: 12))
            }
            .foregroundStyle(active ? skin.accent : (destructive ? skin.inkMuted : skin.inkMuted))
            .padding(.vertical, 4)
        }
        .buttonStyle(TactilePressStyle())
    }

    private func triggerCopyAgent() {
        onCopyAgent()
        hapticCount += 1
        copiedFeedback = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            copiedFeedback = false
        }
    }
}
