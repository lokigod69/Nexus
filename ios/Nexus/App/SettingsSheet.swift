import SwiftUI
import UIKit

/// VisionOS-grade custom crystal-glass Settings sheet (zero generic SwiftUI `Form`).
/// Houses Visual World selector (instant live Metal crossfade), Server + Token credentials
/// persisted in the shared App Group (`group.com.deepbluedodo.nexus`), connection probe,
/// and Offline Share Queue status.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var skin: NexusSkin
    let onSaved: () -> Void

    @State private var baseURL: String = NexusSharedStore.shared.baseURL
    @State private var token: String = NexusSharedStore.shared.token
    @State private var revealToken = false
    @State private var testing = false
    @State private var connectionMessage: String?
    @State private var connectionHealthy: Bool?
    @State private var flushing = false
    @State private var queueCount: Int = NexusSharedStore.shared.offlineQueue.count
    @State private var hapticTick = 0

    var body: some View {
        ZStack {
            LiquidPourBackdrop(skin: skin, pulseTrigger: hapticTick)

            VStack(spacing: 0) {
                topBar

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        visualWorldsSection
                        credentialsSection
                        shareExtensionSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 34)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: hapticTick)
        .presentationDragIndicator(.visible)
    }

    // MARK: - Custom Header Bar

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(skin.inkSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .crystalSurface(skin: skin, cornerRadius: 999)
            }
            .buttonStyle(TactilePressStyle())

            Spacer()

            HStack(spacing: 7) {
                skin.brandOrb(size: 14)
                Text("Studio Settings")
                    .font(skin.displayFont(size: 17, weight: .bold))
                    .foregroundStyle(skin.ink)
            }

            Spacer()

            Button {
                saveAndClose()
            } label: {
                Text("Save")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(skin.accentInk)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background(skin.accent, in: Capsule())
            }
            .buttonStyle(TactilePressStyle())
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    // MARK: - Visual World Showcase Grid

    private var visualWorldsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeading("VISUAL WORLD")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(NexusSkin.allCases) { option in
                    let active = skin == option
                    Button {
                        withAnimation(.spring(duration: 0.34, bounce: 0.12)) {
                            skin = option
                            NexusSharedStore.shared.skin = option
                        }
                        hapticTick += 1
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Circle()
                                    .fill(option.swatchStyle)
                                    .frame(width: 24, height: 24)
                                    .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1))
                                    .shadow(color: option.swatchColor.opacity(0.35), radius: 5, y: 2)

                                Spacer()

                                if active {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 17))
                                        .foregroundStyle(skin.accent)
                                }
                            }

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(option.displayName)
                                    .font(skin.displayFont(size: 15, weight: .bold))
                                    .foregroundStyle(skin.ink)
                                    .lineLimit(1)

                                Text(option.tagline)
                                    .font(.system(size: 11))
                                    .foregroundStyle(skin.inkMuted)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, minHeight: 106, alignment: .topLeading)
                        .crystalSurface(skin: skin, cornerRadius: 18, elevated: active, highlightAccent: active)
                    }
                    .buttonStyle(TactilePressStyle())
                }
            }
        }
    }

    // MARK: - Server & Token Card

    private var credentialsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeading("CLOUDFLARE WORKERS + D1 BRAIN")

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Endpoint URL")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skin.inkSecondary)
                        Spacer()
                        Button("Use default") {
                            baseURL = NexusSharedStore.defaultBaseURL
                        }
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.accent)
                    }

                    TextField("https://nexus.deepbluedodo.com", text: $baseURL)
                        .font(.system(size: 14.5, design: .monospaced))
                        .foregroundStyle(skin.ink)
                        .tint(skin.accent)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(skin.elevated.opacity(0.85), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(skin.line, lineWidth: 0.9))
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("x-nexus-token")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(skin.inkSecondary)
                        Spacer()
                        Button {
                            if let clip = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !clip.isEmpty {
                                token = clip
                                hapticTick += 1
                            }
                        } label: {
                            Label("Paste", systemImage: "doc.on.clipboard")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(skin.accent)
                        }
                    }

                    HStack(spacing: 8) {
                        Group {
                            if revealToken {
                                TextField("Paste NEXUS_PASSWORD", text: $token)
                            } else {
                                SecureField("Paste NEXUS_PASSWORD", text: $token)
                            }
                        }
                        .font(.system(size: 14.5, design: .monospaced))
                        .foregroundStyle(skin.ink)
                        .tint(skin.accent)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        Button {
                            revealToken.toggle()
                        } label: {
                            Image(systemName: revealToken ? "eye.slash" : "eye")
                                .font(.system(size: 13.5))
                                .foregroundStyle(skin.inkMuted)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(skin.elevated.opacity(0.85), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(skin.line, lineWidth: 0.9))
                }

                HStack(spacing: 10) {
                    Button {
                        Task { await runConnectionProbe() }
                    } label: {
                        HStack(spacing: 6) {
                            if testing {
                                ProgressView().controlSize(.mini).tint(skin.ink)
                            } else {
                                Image(systemName: "bolt.horizontal.circle")
                                    .font(.system(size: 13.5))
                            }
                            Text(testing ? "Testing…" : "Test Connection")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(skin.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .background(skin.elevated, in: Capsule())
                        .overlay(Capsule().stroke(skin.lineStrong, lineWidth: 0.9))
                    }
                    .buttonStyle(TactilePressStyle())
                    .disabled(testing)

                    if let msg = connectionMessage {
                        HStack(spacing: 5) {
                            Image(systemName: connectionHealthy == true ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(connectionHealthy == true ? .green : skin.danger)
                            Text(msg)
                                .font(.system(size: 12))
                                .foregroundStyle(skin.inkSecondary)
                                .lineLimit(2)
                        }
                    }
                }
            }
            .padding(16)
            .crystalSurface(skin: skin, cornerRadius: 20)
        }
    }

    // MARK: - Share Extension & App Group Sync Card

    private var shareExtensionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeading("IOS SHARE EXTENSION & APP GROUP")

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Shared App Group")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(skin.ink)
                        Text(NexusSharedStore.appGroupID)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                    }
                    Spacer()
                    Text("\(NexusSharedStore.shared.cachedProjects.count) drawers")
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(skin.accentSoft, in: Capsule())
                }

                Rectangle().fill(skin.line.opacity(0.75)).frame(height: 0.7)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Offline Capture Queue")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(skin.ink)
                        Text("Captures made offline sync automatically.")
                            .font(.system(size: 12))
                            .foregroundStyle(skin.inkMuted)
                    }
                    Spacer()
                    Text("\(queueCount)")
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(queueCount > 0 ? skin.accent : skin.inkSecondary)

                    if queueCount > 0 {
                        Button {
                            Task {
                                flushing = true
                                _ = await NexusClient.shared.flushOfflineQueue()
                                queueCount = NexusSharedStore.shared.offlineQueue.count
                                flushing = false
                            }
                        } label: {
                            Text(flushing ? "Syncing…" : "Sync")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(skin.accentInk)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(skin.accent, in: Capsule())
                        }
                        .disabled(flushing)
                    }
                }
            }
            .padding(16)
            .crystalSurface(skin: skin, cornerRadius: 20)
        }
    }

    private func sectionHeading(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
            .tracking(1.2)
            .foregroundStyle(skin.inkMuted)
            .padding(.leading, 4)
    }

    private func runConnectionProbe() async {
        testing = true
        defer { testing = false }
        do {
            let count = try await NexusClient.shared.testConnection(baseURL: baseURL, token: token)
            connectionHealthy = true
            connectionMessage = "Connected · \(count) drawers synced"
            hapticTick += 1
        } catch {
            connectionHealthy = false
            connectionMessage = error.localizedDescription
        }
    }

    private func saveAndClose() {
        NexusSharedStore.shared.baseURL = baseURL
        NexusSharedStore.shared.token = token
        NexusSharedStore.shared.skin = skin
        onSaved()
        dismiss()
    }
}
