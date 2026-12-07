import SwiftUI
import UIKit

/// Visual-first, 1-tap Stream Card engineered for instant recognition at $0 tokens:
///  - **WhatsApp / Apple News-grade Media Thumbnail**: Displays `capture.resolvedImageURL` right on
///    the card (tap image or `Open X ↗` to jump directly into the X post / Safari / GitHub).
///  - **Smart Decoded Tweet Excerpt**: Never shows bare `"Name (@handle) on X"` without context —
///    promotes the decoded tweet text immediately even before AI enrichment.
///  - **Direct 1-Tap Action Strip**: `Open X ↗`, `Copy`, `Drawer ▾`, and live-spinning `Tidy`
///    (with double-tap lock while DeepSeek V4 Flash / Ollama runs).
///  - **Dual Personality**: Glossy crystal cards in Liquid Prism / Velvet Pour / Porcelain Glass,
///    and razor-sharp OLED `#000000` X.com timeline posts with embedded media/GitHub cards in X Signal.
struct StreamCardView: View {
    let capture: Capture
    let projectMap: [String: String]
    let skin: NexusSkin
    let isExpanded: Bool
    let isEnriching: Bool
    var dustyMode: Bool = false

    let onToggleExpand: () -> Void
    let onInspect: () -> Void
    let onCopyAgent: () -> Void
    let onCopySamantha: () -> Void
    let onTidy: () -> Void
    let onRouteQuick: ([String]) -> Void
    let onArchiveToggle: () -> Void
    let onPrune: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var swipeOffset: CGFloat = 0
    @State private var copiedFeedback = false
    @State private var hapticCount = 0

    private var primaryDrawerLabel: String {
        guard let slug = capture.primaryDrawerSlug else { return "Unsorted" }
        return slug == "general" ? "General" : (projectMap[slug] ?? slug)
    }

    private var isDusty: Bool {
        dustyMode || capture.isDusty
    }

    private var destinationURL: URL? {
        guard let raw = capture.url?.decodedHTMLEntities else { return nil }
        return URL(string: raw)
    }

    var body: some View {
        ZStack {
            swipeBackdrop

            Group {
                if skin == .x {
                    xSignalRow
                } else {
                    crystalGlassCard
                }
            }
            .offset(x: swipeOffset)
            .simultaneousGesture(horizontalSwipeGesture)
        }
        .opacity(isDusty && !isExpanded ? 0.62 : 1.0)
        .contextMenu {
            if let url = destinationURL {
                Button {
                    openURL(url)
                } label: {
                    Label(capture.openSourceLabel, systemImage: "arrow.up.right")
                }
            }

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
                Label("Choose Drawer", systemImage: "tray.full")
            }

            Button {
                if !isEnriching { onTidy() }
            } label: {
                Label(capture.enrichStatus == "done" ? "Re-digest with AI" : "Tidy with AI", systemImage: "wand.and.stars")
            }
            .disabled(isEnriching)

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

    // MARK: - Rubber-Banded Horizontal Swipe

    @ViewBuilder
    private var swipeBackdrop: some View {
        if abs(swipeOffset) > 6 {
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
        DragGesture(minimumDistance: 28, coordinateSpace: .local)
            .onChanged { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > abs(dy) * 1.6 else { return }
                swipeOffset = rubberband(dx, limit: 110)
            }
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > abs(dy) * 1.4 else {
                    withAnimation(.spring(duration: 0.3, bounce: 0.14)) { swipeOffset = 0 }
                    return
                }
                if dx > 76 {
                    triggerCopyAgent()
                } else if dx < -86 {
                    onPrune()
                }
                withAnimation(.spring(duration: 0.32, bounce: 0.14)) {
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

    // MARK: - Crystal Glass Mode (Visual Hero Thumbnail + Decoded Copy + 1-Tap Action Strip)

    private var crystalGlassCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 1. WhatsApp / Apple News-grade visual thumbnail (1 tap jumps straight to X / source!)
            if let imgURL = capture.resolvedImageURL {
                Button {
                    if let url = destinationURL {
                        openURL(url)
                    } else {
                        onToggleExpand()
                    }
                } label: {
                    CachedThumbnailView(
                        url: imgURL,
                        skin: skin,
                        height: 158,
                        cornerRadius: max(12, skin.cardRadius - 6),
                        isVideo: capture.isVideoThumbnail
                    )
                }
                .buttonStyle(TactilePressStyle(pressedScale: 0.99))
                .padding(.horizontal, 6)
                .padding(.top, 6)
            }

            // 2. Crisp Author Eyebrow + Headline + Decoded Preview Copy (tap to expand/collapse dossier)
            Button(action: onToggleExpand) {
                VStack(alignment: .leading, spacing: 7) {
                    // Eyebrow: source glyph · author/domain · time   [Drawer ▾]
                    HStack(spacing: 6) {
                        SourceGlyphView(capture: capture, size: 12, color: skin.inkMuted)

                        Text(capture.metadataLine)
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Spacer(minLength: 4)

                        if capture.enrichStatus == "done" {
                            Circle()
                                .fill(skin.accent)
                                .frame(width: 6.5, height: 6.5)
                                .shadow(color: skin.accentGlow, radius: 4)
                        }
                    }

                    // Smart headline (promotes actual decoded tweet copy over bare "Name on X")
                    Text(capture.smartHeadline)
                        .font(skin.displayFont(size: 15.5, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(skin.ink)
                        .lineLimit(isExpanded ? 8 : 3)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    // Optional crisp preview snippet (shown at rest when distinct from headline)
                    if !isExpanded, let preview = capture.smartPreviewCopy {
                        Text(preview)
                            .font(.system(size: 13.5))
                            .foregroundStyle(skin.inkSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                .padding(.horizontal, 15)
                .padding(.top, capture.resolvedImageURL != nil ? 11 : 14)
                .padding(.bottom, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // 3. Expandable Inline AI Dossier (Takeaway, Full Summary, Model Badge, Tags)
            if isExpanded {
                expandedCrystalDossier
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // 4. Clean 1-Tap Action Strip right on the card (Open X · Copy · Drawer · Tidy)
            Rectangle()
                .fill(skin.line.opacity(0.65))
                .frame(height: 0.6)
                .padding(.horizontal, 14)

            HStack(spacing: 4) {
                if let url = destinationURL {
                    Button {
                        openURL(url)
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11.5, weight: .bold))
                            Text(capture.openSourceLabel)
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundStyle(skin.ink)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactilePressStyle())
                }

                Button {
                    triggerCopyAgent()
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: copiedFeedback ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(copiedFeedback ? "Copied" : "Copy")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(copiedFeedback ? skin.accent : skin.inkSecondary)
                    .padding(.horizontal, 9)
                    .frame(height: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactilePressStyle())

                Spacer(minLength: 2)

                // 1-Tap Drawer Router Chip
                Button(action: onInspect) {
                    HStack(spacing: 4) {
                        Text(primaryDrawerLabel)
                            .font(.system(size: 11.5, weight: .medium))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(capture.isConfirmedDrawer ? skin.ink : skin.inkSecondary)
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5)
                    .background(skin.elevated.opacity(0.75), in: Capsule())
                    .overlay(Capsule().stroke(skin.lineStrong.opacity(0.75), lineWidth: 0.7))
                    .frame(minHeight: 34)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactilePressStyle())

                // Live-spinning AI Tidy Magic Wand (disabled while running — never double-fires!)
                Button {
                    guard !isEnriching else { return }
                    onTidy()
                } label: {
                    Group {
                        if isEnriching {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(skin.accent)
                        } else {
                            Image(systemName: capture.enrichStatus == "done" ? "sparkles" : "wand.and.stars")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(capture.enrichStatus == "done" ? skin.accent : skin.inkSecondary)
                        }
                    }
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactilePressStyle())
                .disabled(isEnriching)
                .accessibilityLabel(isEnriching ? "Tidying with AI" : "Tidy with AI")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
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
        VStack(alignment: .leading, spacing: 10) {
            if let takeaway = capture.cleanTakeaway {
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

            if let summary = capture.cleanSummary, summary != capture.smartHeadline {
                Text(summary)
                    .font(.system(size: 13.5))
                    .foregroundStyle(skin.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let model = capture.friendlyModelName {
                HStack(spacing: 5) {
                    Image(systemName: "cpu")
                        .font(.system(size: 10))
                    Text("Tidied by \(model)")
                        .font(.system(size: 11, design: .monospaced))
                }
                .foregroundStyle(skin.inkMuted)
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

            HStack(spacing: 8) {
                Button(action: onCopySamantha) {
                    Label("Copy for Samantha", systemImage: "paperplane")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(skin.ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(skin.elevated, in: Capsule())
                        .overlay(Capsule().stroke(skin.lineStrong, lineWidth: 0.7))
                }
                .buttonStyle(TactilePressStyle())

                Spacer()

                Button(action: onPrune) {
                    Label("Prune", systemImage: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(skin.danger)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(skin.danger.opacity(0.12), in: Capsule())
                }
                .buttonStyle(TactilePressStyle())
            }
        }
        .padding(.horizontal, 15)
        .padding(.bottom, 12)
    }

    // MARK: - X Signal Mode (Pure OLED #000000 Timeline Post + Native Media Card)

    private var xSignalRow: some View {
        VStack(alignment: .leading, spacing: 0) {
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

                VStack(alignment: .leading, spacing: 7) {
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

                        Button(action: onInspect) {
                            Text(primaryDrawerLabel)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(skin.inkSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .overlay(Capsule().stroke(Color(hex: 0x2F3336), lineWidth: 1))
                                .lineLimit(1)
                        }
                        .buttonStyle(TactilePressStyle())
                    }

                    // Body Copy (tap to expand)
                    Button(action: onToggleExpand) {
                        VStack(alignment: .leading, spacing: 5) {
                            if capture.isGitHub {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(capture.displayTitle)
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(skin.ink)
                                        .lineLimit(2)

                                    if let copy = capture.cleanTakeaway ?? capture.cleanSummary {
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
                            } else {
                                Text(capture.smartHeadline)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(skin.ink)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(isExpanded ? 8 : 3)

                                if let copy = capture.smartPreviewCopy {
                                    Text(copy)
                                        .font(.system(size: 14))
                                        .foregroundStyle(skin.inkSecondary)
                                        .multilineTextAlignment(.leading)
                                        .lineLimit(isExpanded ? 6 : 2)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    // Native X.com rounded media thumbnail
                    if let imgURL = capture.resolvedImageURL {
                        Button {
                            if let url = destinationURL { openURL(url) }
                        } label: {
                            CachedThumbnailView(
                                url: imgURL,
                                skin: skin,
                                height: 164,
                                cornerRadius: 14,
                                isVideo: capture.isVideoThumbnail
                            )
                        }
                        .buttonStyle(TactilePressStyle(pressedScale: 0.99))
                        .padding(.top, 2)
                    }

                    // X-style bottom 1-tap action bar
                    HStack(spacing: 0) {
                        if let url = destinationURL {
                            xActionButton(icon: "arrow.up.right", label: capture.openSourceLabel, active: false) {
                                openURL(url)
                            }
                            Spacer()
                        }
                        xActionButton(icon: copiedFeedback ? "checkmark" : "doc.on.doc", label: copiedFeedback ? "Copied" : "Copy", active: copiedFeedback) {
                            triggerCopyAgent()
                        }
                        Spacer()
                        Button {
                            guard !isEnriching else { return }
                            onTidy()
                        } label: {
                            HStack(spacing: 4.5) {
                                if isEnriching {
                                    ProgressView().controlSize(.mini).tint(skin.accent)
                                } else {
                                    Image(systemName: capture.enrichStatus == "done" ? "sparkles" : "wand.and.stars")
                                        .font(.system(size: 12.5))
                                }
                                Text(isEnriching ? "Tidying…" : "Tidy")
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(isEnriching || capture.enrichStatus == "done" ? skin.accent : skin.inkMuted)
                            .frame(minHeight: 32)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(TactilePressStyle())
                        .disabled(isEnriching)
                        Spacer()
                        xActionButton(icon: "trash", label: "Prune", active: false, action: onPrune)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(Color.black)

            Rectangle()
                .fill(Color(hex: 0x2F3336))
                .frame(height: 0.7)
        }
    }

    private func xActionButton(
        icon: String,
        label: String,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4.5) {
                Image(systemName: icon)
                    .font(.system(size: 12.5))
                Text(label)
                    .font(.system(size: 12))
            }
            .foregroundStyle(active ? skin.accent : skin.inkMuted)
            .frame(minHeight: 32)
            .contentShape(Rectangle())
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
