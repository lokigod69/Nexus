import SwiftUI
import UIKit

/// Back-engineered directly from Design OS Render 05 (`05-ios-native-share-extension.jpg`):
/// Translucent native iOS bottom sheet rising over X / Safari / GitHub with instant
/// domain preview, 1-tap horizontal drawer chips ("Auto" + synced project brains),
/// optional 1-line note, and brushed-accent "Capture to Nexus →" CTA.
struct ShareCaptureSheet: View {
    let sharedContent: String
    let onCancel: () -> Void
    let onComplete: () -> Void

    @State private var skin: NexusSkin = NexusSharedStore.shared.skin
    @State private var selectedDrawer: String = "auto"
    @State private var note: String = ""
    @State private var saving = false
    @State private var statusBanner: String?

    private let cachedProjects: [BrainProject] = NexusSharedStore.shared.cachedProjects

    private var detectedHost: String {
        if let url = URL(string: sharedContent.trimmingCharacters(in: .whitespacesAndNewlines)),
           let host = url.host?.replacingOccurrences(of: "www.", with: "") {
            return host
        }
        return "note"
    }

    private var inferredTag: String {
        let lower = sharedContent.lowercased()
        if lower.contains("x.com") || lower.contains("twitter.com") { return "x-post" }
        if lower.contains("github.com") { return "github" }
        return "capture"
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(alignment: .leading, spacing: 18) {
                // Grabber
                HStack {
                    Spacer()
                    Capsule()
                        .fill(Color.secondary.opacity(0.4))
                        .frame(width: 38, height: 4.5)
                    Spacer()
                }
                .padding(.top, 10)

                // Header: ● Nexus   [0 tokens · Instant]  [×]
                HStack(spacing: 10) {
                    Circle().fill(skin.accent).frame(width: 9, height: 9)
                    Text("Nexus")
                        .font(skin.displayFont(size: 21))
                        .foregroundStyle(skin.ink)

                    Spacer()

                    Text("0 tokens · Instant")
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.inkSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(skin.elevated, in: Capsule())

                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(skin.inkSecondary)
                            .frame(width: 30, height: 30)
                            .background(skin.elevated, in: Circle())
                    }
                }

                // Auto-preview card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: detectedHost.contains("x.com") ? "at" : (detectedHost.contains("github") ? "chevron.left.forwardslash.chevron.right" : "link"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skin.ink)
                            .frame(width: 22, height: 22)
                            .background(skin.void.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))

                        Text(detectedHost)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(skin.inkSecondary)
                    }

                    Text(sharedContent.isEmpty ? "Ready to capture…" : sharedContent)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(skin.ink)
                        .lineLimit(3)

                    Text(inferredTag)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(skin.inkSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(skin.elevated, in: Capsule())
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(skin.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(skin.line, lineWidth: 1))

                // 1-Tap Horizontal Drawer Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        drawerChip(slug: "auto", label: "Auto")
                        ForEach(cachedProjects) { proj in
                            drawerChip(slug: proj.slug, label: proj.name)
                        }
                        drawerChip(slug: "general", label: "General")
                    }
                }

                Divider().overlay(skin.line)

                // Optional 1-line note
                TextField("Add a quick thought… (optional)", text: $note)
                    .font(.system(size: 15))
                    .foregroundStyle(skin.ink)
                    .tint(skin.accent)

                if let statusBanner {
                    Text(statusBanner)
                        .font(.caption)
                        .foregroundStyle(skin.accent)
                }

                // Brushed-accent primary CTA
                Button {
                    Task { await commitCapture() }
                } label: {
                    HStack {
                        Spacer()
                        Text(saving ? "Capturing…" : "Capture to Nexus")
                            .font(.system(size: 16, weight: .semibold))
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(skin.accentInk)
                    .padding(.horizontal, 20)
                    .frame(height: 52)
                    .background(skin.accent, in: Capsule())
                }
                .disabled(saving || sharedContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.bottom, 10)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
            .background(.ultraThinMaterial)
            .background(skin.void.opacity(0.76))
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30))
            .overlay(
                UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30)
                    .stroke(skin.line.opacity(0.9), lineWidth: 1)
            )
        }
        .ignoresSafeArea(edges: .bottom)
        .preferredColorScheme(skin.colorScheme)
    }

    private func drawerChip(slug: String, label: String) -> some View {
        let selected = selectedDrawer == slug
        return Button {
            selectedDrawer = slug
        } label: {
            Text(label)
                .font(.system(size: 13.5, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? skin.accent : skin.inkSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(skin.elevated, in: Capsule())
                .overlay(
                    Capsule().stroke(selected ? skin.accent : skin.line, lineWidth: selected ? 1.4 : 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func commitCapture() async {
        saving = true
        let content = sharedContent.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetProjects = selectedDrawer == "auto" ? [] : [selectedDrawer]
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            _ = try await NexusClient.shared.createCapture(
                content: content,
                note: cleanNote.isEmpty ? nil : cleanNote,
                projects: targetProjects,
                skipEnrich: true,
                triggerHarvest: true
            )
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            onComplete()
        } catch {
            // Offline-proof: store in shared App Group queue so beach/flight captures never vanish
            NexusSharedStore.shared.enqueueOffline(
                QueuedCapture(content: content, note: cleanNote.isEmpty ? nil : cleanNote, projects: targetProjects)
            )
            statusBanner = "Queued offline — will sync when Nexus opens."
            try? await Task.sleep(nanoseconds: 700_000_000)
            onComplete()
        }
    }
}
