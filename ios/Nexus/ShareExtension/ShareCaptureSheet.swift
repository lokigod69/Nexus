import SwiftUI
import UIKit

/// Apple Design Award-grade native iOS Share Sheet Extension UI back-engineered from
/// `design/rounds/round-01/05-ios-native-share-extension.jpg` and synchronized with the
/// user's active Nexus v3.5 visual skin + App Group cached Cupboard drawers.
struct ShareCaptureSheet: View {
    let sharedContent: String
    var sharedExcerpt: String? = nil
    let onCancel: () -> Void
    let onComplete: () -> Void

    @State private var skin: NexusSkin = NexusSharedStore.shared.skin
    @State private var selectedDrawer: String = "auto"
    @State private var note: String = ""
    @State private var phase: CapturePhase = .idle
    @State private var statusBanner: String?
    @State private var appeared = false
    @State private var dragDismissOffset: CGFloat = 0
    @State private var selectionTick = 0
    @State private var successTick = 0
    @FocusState private var noteFocused: Bool

    private enum CapturePhase {
        case idle
        case saving
        case saved
        case queuedOffline
    }

    private let cachedProjects: [BrainProject] = NexusSharedStore.shared.cachedProjects

    private var parsedPreview: SharePreviewMeta {
        SharePreviewMeta.parse(content: sharedContent, excerpt: sharedExcerpt)
    }

    private var canSubmit: Bool {
        phase == .idle && !sharedContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Soft dimmed scrim — tap anywhere above sheet to dismiss cleanly
            Color.black
                .opacity(appeared ? (skin.isDark ? 0.52 : 0.34) : 0)
                .ignoresSafeArea()
                .onTapGesture {
                    dismissWithSpring(cancel: true)
                }

            sheetBody
                .offset(y: appeared ? max(0, dragDismissOffset) : 440)
                .gesture(sheetDismissGesture)
        }
        .preferredColorScheme(skin.colorScheme)
        .sensoryFeedback(.selection, trigger: selectionTick)
        .sensoryFeedback(.success, trigger: successTick)
        .onAppear {
            withAnimation(.spring(duration: 0.36, bounce: 0.12)) {
                appeared = true
            }
        }
    }

    // MARK: - Translucent Crystal / Smoked Sheet

    private var sheetBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Drag grabber
            HStack {
                Spacer()
                Capsule()
                    .fill(skin.inkMuted.opacity(0.45))
                    .frame(width: 40, height: 4.5)
                Spacer()
            }
            .padding(.top, 10)

            // Header: Living Pearl Orb + Nexus   [0 tokens · Instant]  [×]
            HStack(spacing: 10) {
                skin.brandOrb(size: 16)

                Text("Nexus")
                    .font(skin.displayFont(size: 21, weight: .bold))
                    .tracking(-0.4)
                    .foregroundStyle(skin.ink)

                Spacer()

                HStack(spacing: 5) {
                    Circle()
                        .fill(skin.accent)
                        .frame(width: 6, height: 6)
                    Text("0 tokens · Instant")
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.inkSecondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(skin.elevated.opacity(0.82), in: Capsule())
                .overlay(Capsule().stroke(skin.line, lineWidth: 0.8))

                Button {
                    dismissWithSpring(cancel: true)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(skin.inkSecondary)
                        .frame(width: 30, height: 30)
                        .background(skin.elevated.opacity(0.85), in: Circle())
                        .overlay(Circle().stroke(skin.line, lineWidth: 0.8))
                }
                .buttonStyle(TactilePressStyle())
            }

            // Instant Source Preview Card
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(skin.isDark ? Color.black.opacity(0.55) : skin.void.opacity(0.85))
                            .frame(width: 24, height: 24)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(skin.line, lineWidth: 0.8)
                            )
                        SourceGlyphView(kind: parsedPreview.glyphKind, size: 13, color: skin.ink)
                    }

                    Text(parsedPreview.byline)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.inkSecondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(parsedPreview.tag)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.accent)
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 3.5)
                        .background(skin.accentSoft, in: Capsule())
                }

                Text(parsedPreview.headline)
                    .font(skin.displayFont(size: 15.5, weight: .semibold))
                    .foregroundStyle(skin.ink)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                if let subline = parsedPreview.subline, !subline.isEmpty {
                    Text(subline)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                        .lineLimit(1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(skin.surface.opacity(skin.isDark ? 0.82 : 0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(skin.specularStroke, lineWidth: 0.95)
            )

            // 1-Tap Horizontal Cupboard Drawer Chips (zero-latency from App Group cache)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    drawerChip(slug: "auto", label: "Auto")
                    ForEach(cachedProjects) { proj in
                        drawerChip(slug: proj.slug, label: proj.name)
                    }
                    drawerChip(slug: "general", label: "General")
                }
                .padding(.vertical, 1)
            }

            Rectangle()
                .fill(skin.line.opacity(0.75))
                .frame(height: 0.7)

            // Optional 1-line thought
            HStack(spacing: 8) {
                TextField("Add a quick thought… (optional)", text: $note)
                    .font(.system(size: 15))
                    .foregroundStyle(skin.ink)
                    .tint(skin.accent)
                    .focused($noteFocused)
                    .submitLabel(.done)

                if !note.isEmpty {
                    Button {
                        note = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(skin.inkMuted)
                    }
                }
            }
            .padding(.vertical, 2)

            if let statusBanner {
                HStack(spacing: 6) {
                    Image(systemName: phase == .queuedOffline ? "icloud.and.arrow.up" : "checkmark.circle.fill")
                        .font(.system(size: 12.5))
                    Text(statusBanner)
                        .font(.system(size: 12.5, weight: .medium))
                }
                .foregroundStyle(skin.accent)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Brushed-Accent Tactile CTA Pill
            Button {
                noteFocused = false
                Task { await commitCapture() }
            } label: {
                ZStack {
                    HStack {
                        Spacer()
                        Text(ctaLabel)
                            .font(skin.displayFont(size: 16, weight: .bold))
                        Spacer()
                    }

                    HStack {
                        Spacer()
                        if phase == .saving {
                            ProgressView()
                                .controlSize(.small)
                                .tint(skin.accentInk)
                        } else {
                            Image(systemName: phase == .saved || phase == .queuedOffline ? "checkmark" : "arrow.right")
                                .font(.system(size: 15, weight: .bold))
                        }
                    }
                    .padding(.trailing, 20)
                }
                .foregroundStyle(skin.accentInk)
                .frame(height: 52)
                .background(
                    LinearGradient(
                        colors: [skin.accent, skin.accentStrong],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .overlay(Capsule().stroke(Color.white.opacity(skin.isDark ? 0.22 : 0.45), lineWidth: 0.9))
                .shadow(color: skin.accentGlow, radius: 14, y: 6)
            }
            .buttonStyle(TactilePressStyle(pressedScale: 0.975))
            .disabled(!canSubmit)
            .opacity(sharedContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.48 : 1.0)
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                // Ambient top iridescent wash matching active skin
                sheetAmbientWash
                skin.void.opacity(skin.isDark ? 0.72 : 0.56)
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous))
            .overlay(
                UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
                    .stroke(skin.specularStroke, lineWidth: 1.1)
            )
            .ignoresSafeArea(edges: .bottom)
        }
        .shadow(color: Color.black.opacity(0.32), radius: 28, y: -6)
    }

    @ViewBuilder
    private var sheetAmbientWash: some View {
        switch skin {
        case .prism:
            RadialGradient(
                colors: [Color(hex: 0x8CF0FF, alpha: 0.34), Color(hex: 0xD8B4FE, alpha: 0.24), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 340
            )
        case .velvet:
            RadialGradient(
                colors: [Color(hex: 0x6FF7FF, alpha: 0.22), Color(hex: 0xC06CFF, alpha: 0.18), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 320
            )
        case .x:
            Color(hex: 0x0A0B0F, alpha: 0.5)
        case .porcelain:
            LinearGradient(
                colors: [Color.white.opacity(0.65), Color(hex: 0xE6EEF9, alpha: 0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var ctaLabel: String {
        switch phase {
        case .idle: return "Capture to Nexus"
        case .saving: return "Capturing…"
        case .saved: return "Captured to Nexus"
        case .queuedOffline: return "Queued Offline"
        }
    }

    private func drawerChip(slug: String, label: String) -> some View {
        let selected = selectedDrawer == slug
        return Button {
            withAnimation(.spring(duration: 0.26, bounce: 0.14)) {
                selectedDrawer = slug
            }
            selectionTick += 1
        } label: {
            Text(label)
                .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? skin.accent : skin.inkSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8.5)
                .background(selected ? skin.accentSoft : skin.elevated.opacity(0.85), in: Capsule())
                .overlay(
                    Capsule().stroke(selected ? skin.accent : skin.line, lineWidth: selected ? 1.4 : 0.9)
                )
        }
        .buttonStyle(TactilePressStyle())
    }

    private var sheetDismissGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                if value.translation.height > 0 {
                    dragDismissOffset = value.translation.height
                }
            }
            .onEnded { value in
                if value.translation.height > 95 || value.predictedEndTranslation.height > 180 {
                    dismissWithSpring(cancel: true)
                } else {
                    withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                        dragDismissOffset = 0
                    }
                }
            }
    }

    private func dismissWithSpring(cancel: Bool) {
        withAnimation(.spring(duration: 0.28, bounce: 0)) {
            appeared = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            if cancel { onCancel() } else { onComplete() }
        }
    }

    private func commitCapture() async {
        phase = .saving
        let content = sharedContent.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetProjects = selectedDrawer == "auto" ? [] : [selectedDrawer]
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        // If user hasn't pasted token yet or network stalls, seamlessly preserve in App Group offline queue
        guard NexusSharedStore.shared.hasCredentials else {
            enqueueAndFinish(content: content, note: cleanNote, projects: targetProjects, reason: "Queued in App Group — paste token in Nexus Settings.")
            return
        }

        do {
            // Sub-300ms D1 insert + non-blocking background URLSession harvest (zero 10s wait!)
            _ = try await NexusClient.shared.createCaptureInstant(
                content: content,
                note: cleanNote.isEmpty ? nil : cleanNote,
                projects: targetProjects,
                skipEnrich: true
            )
            withAnimation(.spring(duration: 0.22, bounce: 0.14)) {
                phase = .saved
            }
            successTick += 1
            try? await Task.sleep(nanoseconds: 180_000_000)
            dismissWithSpring(cancel: false)
        } catch {
            enqueueAndFinish(content: content, note: cleanNote, projects: targetProjects, reason: "Saved offline — syncs automatically when Nexus opens.")
        }
    }

    private func enqueueAndFinish(content: String, note: String, projects: [String], reason: String) {
        NexusSharedStore.shared.enqueueOffline(
            QueuedCapture(content: content, note: note.isEmpty ? nil : note, projects: projects)
        )
        withAnimation(.spring(duration: 0.24, bounce: 0.14)) {
            phase = .queuedOffline
            statusBanner = reason
        }
        successTick += 1
        Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            await MainActor.run {
                dismissWithSpring(cancel: false)
            }
        }
    }
}

// MARK: - Zero-Latency URL / X Handle / GitHub Repo Preview Parser

private struct SharePreviewMeta {
    let glyphKind: SourceGlyphView.Kind
    let byline: String
    let headline: String
    let subline: String?
    let tag: String

    static func parse(content: String, excerpt: String?) -> SharePreviewMeta {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return SharePreviewMeta(glyphKind: .note, byline: "nexus", headline: "Ready to capture…", subline: nil, tag: "capture")
        }

        if let url = URL(string: trimmed), let hostRaw = url.host?.lowercased() {
            let host = hostRaw.replacingOccurrences(of: "www.", with: "")
            let pathParts = url.pathComponents.filter { $0 != "/" }

            if host == "x.com" || host == "twitter.com" || host.hasSuffix(".x.com") {
                let handle = pathParts.first.map { $0.hasPrefix("@") ? $0 : "@\($0)" }
                let byline = handle != nil ? "\(handle!) · x.com" : "x.com"
                let headline = (excerpt?.isEmpty == false) ? excerpt! : (handle != nil ? "Post by \(handle!)" : trimmed)
                return SharePreviewMeta(glyphKind: .x, byline: byline, headline: headline, subline: trimmed, tag: "x-post")
            }

            if host == "github.com" {
                let repo = pathParts.count >= 2 ? "\(pathParts[0])/\(pathParts[1])" : nil
                let byline = repo != nil ? "\(repo!) · github.com" : "github.com"
                let headline = (excerpt?.isEmpty == false) ? excerpt! : (repo ?? trimmed)
                return SharePreviewMeta(glyphKind: .github, byline: byline, headline: headline, subline: trimmed, tag: "github")
            }

            let headline = (excerpt?.isEmpty == false) ? excerpt! : trimmed
            return SharePreviewMeta(
                glyphKind: .web,
                byline: host,
                headline: headline,
                subline: (excerpt?.isEmpty == false) ? trimmed : nil,
                tag: host.contains("youtube") || host.contains("youtu.be") ? "video" : "link"
            )
        }

        return SharePreviewMeta(
            glyphKind: .note,
            byline: "note · instant",
            headline: trimmed,
            subline: nil,
            tag: "note"
        )
    }
}
