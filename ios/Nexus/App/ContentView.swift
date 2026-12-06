import SwiftUI
import UIKit

enum MobileTab: String, CaseIterable {
    case stream = "Stream"
    case cupboard = "Cupboard"
}

struct ContentView: View {
    @Binding var skin: NexusSkin
    @State private var tab: MobileTab = .stream
    @State private var captures: [Capture] = []
    @State private var projects: [BrainProject] = NexusSharedStore.shared.cachedProjects
    @State private var loading = true
    @State private var input = ""
    @State private var selectedCapture: Capture?
    @State private var selectedDrawerSlug: String?
    @State private var settingsOpen = false
    @State private var digesting = false
    @State private var digestNote: String?
    @State private var errorMessage: String?
    @State private var capturePulse = 0

    private var projectMap: [String: String] {
        Dictionary(uniqueKeysWithValues: projects.map { ($0.slug, $0.name) })
    }

    private var activeCaptures: [Capture] {
        captures.filter { $0.status != "archived" }
    }

    private var unsortedCount: Int {
        activeCaptures.filter { $0.status == "inbox" && $0.enrichStatus != "done" }.count
    }

    var body: some View {
        ZStack {
            skin.backdropView

            VStack(spacing: 0) {
                headerBar
                if let digestNote {
                    digestBanner(digestNote)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 6)
                }

                if tab == .stream {
                    streamBody
                } else {
                    cupboardBody
                }
            }
        }
        .task { await reloadAll() }
        .sheet(isPresented: $settingsOpen) {
            SettingsSheet(skin: $skin) {
                Task { await reloadAll() }
            }
            .preferredColorScheme(skin.colorScheme)
        }
        .sheet(item: $selectedCapture) { item in
            CaptureDetailSheet(
                capture: item,
                projects: projects,
                projectMap: projectMap,
                skin: skin,
                onRoute: { slugs in
                    Task {
                        if let updated = try? await NexusClient.shared.route(id: item.id, projects: slugs) {
                            replaceCapture(updated)
                            selectedCapture = updated
                        }
                    }
                },
                onTidy: {
                    Task {
                        if let updated = try? await NexusClient.shared.enrich(id: item.id) {
                            replaceCapture(updated)
                            selectedCapture = updated
                        }
                    }
                },
                onDelete: {
                    Task {
                        try? await NexusClient.shared.deleteCapture(id: item.id)
                        captures.removeAll { $0.id == item.id }
                        selectedCapture = nil
                    }
                }
            )
            .preferredColorScheme(skin.colorScheme)
        }
        .sensoryFeedback(.success, trigger: capturePulse)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Circle()
                    .fill(skin == .x ? Color.white : skin.accent)
                    .frame(width: 10, height: 10)
                Text("Nexus")
                    .font(skin.displayFont(size: 19))
                    .foregroundStyle(skin.ink)
            }

            Spacer()

            HStack(spacing: 2) {
                ForEach(MobileTab.allCases, id: \.self) { t in
                    Button {
                        withAnimation(.spring(duration: 0.28, bounce: 0)) {
                            tab = t
                            selectedDrawerSlug = nil
                        }
                    } label: {
                        Text(t.rawValue)
                            .font(.system(size: 13, weight: tab == t ? .semibold : .regular))
                            .foregroundStyle(tab == t ? skin.ink : skin.inkMuted)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(tab == t ? skin.elevated : .clear, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            if unsortedCount > 0 {
                Button {
                    Task { await runDigest() }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                            .foregroundStyle(skin.accent)
                        Text(digesting ? "…" : "\(unsortedCount)")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(skin.ink)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(skin.surface, in: Capsule())
                    .overlay(Capsule().stroke(skin.line, lineWidth: 1))
                }
                .disabled(digesting)
            }

            Button {
                settingsOpen = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14))
                    .foregroundStyle(skin.inkSecondary)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(skin.line.opacity(0.7)).frame(height: 0.5)
        }
    }

    private func digestBanner(_ text: String) -> some View {
        HStack {
            Image(systemName: "sparkles").foregroundStyle(skin.accent).font(.caption)
            Text(text).font(.caption).foregroundStyle(skin.inkSecondary)
            Spacer()
            Button { digestNote = nil } label: {
                Image(systemName: "xmark").font(.caption2).foregroundStyle(skin.inkMuted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(skin.surface)
        .overlay(Rectangle().fill(skin.accent.opacity(0.5)).frame(height: 1.5), alignment: .top)
    }

    // MARK: - Stream View

    private var streamBody: some View {
        VStack(spacing: 0) {
            // Calm capture bar
            HStack(spacing: 8) {
                TextField("Drop a link, thought, or paste…", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 15))
                    .foregroundStyle(skin.ink)
                    .tint(skin.accent)

                if input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("0 tokens")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                } else {
                    Button {
                        Task { await submitInput() }
                    } label: {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(skin.accentInk)
                            .frame(width: 30, height: 30)
                            .background(skin.accent, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(skin.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(skin.line, lineWidth: 1))
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            if loading {
                Spacer()
                ProgressView().tint(skin.accent)
                Spacer()
            } else if activeCaptures.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Circle().fill(skin.accent).frame(width: 7, height: 7)
                    Text("Still waters. Share from X or drop a note above.")
                        .font(.subheadline)
                        .foregroundStyle(skin.inkSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 36)
                Spacer()
            } else {
                List {
                    ForEach(activeCaptures) { item in
                        rowCard(item)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task {
                                        try? await NexusClient.shared.deleteCapture(id: item.id)
                                        captures.removeAll { $0.id == item.id }
                                    }
                                } label: {
                                    Label("Prune", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    UIPasteboard.general.string = item.formattedForAgent(projectNames: projectMap)
                                    capturePulse += 1
                                } label: {
                                    Label("Copy for Agent", systemImage: "doc.on.doc")
                                }
                                .tint(skin.accent)
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable { await reloadAll() }
            }
        }
    }

    private func rowCard(_ item: Capture) -> some View {
        Button {
            selectedCapture = item
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 6) {
                    Text(item.displayTitle)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(skin.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 4)

                    if item.enrichStatus == "done" {
                        Circle().fill(skin.accent.opacity(0.85)).frame(width: 6, height: 6)
                    }
                }

                HStack(spacing: 6) {
                    Text(item.source ?? item.kind)
                        .font(.system(size: 12))
                        .foregroundStyle(skin.inkMuted)

                    if let stars = item.meta?.stars {
                        Text("· ★ \(stars >= 1000 ? String(format: "%.1fk", Double(stars)/1000) : "\(stars)")")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                    }

                    if let slug = item.primaryDrawerSlug {
                        Text(slug == "general" ? "General" : (projectMap[slug] ?? slug))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(skin.inkSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(skin.elevated, in: RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(skin.line, lineWidth: 0.7))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .opacity(item.isDusty ? 0.55 : 1)
            .background(skin.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(skin.line.opacity(0.75), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Cupboard View

    private var cupboardBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let slug = selectedDrawerSlug {
                    Button {
                        selectedDrawerSlug = nil
                    } label: {
                        Label("The Cupboard", systemImage: "chevron.left")
                            .font(.subheadline)
                            .foregroundStyle(skin.inkMuted)
                    }
                    .padding(.top, 8)

                    Text(slug == "unsorted" ? "Unsorted" : (projectMap[slug] ?? slug.capitalized))
                        .font(skin.displayFont(size: 28))
                        .foregroundStyle(skin.ink)

                    let items = capturesInDrawer(slug)
                    ForEach(items) { item in
                        rowCard(item)
                    }
                } else {
                    Text("The Cupboard")
                        .font(skin.displayFont(size: 30))
                        .foregroundStyle(skin.ink)
                        .padding(.top, 10)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        drawerTile(slug: "unsorted", title: "Unsorted", count: capturesInDrawer("unsorted").count, accentDot: true)
                        ForEach(projects) { p in
                            drawerTile(slug: p.slug, title: p.name, count: capturesInDrawer(p.slug).count, accentDot: false)
                        }
                        drawerTile(slug: "general", title: "General", count: capturesInDrawer("general").count, accentDot: false)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .refreshable { await reloadAll() }
    }

    private func drawerTile(slug: String, title: String, count: Int, accentDot: Bool) -> some View {
        Button {
            selectedDrawerSlug = slug
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 3)
                        .fill(skin.line)
                        .frame(width: 34, height: 4)
                    Spacer()
                }
                HStack(spacing: 6) {
                    if accentDot {
                        Circle().fill(skin.accent).frame(width: 7, height: 7)
                    }
                    Text(title)
                        .font(skin.displayFont(size: 17))
                        .foregroundStyle(skin.ink)
                        .lineLimit(1)
                }
                Text("\(count) items")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(skin.inkMuted)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(skin.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(skin.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func capturesInDrawer(_ slug: String) -> [Capture] {
        if slug == "unsorted" {
            return activeCaptures.filter { $0.status == "inbox" && $0.projects.isEmpty }
        }
        return activeCaptures.filter {
            $0.projects.contains(slug) || ($0.projects.isEmpty && $0.suggestedProject == slug)
        }
    }

    // MARK: - Networking

    private func reloadAll() async {
        errorMessage = nil
        _ = await NexusClient.shared.flushOfflineQueue()
        do {
            async let c = NexusClient.shared.listCaptures(status: "all", limit: 140)
            async let p = NexusClient.shared.listProjects()
            captures = try await c
            projects = try await p
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }

    private func submitInput() async {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        input = ""
        do {
            let created = try await NexusClient.shared.createCapture(content: trimmed)
            captures.insert(created, at: 0)
            capturePulse += 1
        } catch {
            NexusSharedStore.shared.enqueueOffline(QueuedCapture(content: trimmed, note: nil, projects: []))
            errorMessage = "Saved offline — will sync automatically."
        }
    }

    private func runDigest() async {
        digesting = true
        defer { digesting = false }
        do {
            let report = try await NexusClient.shared.runDigest(limit: 10)
            for c in report.captures { replaceCapture(c) }
            digestNote = report.summary
            capturePulse += 1
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func replaceCapture(_ next: Capture) {
        if let idx = captures.firstIndex(where: { $0.id == next.id }) {
            captures[idx] = next
        }
    }
}

private struct CaptureDetailSheet: View {
    let capture: Capture
    let projects: [BrainProject]
    let projectMap: [String: String]
    let skin: NexusSkin
    let onRoute: ([String]) -> Void
    let onTidy: () -> Void
    let onDelete: () -> Void

    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(capture.displayTitle)
                        .font(skin.displayFont(size: 22))
                        .foregroundStyle(skin.ink)

                    if let takeaway = capture.takeaway, !takeaway.isEmpty {
                        Text("✦ \(takeaway)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(skin.ink)
                    }

                    if let summary = capture.summary, !summary.isEmpty {
                        Text(summary)
                            .font(.subheadline)
                            .foregroundStyle(skin.inkSecondary)
                    } else if capture.kind == "text" {
                        Text(capture.content)
                            .font(.subheadline)
                            .foregroundStyle(skin.inkSecondary)
                    }

                    // 1-tap Drawer chips
                    VStack(alignment: .leading, spacing: 8) {
                        Text("DRAWER")
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(projects) { p in
                                    let active = capture.projects.contains(p.slug)
                                    Button(p.name) {
                                        onRoute([p.slug])
                                    }
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(active ? skin.accentInk : skin.inkSecondary)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(active ? skin.accent : skin.elevated, in: Capsule())
                                    .overlay(Capsule().stroke(skin.line, lineWidth: active ? 0 : 1))
                                }
                                Button("General") { onRoute(["general"]) }
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(skin.inkSecondary)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(skin.elevated, in: Capsule())
                                    .overlay(Capsule().stroke(skin.line, lineWidth: 1))
                            }
                        }
                    }

                    // Actions
                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = capture.formattedForAgent(projectNames: projectMap)
                            copied = true
                        } label: {
                            Label(copied ? "Copied" : "Copy for Agent", systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(skin.accent, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(skin.accentInk)
                        }

                        Button {
                            onTidy()
                        } label: {
                            Image(systemName: "wand.and.stars")
                                .frame(width: 46, height: 44)
                                .background(skin.elevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(skin.ink)
                        }

                        if let urlStr = capture.url, let url = URL(string: urlStr) {
                            Link(destination: url) {
                                Image(systemName: "arrow.up.right")
                                    .frame(width: 46, height: 44)
                                    .background(skin.elevated, in: RoundedRectangle(cornerRadius: 12))
                                    .foregroundStyle(skin.ink)
                            }
                        }

                        Button(role: .destructive) {
                            onDelete()
                        } label: {
                            Image(systemName: "trash")
                                .frame(width: 46, height: 44)
                                .background(skin.elevated, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.red)
                        }
                    }
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .background(skin.void)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
