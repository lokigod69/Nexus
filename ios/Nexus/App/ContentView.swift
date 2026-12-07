import SwiftUI
import UIKit

enum MobileTab: String, CaseIterable {
    case stream = "Stream"
    case cupboard = "Cupboard"
    case constellation = "Map"

    var fullTitle: String {
        switch self {
        case .stream: return "Stream"
        case .cupboard: return "Cupboard"
        case .constellation: return "Constellation"
        }
    }
}

struct ContentView: View {
    @Binding var skin: NexusSkin
    @Namespace private var navNamespace

    @State private var tab: MobileTab = {
        switch NexusDemoFixtures.initialTabOverride {
        case "cupboard": return .cupboard
        case "constellation", "map": return .constellation
        default: return .stream
        }
    }()
    @State private var captures: [Capture] = NexusDemoFixtures.isEnabled ? NexusDemoFixtures.captures : NexusSharedStore.shared.cachedCaptures
    @State private var projects: [BrainProject] = NexusDemoFixtures.isEnabled ? NexusDemoFixtures.projects : NexusSharedStore.shared.cachedProjects
    @State private var loading = !NexusDemoFixtures.isEnabled
    @State private var input = ""
    @State private var autoAI = false
    @State private var expandedCaptureId: String?
    @State private var selectedCapture: Capture?
    @State private var selectedDrawerSlug: String?
    @State private var settingsOpen = ProcessInfo.processInfo.arguments.contains("--open-settings")
    @State private var addDrawerOpen = false
    @State private var newDrawerName = ""
    @State private var newDrawerDescription = ""
    @State private var savingDrawer = false
    @State private var digesting = false
    @State private var enrichingIds: Set<String> = []
    @State private var toastMessage: String?
    @State private var errorMessage: String?
    @State private var capturePulse = 0
    @State private var selectionPulse = 0
    @State private var liquidPointer = CGPoint(x: 0.5, y: 0.38)
    @State private var copiedDrawer = false

    private var projectMap: [String: String] {
        Dictionary(uniqueKeysWithValues: projects.map { ($0.slug, $0.name) })
    }

    private var activeCaptures: [Capture] {
        captures.filter { $0.status != "archived" }
    }

    private var unsortedCount: Int {
        activeCaptures.filter { $0.status == "inbox" && $0.enrichStatus != "done" }.count
    }

    private var dustyCaptures: [Capture] {
        activeCaptures.filter(\.isDusty)
    }

    var body: some View {
        ZStack {
            // Thermal-optimized quarter-res Metal Liquid Pour / Velvet Pour / X OLED / Porcelain backdrop
            // Pauses automatically while any modal sheet is presented so two Metal views never run at once.
            LiquidPourBackdrop(
                skin: skin,
                pulseTrigger: capturePulse,
                pointerNormalized: liquidPointer,
                isPaused: settingsOpen || selectedCapture != nil || addDrawerOpen
            )

            VStack(spacing: 0) {
                headerBar

                if let errorMessage {
                    errorBanner(errorMessage)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }

                // Active Spatial View
                Group {
                    switch tab {
                    case .stream:
                        streamBody
                    case .cupboard:
                        cupboardBody
                    case .constellation:
                        ConstellationView(
                            captures: captures,
                            projects: projects,
                            projectMap: projectMap,
                            skin: skin,
                            onInspectFull: { item in
                                selectedCapture = item
                            },
                            onCopyAgent: { item in
                                copyText(item.formattedForAgent(projectNames: projectMap), toast: "Copied for Agent")
                            },
                            onCopySamantha: { item in
                                copyText(item.formattedForSamantha(projectNames: projectMap), toast: "Copied for Samantha")
                            },
                            onTidy: { item in
                                Task { await enrichCapture(item) }
                            },
                            onPrune: { item in
                                Task { await pruneCapture(item) }
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Floating frosted toast notification pill
            if let toastMessage {
                VStack {
                    Spacer()
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skin.accent)
                        Text(toastMessage)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(skin.ink)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .crystalSurface(skin: skin, cornerRadius: 999, elevated: true)
                    .padding(.bottom, 22)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .task {
            if !NexusDemoFixtures.isEnabled {
                await reloadAll()
            }
        }
        .sheet(isPresented: $settingsOpen) {
            SettingsSheet(skin: $skin) {
                Task { await reloadAll() }
            }
            .preferredColorScheme(skin.colorScheme)
        }
        .sheet(isPresented: $addDrawerOpen) {
            addDrawerSheet
                .preferredColorScheme(skin.colorScheme)
        }
        .sheet(item: $selectedCapture) { item in
            CaptureDetailSheet(
                capture: item,
                projects: projects,
                projectMap: projectMap,
                skin: skin,
                onRoute: { slugs in
                    Task { await routeCapture(item, to: slugs) }
                },
                onTidy: {
                    Task { await enrichCapture(item) }
                },
                onArchiveToggle: {
                    Task { await toggleArchive(item) }
                },
                onNoosphere: {
                    Task { await pushNoosphere(item) }
                },
                onDelete: {
                    Task {
                        await pruneCapture(item)
                        selectedCapture = nil
                    }
                }
            )
            .preferredColorScheme(skin.colorScheme)
        }
        .sensoryFeedback(.success, trigger: capturePulse)
        .sensoryFeedback(.selection, trigger: selectionPulse)
    }

    // MARK: - Adaptive Studio Header

    @ViewBuilder
    private var headerBar: some View {
        if skin == .x {
            xSignalHeader
        } else {
            floatingCrystalHeader
        }
    }

    private var floatingCrystalHeader: some View {
        HStack(spacing: 10) {
            // Left: Standalone gleaming pearl orb directly on the canvas (44×44 bulletproof tap area)
            Button {
                withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                    tab = .stream
                    selectedDrawerSlug = nil
                }
                selectionPulse += 1
            } label: {
                skin.brandOrb(size: 26)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(TactilePressStyle())
            .accessibilityLabel("Nexus — Stream")

            Spacer(minLength: 2)

            // Center: Single clean floating segmented glass pill (no outer wrapper bar!)
            HStack(spacing: 2) {
                ForEach(MobileTab.allCases, id: \.self) { t in
                    let active = tab == t
                    Button {
                        withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                            tab = t
                            if t != .cupboard { selectedDrawerSlug = nil }
                        }
                        selectionPulse += 1
                    } label: {
                        Text(t.rawValue)
                            .font(.system(size: 13.5, weight: active ? .semibold : .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundStyle(active ? skin.ink : skin.inkSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background {
                                if active {
                                    Capsule()
                                        .fill(skin.elevated)
                                        .shadow(color: skin.ambientShadowColor.opacity(0.6), radius: 4, y: 1.5)
                                        .matchedGeometryEffect(id: "studio-tab-pill", in: navNamespace)
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                }
            }
            .padding(3.5)
            .crystalSurface(skin: skin, cornerRadius: 999)

            Spacer(minLength: 2)

            // Right: Clean borderless action icons with full 44pt Apple HIG tap targets
            HStack(spacing: 0) {
                if unsortedCount > 0 {
                    Button {
                        Task { await runDigest() }
                    } label: {
                        HStack(spacing: 3) {
                            if digesting {
                                ProgressView().controlSize(.mini).tint(skin.accent)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(skin.accent)
                            }
                            Text(digesting ? "…" : "\(unsortedCount)")
                                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(skin.ink)
                        }
                        .padding(.horizontal, 8)
                        .frame(minHeight: 42)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactilePressStyle())
                    .disabled(digesting)
                    .accessibilityLabel("Tidy \(unsortedCount) unsorted captures")
                }

                Button {
                    settingsOpen = true
                    selectionPulse += 1
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17.5, weight: .semibold))
                        .foregroundStyle(skin.ink)
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(TactilePressStyle())
                .accessibilityLabel("Studio Settings")
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    private var xSignalHeader: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    withAnimation(.spring(duration: 0.3, bounce: 0.08)) {
                        tab = .stream
                        selectedDrawerSlug = nil
                    }
                } label: {
                    HStack(spacing: 8) {
                        skin.brandOrb(size: 15)
                        Text("Nexus")
                            .font(skin.displayFont(size: 17.5, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                if unsortedCount > 0 {
                    Button {
                        Task { await runDigest() }
                    } label: {
                        Text(digesting ? "Tidying…" : "Tidy \(unsortedCount)")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(hex: 0x1D9BF0), in: Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                    .disabled(digesting)
                }

                Button {
                    settingsOpen = true
                    selectionPulse += 1
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(skin.inkSecondary)
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 8)

            // X.com 3-tab underline bar
            HStack(spacing: 0) {
                ForEach(MobileTab.allCases, id: \.self) { t in
                    let active = tab == t
                    Button {
                        withAnimation(.spring(duration: 0.32, bounce: 0.1)) {
                            tab = t
                            if t != .cupboard { selectedDrawerSlug = nil }
                        }
                        selectionPulse += 1
                    } label: {
                        VStack(spacing: 8) {
                            Text(t.fullTitle)
                                .font(.system(size: 14, weight: active ? .bold : .medium))
                                .foregroundStyle(active ? Color(hex: 0xE7E9EA) : Color(hex: 0x71767B))
                                .padding(.top, 4)

                            ZStack {
                                Color.clear.frame(height: 3)
                                if active {
                                    Capsule()
                                        .fill(Color(hex: 0x1D9BF0))
                                        .frame(width: 56, height: 3)
                                        .matchedGeometryEffect(id: "x-tab-underline", in: navNamespace)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Rectangle()
                .fill(Color(hex: 0x2F3336))
                .frame(height: 0.7)
        }
        .background(Color.black)
    }

    // MARK: - Dual-Personality Capture Bar

    @ViewBuilder
    private var captureBar: some View {
        let hasInput = !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        if skin == .x {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: 0x16181C))
                            .frame(width: 40, height: 40)
                            .overlay(Circle().stroke(Color(hex: 0x2F3336), lineWidth: 1))
                        Text("N")
                            .font(skin.displayFont(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Drop a link, X post, or thought…", text: $input, axis: .vertical)
                            .lineLimit(1...4)
                            .font(.system(size: 16.5))
                            .foregroundStyle(skin.ink)
                            .tint(skin.accent)
                            .padding(.top, 6)

                        HStack(spacing: 10) {
                            Spacer()

                            Button {
                                autoAI.toggle()
                                selectionPulse += 1
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(autoAI ? skin.accent : Color(hex: 0x71767B))
                                        .frame(width: 8, height: 8)
                                    Text(autoAI ? "AI enrich" : "0 tokens")
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundStyle(autoAI ? skin.accent : skin.inkMuted)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .overlay(
                                    Capsule().stroke(autoAI ? skin.accent.opacity(0.65) : Color(hex: 0x2F3336), lineWidth: 1)
                                )
                            }
                            .buttonStyle(TactilePressStyle())

                            Button {
                                Task { await submitInput() }
                            } label: {
                                Text("Capture")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 8)
                                    .background(Color(hex: 0xEFF3F4), in: Capsule())
                            }
                            .buttonStyle(TactilePressStyle())
                            .opacity(hasInput ? 1.0 : 0.45)
                            .disabled(!hasInput)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.black)

                Rectangle()
                    .fill(Color(hex: 0x2F3336))
                    .frame(height: 0.7)
            }
        } else {
            HStack(spacing: 9) {
                TextField("Drop a link, X post, or thought…", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 15))
                    .foregroundStyle(skin.ink)
                    .tint(skin.accent)

                Button {
                    autoAI.toggle()
                    selectionPulse += 1
                } label: {
                    HStack(spacing: 4) {
                        if autoAI {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                        }
                        Text(autoAI ? "AI" : "0 tokens")
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    }
                    .foregroundStyle(autoAI ? skin.accent : skin.inkMuted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(autoAI ? skin.accentSoft : skin.elevated.opacity(0.55), in: Capsule())
                }
                .buttonStyle(TactilePressStyle())

                if hasInput {
                    Button {
                        Task { await submitInput() }
                    } label: {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(skin.accentInk)
                            .frame(width: 32, height: 32)
                            .background(skin.accent, in: Circle())
                    }
                    .buttonStyle(TactilePressStyle())
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .crystalSurface(skin: skin, cornerRadius: 22)
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 10)
            .animation(.spring(duration: 0.28, bounce: 0.14), value: hasInput)
        }
    }

    // MARK: - Stream View (`ScrollView` + `LazyVStack`, Zero Stock `List`)

    private var streamBody: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                captureBar

                if loading && activeCaptures.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView().tint(skin.accent)
                        Text("Syncing Nexus…")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(skin.inkMuted)
                    }
                    .padding(.top, 70)
                } else if !NexusSharedStore.shared.hasCredentials && activeCaptures.isEmpty && !NexusDemoFixtures.isEnabled {
                    onboardingCard
                        .padding(.horizontal, 16)
                        .padding(.top, 26)
                } else if activeCaptures.isEmpty {
                    VStack(spacing: 12) {
                        skin.brandOrb(size: 28)
                        Text("Still waters. Share from X or drop a link above.")
                            .font(.system(size: 14.5))
                            .foregroundStyle(skin.inkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 34)
                    .padding(.top, 68)
                } else {
                    LazyVStack(spacing: skin == .x ? 0 : 12) {
                        ForEach(activeCaptures) { item in
                            StreamCardView(
                                capture: item,
                                projectMap: projectMap,
                                skin: skin,
                                isExpanded: expandedCaptureId == item.id,
                                isEnriching: enrichingIds.contains(item.id),
                                onToggleExpand: {
                                    withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                                        expandedCaptureId = expandedCaptureId == item.id ? nil : item.id
                                    }
                                    selectionPulse += 1
                                },
                                onInspect: {
                                    selectedCapture = item
                                },
                                onCopyAgent: {
                                    copyText(item.formattedForAgent(projectNames: projectMap), toast: "Copied for Agent")
                                },
                                onCopySamantha: {
                                    copyText(item.formattedForSamantha(projectNames: projectMap), toast: "Copied for Samantha")
                                },
                                onTidy: {
                                    Task { await enrichCapture(item) }
                                },
                                onRouteQuick: { slugs in
                                    Task { await routeCapture(item, to: slugs) }
                                },
                                onArchiveToggle: {
                                    Task { await toggleArchive(item) }
                                },
                                onPrune: {
                                    Task { await pruneCapture(item) }
                                }
                            )
                        }
                    }
                    .padding(.horizontal, skin == .x ? 0 : 14)
                    .padding(.top, skin == .x ? 0 : 4)
                    .padding(.bottom, 34)
                }
            }
        }
        .refreshable {
            if !NexusDemoFixtures.isEnabled {
                await reloadAll()
            }
        }
    }

    private var onboardingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                skin.brandOrb(size: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect your Nexus brain")
                        .font(skin.displayFont(size: 18, weight: .bold))
                        .foregroundStyle(skin.ink)
                    Text("https://nexus.deepbluedodo.com")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                }
            }

            Text("Paste your Nexus token once in Settings — it syncs automatically to the iOS Share Sheet Extension so you can capture X posts & GitHub repos in one tap.")
                .font(.system(size: 14))
                .foregroundStyle(skin.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                settingsOpen = true
            } label: {
                HStack {
                    Text("Open Settings")
                        .font(.system(size: 14.5, weight: .semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13.5, weight: .semibold))
                }
                .foregroundStyle(skin.accentInk)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(skin.accent, in: Capsule())
            }
            .buttonStyle(TactilePressStyle())
        }
        .padding(18)
        .crystalSurface(skin: skin, cornerRadius: 22, elevated: true)
    }

    // MARK: - Cupboard View (Glossy Refractive Cabinet)

    private var cupboardBody: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if let slug = selectedDrawerSlug {
                    drawerDetailContent(slug: slug)
                } else {
                    drawerCabinetGrid
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 36)
        }
        .refreshable {
            if !NexusDemoFixtures.isEnabled {
                await reloadAll()
            }
        }
    }

    private var drawerCabinetGrid: some View {
        let totalDrawers = projects.count + 3 // Unsorted + custom projects + General + Dusty
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("The Cupboard")
                        .font(skin.displayFont(size: 30, weight: .bold))
                        .tracking(-0.7)
                        .foregroundStyle(skin.ink)

                    Text("\(totalDrawers) drawers · \(activeCaptures.count) captures · \(unsortedCount) unsorted")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(skin.inkSecondary)
                }

                Spacer()

                Button {
                    newDrawerName = ""
                    newDrawerDescription = ""
                    addDrawerOpen = true
                    selectionPulse += 1
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                        Text("Drawer")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(skin.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7.5)
                    .crystalSurface(skin: skin, cornerRadius: 999)
                }
                .buttonStyle(TactilePressStyle())
            }
            .padding(.horizontal, 4)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                drawerTile(
                    slug: "unsorted",
                    title: "Unsorted",
                    items: capturesInDrawer("unsorted"),
                    subtitleFallback: "Everything filed cleanly",
                    accentDot: true,
                    isDusty: false
                )

                ForEach(projects) { p in
                    drawerTile(
                        slug: p.slug,
                        title: p.name,
                        items: capturesInDrawer(p.slug),
                        subtitleFallback: p.description.isEmpty ? "Quiet project drawer" : p.description,
                        accentDot: false,
                        isDusty: false
                    )
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await removeProjectDrawer(slug: p.slug) }
                        } label: {
                            Label("Remove Drawer", systemImage: "trash")
                        }
                    }
                }

                drawerTile(
                    slug: "general",
                    title: "General",
                    items: capturesInDrawer("general"),
                    subtitleFallback: "Cross-project ideas & links",
                    accentDot: false,
                    isDusty: false
                )

                drawerTile(
                    slug: "dusty",
                    title: "Dusty · 30d+",
                    items: dustyCaptures,
                    subtitleFallback: "Untouched 30d+ captures settle here",
                    accentDot: false,
                    isDusty: true
                )
            }
        }
    }

    private var addDrawerSheet: some View {
        let canAdd = !newDrawerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !savingDrawer
        return ZStack {
            LiquidPourBackdrop(skin: skin)

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button("Cancel") { addDrawerOpen = false }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(skin.inkSecondary)

                    Spacer()

                    Text("New Drawer")
                        .font(skin.displayFont(size: 17, weight: .bold))
                        .foregroundStyle(skin.ink)

                    Spacer()

                    Button {
                        Task { await createProjectDrawer() }
                    } label: {
                        Text(savingDrawer ? "Adding…" : "Add")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(skin.accentInk)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 7)
                            .background(skin.accent, in: Capsule())
                    }
                    .disabled(!canAdd)
                    .opacity(canAdd ? 1 : 0.45)
                }

                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PROJECT NAME")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(skin.inkMuted)
                        TextField("e.g. Samantha, Animal Studio", text: $newDrawerName)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(skin.ink)
                            .tint(skin.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(skin.elevated.opacity(0.9), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(skin.line, lineWidth: 0.9))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("SHORT NOTE (OPTIONAL)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(skin.inkMuted)
                        TextField("What belongs in this drawer?", text: $newDrawerDescription)
                            .font(.system(size: 15))
                            .foregroundStyle(skin.ink)
                            .tint(skin.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(skin.elevated.opacity(0.9), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(skin.line, lineWidth: 0.9))
                    }
                }
                .padding(16)
                .crystalSurface(skin: skin, cornerRadius: 20)

                Text("Synced immediately to Cloudflare D1 and your iOS Share Sheet drawer chips. Long-press any custom drawer to remove it.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(skin.inkMuted)
                    .padding(.horizontal, 4)

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func drawerDetailContent(slug: String) -> some View {
        let title: String = {
            if slug == "unsorted" { return "Unsorted" }
            if slug == "general" { return "General" }
            if slug == "dusty" { return "Dusty · 30d+" }
            return projectMap[slug] ?? slug.capitalized
        }()
        let items = capturesInDrawer(slug)

        return VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                    selectedDrawerSlug = nil
                }
                selectionPulse += 1
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text("The Cupboard")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .foregroundStyle(skin.inkSecondary)
            }
            .buttonStyle(TactilePressStyle())

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(skin.displayFont(size: 28, weight: .bold))
                        .tracking(-0.6)
                        .foregroundStyle(skin.ink)
                    Text("\(items.count) \(items.count == 1 ? "capture" : "captures")")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                }

                Spacer()

                if !items.isEmpty {
                    Button {
                        let md = Capture.formattedDrawerBundle(
                            drawerName: title,
                            captures: items,
                            projectNames: projectMap
                        )
                        copyText(md, toast: "Copied \(title) drawer")
                        copiedDrawer = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { copiedDrawer = false }
                    } label: {
                        Label(copiedDrawer ? "Copied" : "Copy Drawer", systemImage: copiedDrawer ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(skin.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .crystalSurface(skin: skin, cornerRadius: 999)
                    }
                    .buttonStyle(TactilePressStyle())
                }
            }

            if items.isEmpty {
                Text("This drawer is quiet.")
                    .font(.subheadline)
                    .foregroundStyle(skin.inkMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
            } else {
                LazyVStack(spacing: skin == .x ? 0 : 12) {
                    ForEach(items) { item in
                        StreamCardView(
                            capture: item,
                            projectMap: projectMap,
                            skin: skin,
                            isExpanded: expandedCaptureId == item.id,
                            isEnriching: enrichingIds.contains(item.id),
                            dustyMode: slug == "dusty",
                            onToggleExpand: {
                                withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                                    expandedCaptureId = expandedCaptureId == item.id ? nil : item.id
                                }
                                selectionPulse += 1
                            },
                            onInspect: { selectedCapture = item },
                            onCopyAgent: { copyText(item.formattedForAgent(projectNames: projectMap), toast: "Copied for Agent") },
                            onCopySamantha: { copyText(item.formattedForSamantha(projectNames: projectMap), toast: "Copied for Samantha") },
                            onTidy: { Task { await enrichCapture(item) } },
                            onRouteQuick: { slugs in Task { await routeCapture(item, to: slugs) } },
                            onArchiveToggle: { Task { await toggleArchive(item) } },
                            onPrune: { Task { await pruneCapture(item) } }
                        )
                    }
                }
            }
        }
    }

    private func drawerTile(
        slug: String,
        title: String,
        items: [Capture],
        subtitleFallback: String,
        accentDot: Bool,
        isDusty: Bool
    ) -> some View {
        let previewText: String = items.isEmpty
            ? subtitleFallback
            : items.prefix(2).map(\.displayTitle).joined(separator: " · ")

        return Button {
            withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                selectedDrawerSlug = slug
            }
            selectionPulse += 1
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                // Signature recessed top cabinet thumb-notch
                HStack {
                    Spacer()
                    UnevenRoundedRectangle(
                        topLeadingRadius: 0,
                        bottomLeadingRadius: 6,
                        bottomTrailingRadius: 6,
                        topTrailingRadius: 0
                    )
                    .fill(skin.notchBg)
                    .frame(width: 44, height: 6)
                    .overlay(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 6,
                            bottomTrailingRadius: 6,
                            topTrailingRadius: 0
                        )
                        .stroke(skin.line.opacity(0.85), lineWidth: 0.7)
                    )
                    Spacer()
                }

                HStack(spacing: 6) {
                    if accentDot {
                        Circle()
                            .fill(skin.accent)
                            .frame(width: 7.5, height: 7.5)
                            .shadow(color: skin.accentGlow, radius: 4)
                    }
                    Text(title)
                        .font(skin.displayFont(size: 16.5, weight: .bold))
                        .foregroundStyle(skin.ink)
                        .lineLimit(1)
                }

                Text(previewText)
                    .font(.system(size: 12.5))
                    .foregroundStyle(skin.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 2)

                HStack {
                    Text("\(items.count) \(items.count == 1 ? "item" : "items")")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(skin.inkMuted.opacity(0.8))
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
            .crystalSurface(skin: skin, cornerRadius: skin.cardRadius, isDusty: isDusty)
        }
        .buttonStyle(TactilePressStyle())
    }

    private func capturesInDrawer(_ slug: String) -> [Capture] {
        if slug == "unsorted" {
            return activeCaptures.filter { $0.status == "inbox" && $0.projects.isEmpty }
        }
        if slug == "dusty" {
            return dustyCaptures
        }
        return activeCaptures.filter {
            $0.projects.contains(slug) || ($0.projects.isEmpty && $0.suggestedProject == slug)
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(skin.danger)
            Text(message)
                .font(.caption)
                .foregroundStyle(skin.ink)
                .lineLimit(2)
            Spacer()
            Button {
                errorMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(skin.inkMuted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .crystalSurface(skin: skin, cornerRadius: 14, elevated: true)
    }

    // MARK: - Actions & Networking

    private func showToast(_ text: String) {
        withAnimation(.spring(duration: 0.3, bounce: 0.14)) {
            toastMessage = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.2)) {
                if toastMessage == text { toastMessage = nil }
            }
        }
    }

    private func copyText(_ text: String, toast: String) {
        UIPasteboard.general.string = text
        capturePulse += 1
        showToast(toast)
    }

    private func reloadAll() async {
        errorMessage = nil
        let flushed = await NexusClient.shared.flushOfflineQueue()
        if flushed > 0 {
            showToast("Synced \(flushed) offline \(flushed == 1 ? "capture" : "captures")")
        }
        guard NexusSharedStore.shared.hasCredentials else {
            loading = false
            return
        }
        do {
            async let c = NexusClient.shared.listCaptures(status: "all", limit: 140)
            async let p = NexusClient.shared.listProjects()
            let loadedCaptures = try await c
            captures = loadedCaptures
            projects = try await p
            loading = false

            // Silently finish harvesting any unharvested URL captures (e.g. just shared from X)
            let unharvested = loadedCaptures
                .filter { $0.kind == "url" && $0.meta?.harvestedAt == nil && $0.status != "archived" }
                .prefix(5)
            for item in unharvested {
                Task {
                    if let harvested = try? await NexusClient.shared.harvest(id: item.id) {
                        await MainActor.run {
                            withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                                replaceCapture(harvested)
                            }
                        }
                    }
                }
            }
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }

    private func submitInput() async {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        input = ""
        // Immediate Metal capture wave pulse + tactile haptic
        capturePulse += 1
        liquidPointer = CGPoint(x: 0.5, y: 0.24)

        if NexusDemoFixtures.isEnabled {
            let synthetic = Capture(
                id: UUID().uuidString,
                kind: trimmed.lowercased().hasPrefix("http") ? "url" : "text",
                content: trimmed,
                url: trimmed.lowercased().hasPrefix("http") ? trimmed : nil,
                title: trimmed,
                summary: nil,
                takeaway: nil,
                tags: ["captured"],
                suggestedProject: "nexus",
                suggestedReason: nil,
                projects: [],
                status: "inbox",
                enrichStatus: autoAI ? "done" : "skipped",
                extract: nil,
                source: URL(string: trimmed)?.host?.replacingOccurrences(of: "www.", with: ""),
                author: nil,
                ogImage: nil,
                meta: nil,
                createdAt: Int(Date().timeIntervalSince1970),
                touchedAt: Int(Date().timeIntervalSince1970),
                routedAt: nil,
                deliveredAt: nil
            )
            withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                captures.insert(synthetic, at: 0)
            }
            showToast("Captured to Nexus")
            return
        }

        // Optimistic immediate row insertion (0ms perceived latency)
        let tempId = "optimistic-\(UUID().uuidString)"
        let nowSec = Int(Date().timeIntervalSince1970)
        let isLink = trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://")
        let optimistic = Capture(
            id: tempId,
            kind: isLink ? "url" : "text",
            content: trimmed,
            url: isLink ? trimmed : nil,
            title: nil,
            summary: nil,
            takeaway: nil,
            tags: [],
            suggestedProject: nil,
            suggestedReason: nil,
            projects: [],
            status: "inbox",
            enrichStatus: autoAI ? "pending" : "skipped",
            extract: nil,
            source: isLink ? URL(string: trimmed)?.host?.replacingOccurrences(of: "www.", with: "") : nil,
            author: nil,
            ogImage: nil,
            meta: nil,
            createdAt: nowSec,
            touchedAt: nowSec,
            routedAt: nil,
            deliveredAt: nil
        )
        withAnimation(.spring(duration: 0.32, bounce: 0.14)) {
            captures.insert(optimistic, at: 0)
        }

        do {
            let created = try await NexusClient.shared.createCapture(
                content: trimmed,
                skipEnrich: !autoAI,
                triggerHarvest: false
            )
            withAnimation(.spring(duration: 0.28, bounce: 0.1)) {
                if let idx = captures.firstIndex(where: { $0.id == tempId }) {
                    captures[idx] = created
                } else {
                    captures.insert(created, at: 0)
                }
            }
            showToast(autoAI ? "Captured & enriching…" : "Captured · 0 tokens")

            // Non-blocking background harvest updates title/author/stars cleanly in place
            if created.kind == "url" {
                Task {
                    if let harvested = try? await NexusClient.shared.harvest(id: created.id) {
                        await MainActor.run {
                            withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                                replaceCapture(harvested)
                            }
                        }
                    }
                }
            }
        } catch {
            withAnimation(.spring(duration: 0.25, bounce: 0)) {
                captures.removeAll { $0.id == tempId }
            }
            NexusSharedStore.shared.enqueueOffline(QueuedCapture(content: trimmed, note: nil, projects: []))
            showToast("Queued offline — will sync automatically")
        }
    }

    private func runDigest() async {
        digesting = true
        defer { digesting = false }
        guard !NexusDemoFixtures.isEnabled else {
            capturePulse += 1
            showToast("Tidied demo captures")
            return
        }
        do {
            let report = try await NexusClient.shared.runDigest(limit: 10)
            for c in report.captures { replaceCapture(c) }
            capturePulse += 1
            showToast(report.summary)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func routeCapture(_ item: Capture, to slugs: [String]) async {
        guard !NexusDemoFixtures.isEnabled else {
            showToast("Filed to drawer")
            return
        }
        do {
            let updated = try await NexusClient.shared.route(id: item.id, projects: slugs)
            replaceCapture(updated)
            if selectedCapture?.id == updated.id { selectedCapture = updated }
            capturePulse += 1
            showToast("Filed in drawer")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func enrichCapture(_ item: Capture) async {
        guard !enrichingIds.contains(item.id) else { return }
        enrichingIds.insert(item.id)
        defer { enrichingIds.remove(item.id) }

        showToast("Tidying with DeepSeek V4 Flash…")
        guard !NexusDemoFixtures.isEnabled else {
            try? await Task.sleep(nanoseconds: 700_000_000)
            capturePulse += 1
            showToast("Tidied with DeepSeek V4 Flash")
            return
        }
        do {
            let updated = try await NexusClient.shared.enrich(id: item.id)
            withAnimation(.spring(duration: 0.34, bounce: 0.14)) {
                replaceCapture(updated)
                expandedCaptureId = updated.id
            }
            if selectedCapture?.id == updated.id { selectedCapture = updated }
            capturePulse += 1
            let modelLabel = updated.friendlyModelName ?? "AI"
            showToast("Tidied · \(modelLabel)")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func toggleArchive(_ item: Capture) async {
        let nextArchived = item.status != "archived"
        guard !NexusDemoFixtures.isEnabled else {
            withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                captures.removeAll { $0.id == item.id }
            }
            showToast(nextArchived ? "Archived" : "Restored")
            return
        }
        do {
            let updated = try await NexusClient.shared.setArchived(id: item.id, archived: nextArchived)
            replaceCapture(updated)
            if selectedCapture?.id == updated.id { selectedCapture = updated }
            showToast(nextArchived ? "Archived" : "Restored")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func pushNoosphere(_ item: Capture) async {
        guard !NexusDemoFixtures.isEnabled else {
            copyText(item.formattedForAgent(projectNames: projectMap), toast: "Copied Noosphere dossier")
            return
        }
        do {
            let res = try await NexusClient.shared.sendToNoosphere(id: item.id)
            if res.sent {
                capturePulse += 1
                showToast("Sent to Noosphere")
            } else {
                copyText(res.markdown, toast: "Copied Noosphere dossier")
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func pruneCapture(_ item: Capture) async {
        withAnimation(.spring(duration: 0.32, bounce: 0.1)) {
            captures.removeAll { $0.id == item.id }
            if expandedCaptureId == item.id { expandedCaptureId = nil }
        }
        guard !NexusDemoFixtures.isEnabled else {
            showToast("Pruned")
            return
        }
        try? await NexusClient.shared.deleteCapture(id: item.id)
        showToast("Pruned")
    }

    private func replaceCapture(_ next: Capture) {
        if let idx = captures.firstIndex(where: { $0.id == next.id }) {
            captures[idx] = next
        }
    }

    private func createProjectDrawer() async {
        let cleanName = newDrawerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let slug = cleanName
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        guard !slug.isEmpty, slug != "general", slug != "unsorted", slug != "dusty" else {
            showToast("Choose a unique project name")
            return
        }
        if projects.contains(where: { $0.slug == slug }) {
            addDrawerOpen = false
            showToast("\(cleanName) already exists")
            return
        }

        savingDrawer = true
        defer { savingDrawer = false }

        let nextProject = BrainProject(
            slug: slug,
            name: cleanName,
            path: "~/Projects/\(slug)",
            description: newDrawerDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            syncedAt: Int(Date().timeIntervalSince1970)
        )
        let updated = projects + [nextProject]

        if NexusDemoFixtures.isEnabled {
            withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                projects = updated
            }
            addDrawerOpen = false
            capturePulse += 1
            showToast("Added \(cleanName)")
            return
        }

        do {
            _ = try await NexusClient.shared.syncProjects(updated)
            withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                projects = updated
            }
            addDrawerOpen = false
            capturePulse += 1
            showToast("Added \(cleanName) drawer")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func removeProjectDrawer(slug: String) async {
        let updated = projects.filter { $0.slug != slug }
        if NexusDemoFixtures.isEnabled {
            withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                projects = updated
            }
            showToast("Removed drawer")
            return
        }
        do {
            _ = try await NexusClient.shared.syncProjects(updated)
            withAnimation(.spring(duration: 0.32, bounce: 0.12)) {
                projects = updated
            }
            showToast("Removed drawer")
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Frosted Crystal Capture Inspector Sheet

private struct CaptureDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let capture: Capture
    let projects: [BrainProject]
    let projectMap: [String: String]
    let skin: NexusSkin
    let onRoute: ([String]) -> Void
    let onTidy: () -> Void
    let onArchiveToggle: () -> Void
    let onNoosphere: () -> Void
    let onDelete: () -> Void

    @State private var copiedKind: String?

    var body: some View {
        ZStack {
            LiquidPourBackdrop(skin: skin)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Header
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                SourceGlyphView(capture: capture, size: 13, color: skin.accent)
                                Text(capture.metadataLine)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(skin.inkMuted)
                            }

                            Text(capture.smartHeadline)
                                .font(skin.displayFont(size: 21, weight: .bold))
                                .tracking(-0.4)
                                .foregroundStyle(skin.ink)
                        }

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(skin.inkSecondary)
                                .frame(width: 36, height: 36)
                                .crystalSurface(skin: skin, cornerRadius: 999)
                                .contentShape(Circle())
                        }
                    }

                    if let imgURL = capture.resolvedImageURL {
                        CachedThumbnailView(
                            url: imgURL,
                            skin: skin,
                            height: 184,
                            cornerRadius: 16,
                            isVideo: capture.isVideoThumbnail,
                            sourceBadgeText: capture.url != nil ? capture.openSourceLabel : nil
                        )
                    }

                    if let takeaway = capture.cleanTakeaway {
                        HStack(alignment: .top, spacing: 8) {
                            Text("✦")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(skin.accent)
                            Text(takeaway)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(skin.ink)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .crystalSurface(skin: skin, cornerRadius: 16, elevated: true)
                    }

                    if let summary = capture.cleanSummary, summary != capture.smartHeadline {
                        Text(summary)
                            .font(.system(size: 15))
                            .foregroundStyle(skin.inkSecondary)
                            .lineSpacing(3)
                    } else if capture.kind == "text" {
                        Text(capture.content.decodedHTMLEntities)
                            .font(.system(size: 14.5))
                            .foregroundStyle(skin.inkSecondary)
                            .lineSpacing(3)
                    }

                    if let model = capture.friendlyModelName {
                        HStack(spacing: 6) {
                            Image(systemName: "cpu")
                                .font(.system(size: 11))
                            Text("Enriched by \(model)")
                                .font(.system(size: 11.5, design: .monospaced))
                        }
                        .foregroundStyle(skin.inkMuted)
                    }

                    if !capture.tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                ForEach(capture.tags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(skin.inkSecondary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .crystalSurface(skin: skin, cornerRadius: 999)
                                }
                            }
                        }
                    }

                    // 1-Tap Drawer Routing Chips
                    VStack(alignment: .leading, spacing: 9) {
                        Text("CUPBOARD DRAWER")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundStyle(skin.inkMuted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(projects) { p in
                                    let active = capture.projects.contains(p.slug)
                                    Button(p.name) {
                                        onRoute([p.slug])
                                    }
                                    .font(.system(size: 13, weight: active ? .semibold : .medium))
                                    .foregroundStyle(active ? skin.accentInk : skin.ink)
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 8)
                                    .background(active ? skin.accent : skin.elevated, in: Capsule())
                                    .overlay(Capsule().stroke(active ? Color.clear : skin.lineStrong, lineWidth: 0.9))
                                    .buttonStyle(TactilePressStyle())
                                }

                                let generalActive = capture.projects.contains("general")
                                Button("General") {
                                    onRoute(["general"])
                                }
                                .font(.system(size: 13, weight: generalActive ? .semibold : .medium))
                                .foregroundStyle(generalActive ? skin.accentInk : skin.ink)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(generalActive ? skin.accent : skin.elevated, in: Capsule())
                                .overlay(Capsule().stroke(generalActive ? Color.clear : skin.lineStrong, lineWidth: 0.9))
                                .buttonStyle(TactilePressStyle())
                            }
                        }
                    }

                    // Primary Agent & Samantha Copy Actions
                    VStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = capture.formattedForAgent(projectNames: projectMap)
                            copiedKind = "agent"
                        } label: {
                            Label(
                                copiedKind == "agent" ? "Copied Markdown Dossier" : "Copy for Agent",
                                systemImage: copiedKind == "agent" ? "checkmark" : "doc.on.doc"
                            )
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(skin.accent, in: Capsule())
                            .foregroundStyle(skin.accentInk)
                        }
                        .buttonStyle(TactilePressStyle())

                        HStack(spacing: 9) {
                            Button {
                                UIPasteboard.general.string = capture.formattedForSamantha(projectNames: projectMap)
                                copiedKind = "samantha"
                            } label: {
                                Label(copiedKind == "samantha" ? "Ready" : "Samantha", systemImage: copiedKind == "samantha" ? "checkmark" : "paperplane")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(skin.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .crystalSurface(skin: skin, cornerRadius: 14)
                            }
                            .buttonStyle(TactilePressStyle())

                            Button(action: onNoosphere) {
                                Label("Noosphere", systemImage: "sparkles")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(skin.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .crystalSurface(skin: skin, cornerRadius: 14)
                            }
                            .buttonStyle(TactilePressStyle())
                        }

                        HStack(spacing: 9) {
                            Button(action: onTidy) {
                                Label("Tidy AI", systemImage: "wand.and.stars")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(skin.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .crystalSurface(skin: skin, cornerRadius: 14)
                            }
                            .buttonStyle(TactilePressStyle())

                            if let urlStr = capture.url, let url = URL(string: urlStr) {
                                Link(destination: url) {
                                    Label("Open", systemImage: "arrow.up.right")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(skin.ink)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .crystalSurface(skin: skin, cornerRadius: 14)
                                }
                            }

                            Button(action: onArchiveToggle) {
                                Image(systemName: capture.status == "archived" ? "arrow.uturn.backward" : "archivebox")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(skin.inkSecondary)
                                    .frame(width: 44, height: 40)
                                    .crystalSurface(skin: skin, cornerRadius: 14)
                            }
                            .buttonStyle(TactilePressStyle())

                            Button(role: .destructive, action: onDelete) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(skin.danger)
                                    .frame(width: 44, height: 40)
                                    .background(skin.danger.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(TactilePressStyle())
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(20)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
