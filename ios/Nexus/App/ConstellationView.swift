import SwiftUI
import UIKit

enum ConstellationFilter: String, CaseIterable {
    case all = "All"
    case drawers = "Drawers"
    case tags = "Tags"
}

private struct DrawerAnchorNode: Identifiable {
    let id: String
    let slug: String
    let name: String
    let point: CGPoint
    let count: Int
}

private struct CaptureStarNode: Identifiable {
    var id: String { capture.id }
    let capture: Capture
    let label: String
    let point: CGPoint
    let drawerSlug: String
    let labelBelow: Bool
}

private struct ConstellationEdge: Identifiable {
    enum Kind {
        case primary
        case secondary
        case tag
    }
    let id: String
    let start: CGPoint
    let end: CGPoint
    let control1: CGPoint
    let control2: CGPoint
    let captureId: String?
    let kind: Kind
}

private struct ConstellationGraph {
    let canvasSize: CGSize
    let drawers: [DrawerAnchorNode]
    let nodes: [CaptureStarNode]
    let edges: [ConstellationEdge]
}

/// Native 2D interactive SwiftUI `Canvas` star map mirroring `src/components/studio/ConstellationView.tsx`
/// and `design/rounds/round-01/03-porcelain-glass-constellation.jpg`:
///  - Concentric ringed Drawer anchor nodes
///  - 4-point star Capture nodes with optical accent selection halos
///  - Smooth cubic-Bezier drawer filaments + dashed shared-tag whisper bridges
///  - Pan + pinch-zoom + tap-to-inspect frosted bottom card
struct ConstellationView: View {
    let captures: [Capture]
    let projects: [BrainProject]
    let projectMap: [String: String]
    let skin: NexusSkin
    let onInspectFull: (Capture) -> Void
    let onCopyAgent: (Capture) -> Void
    let onCopySamantha: (Capture) -> Void
    let onTidy: (Capture) -> Void
    let onPrune: (Capture) -> Void

    @State private var filter: ConstellationFilter = .all
    @State private var selectedId: String?
    @State private var zoom: CGFloat = 1.0
    @State private var liveMagnification: CGFloat = 1.0
    @State private var pan: CGSize = .zero
    @State private var liveDrag: CGSize = .zero
    @State private var selectionPulse = 0
    @State private var copiedKind: String?
    @State private var confirmPrune = false

    private var activeCaptures: [Capture] {
        Array(captures.filter { $0.status != "archived" }.prefix(48))
    }

    private var selectedCapture: Capture? {
        if let selectedId, let hit = activeCaptures.first(where: { $0.id == selectedId }) {
            return hit
        }
        return activeCaptures.first
    }

    private var effectiveZoom: CGFloat {
        min(2.2, max(0.65, zoom * liveMagnification))
    }

    private var effectivePan: CGSize {
        CGSize(width: pan.width + liveDrag.width, height: pan.height + liveDrag.height)
    }

    private var graph: ConstellationGraph {
        buildGraph(captures: activeCaptures, projects: projects, projectMap: projectMap, filter: filter)
    }

    var body: some View {
        GeometryReader { outer in
            ZStack {
                if activeCaptures.isEmpty {
                    emptyState
                } else {
                    interactiveCanvas(in: outer.size)
                }

                // Floating top controls (Filter pills + Zoom instrument)
                VStack {
                    HStack(spacing: 8) {
                        filterPillBar
                        Spacer()
                        zoomPillBar
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 10)

                    Spacer()

                    if let capture = selectedCapture {
                        inspectorCard(capture)
                            .padding(.horizontal, 14)
                            .padding(.bottom, 14)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selectionPulse)
        .onAppear {
            if selectedId == nil {
                selectedId = activeCaptures.first?.id
            }
        }
    }

    // MARK: - Interactive 2D Bezier Star Canvas

    private func interactiveCanvas(in viewSize: CGSize) -> some View {
        let g = graph
        let currentSelectedId = selectedCapture?.id

        return Canvas { context, size in
            let transform = canvasTransform(graphSize: g.canvasSize, viewSize: size)

            func map(_ p: CGPoint) -> CGPoint {
                CGPoint(
                    x: p.x * transform.scale + transform.offsetX,
                    y: p.y * transform.scale + transform.offsetY
                )
            }

            // 1. Curved cubic-Bezier filaments
            for edge in g.edges {
                let isActive = currentSelectedId != nil && edge.captureId == currentSelectedId
                var path = Path()
                path.move(to: map(edge.start))
                path.addCurve(
                    to: map(edge.end),
                    control1: map(edge.control1),
                    control2: map(edge.control2)
                )

                let baseStroke: Color = isActive
                    ? skin.accent
                    : (skin.isDark ? skin.lineStrong : Color(hex: 0x99A6BE))

                let opacity: Double = isActive
                    ? 0.86
                    : (edge.kind == .tag ? 0.36 : 0.56)

                let width: CGFloat = isActive ? 1.7 : (edge.kind == .tag ? 0.95 : 1.15)
                let style = edge.kind == .tag
                    ? StrokeStyle(lineWidth: width, lineCap: .round, dash: [3.5, 4.5])
                    : StrokeStyle(lineWidth: width, lineCap: .round)

                context.stroke(path, with: .color(baseStroke.opacity(opacity)), style: style)
            }

            // 2. Concentric ringed Drawer Anchor Nodes
            for drawer in g.drawers {
                let pt = map(drawer.point)
                let outerR: CGFloat = 17.5 * min(1.18, max(0.85, transform.scale))
                let innerR: CGFloat = outerR * 0.58

                let outerRect = CGRect(x: pt.x - outerR, y: pt.y - outerR, width: outerR * 2, height: outerR * 2)
                let innerRect = CGRect(x: pt.x - innerR, y: pt.y - innerR, width: innerR * 2, height: innerR * 2)

                let outerFill = skin == .x ? Color(hex: 0x16181C) : skin.elevated.opacity(0.94)
                let ringStroke = skin.isDark ? skin.lineStrong : Color(hex: 0xB4C0D6)

                context.fill(Path(ellipseIn: outerRect), with: .color(outerFill))
                context.stroke(Path(ellipseIn: outerRect), with: .color(ringStroke), lineWidth: 1.4)

                context.fill(Path(ellipseIn: innerRect), with: .color(skin.void.opacity(0.92)))
                context.stroke(Path(ellipseIn: innerRect), with: .color(ringStroke.opacity(0.85)), lineWidth: 1.1)

                let label = Text(drawer.name)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(skin.ink)
                context.draw(label, at: CGPoint(x: pt.x, y: pt.y + outerR + 14), anchor: .center)
            }

            // 3. Four-point Star Capture Nodes
            for node in g.nodes {
                let pt = map(node.point)
                let isSelected = currentSelectedId == node.capture.id

                if isSelected {
                    let haloR: CGFloat = 20
                    let innerHaloR: CGFloat = 13
                    let haloRect = CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)
                    let innerHaloRect = CGRect(x: pt.x - innerHaloR, y: pt.y - innerHaloR, width: innerHaloR * 2, height: innerHaloR * 2)

                    context.fill(Path(ellipseIn: haloRect), with: .color(skin.accentGlow))
                    context.stroke(Path(ellipseIn: haloRect), with: .color(skin.accent), lineWidth: 1.6)
                    context.fill(Path(ellipseIn: innerHaloRect), with: .color(skin.elevated.opacity(0.94)))
                    context.stroke(Path(ellipseIn: innerHaloRect), with: .color(skin.accent.opacity(0.65)), lineWidth: 1.0)
                }

                let starRadius: CGFloat = isSelected ? 6.2 : 5.2
                let starPath = fourPointStarPath(center: pt, outer: starRadius, inner: starRadius * 0.27)
                context.fill(starPath, with: .color(isSelected ? skin.accent : skin.inkMuted))

                let labelY: CGFloat = {
                    if node.labelBelow {
                        return pt.y + (isSelected ? 29 : 15)
                    }
                    return pt.y - (isSelected ? 29 : 14)
                }()
                let clampedX = min(size.width - 72, max(72, pt.x))
                let text = Text(node.label)
                    .font(.system(size: isSelected ? 12 : 10.5, weight: isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(isSelected ? skin.ink : skin.inkSecondary)
                context.draw(text, at: CGPoint(x: clampedX, y: labelY), anchor: .center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            SpatialTapGesture()
                .onEnded { value in
                    handleTap(at: value.location, viewSize: viewSize, graph: g)
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 6)
                .onChanged { value in
                    liveDrag = value.translation
                }
                .onEnded { value in
                    pan = CGSize(width: pan.width + value.translation.width, height: pan.height + value.translation.height)
                    liveDrag = .zero
                }
        )
        .simultaneousGesture(
            MagnificationGesture()
                .onChanged { scale in
                    liveMagnification = scale
                }
                .onEnded { scale in
                    zoom = min(2.2, max(0.65, zoom * scale))
                    liveMagnification = 1.0
                }
        )
    }

    private func canvasTransform(graphSize: CGSize, viewSize: CGSize) -> (scale: CGFloat, offsetX: CGFloat, offsetY: CGFloat) {
        // Reserve room for floating top controls & bottom frosted inspector card
        let usableHeight = max(240, viewSize.height - 238)
        let usableWidth = max(240, viewSize.width - 16)
        let baseScale = min(usableWidth / graphSize.width, usableHeight / graphSize.height)
        let scale = baseScale * effectiveZoom
        let centerX = viewSize.width * 0.5
        let centerY = 56 + usableHeight * 0.48
        let offsetX = centerX - (graphSize.width * 0.5) * scale + effectivePan.width
        let offsetY = centerY - (graphSize.height * 0.5) * scale + effectivePan.height
        return (scale, offsetX, offsetY)
    }

    private func handleTap(at location: CGPoint, viewSize: CGSize, graph: ConstellationGraph) {
        let t = canvasTransform(graphSize: graph.canvasSize, viewSize: viewSize)
        var bestNode: CaptureStarNode?
        var bestDist: CGFloat = 34.0 // generous touch hit target

        for node in graph.nodes {
            let screenPt = CGPoint(
                x: node.point.x * t.scale + t.offsetX,
                y: node.point.y * t.scale + t.offsetY
            )
            let d = hypot(location.x - screenPt.x, location.y - screenPt.y)
            if d < bestDist {
                bestDist = d
                bestNode = node
            }
        }

        if let hit = bestNode {
            withAnimation(.spring(duration: 0.32, bounce: 0.14)) {
                selectedId = hit.capture.id
                confirmPrune = false
            }
            selectionPulse += 1
        }
    }

    // MARK: - Floating Controls

    private var filterPillBar: some View {
        HStack(spacing: 2) {
            ForEach(ConstellationFilter.allCases, id: \.self) { option in
                let active = filter == option
                Button {
                    withAnimation(.spring(duration: 0.28, bounce: 0.1)) {
                        filter = option
                    }
                    selectionPulse += 1
                } label: {
                    Text(option.rawValue)
                        .font(.system(size: 12, weight: active ? .semibold : .medium))
                        .foregroundStyle(active ? skin.ink : skin.inkMuted)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background {
                            if active {
                                Capsule().fill(skin.elevated)
                            }
                        }
                }
                .buttonStyle(TactilePressStyle())
            }
        }
        .padding(3)
        .crystalSurface(skin: skin, cornerRadius: 999)
    }

    private var zoomPillBar: some View {
        HStack(spacing: 2) {
            Button {
                withAnimation(.spring(duration: 0.28, bounce: 0)) {
                    zoom = max(0.65, zoom - 0.2)
                }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(skin.inkSecondary)
                    .frame(width: 28, height: 28)
            }

            Button {
                withAnimation(.spring(duration: 0.34, bounce: 0.12)) {
                    zoom = 1.0
                    pan = .zero
                }
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(skin.inkSecondary)
                    .frame(width: 28, height: 28)
            }

            Button {
                withAnimation(.spring(duration: 0.28, bounce: 0)) {
                    zoom = min(2.2, zoom + 0.2)
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(skin.inkSecondary)
                    .frame(width: 28, height: 28)
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .crystalSurface(skin: skin, cornerRadius: 999)
    }

    // MARK: - Frosted Floating Inspector Sheet Card

    private func inspectorCard(_ capture: Capture) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(capture.smartHeadline)
                        .font(skin.displayFont(size: 17.5, weight: .bold))
                        .foregroundStyle(skin.ink)
                        .lineLimit(2)

                    Text(capture.metadataLine)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(skin.inkMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    onInspectFull(capture)
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(skin.inkSecondary)
                        .frame(width: 30, height: 30)
                        .background(skin.elevated.opacity(0.9), in: Circle())
                        .overlay(Circle().stroke(skin.line, lineWidth: 0.8))
                }
                .buttonStyle(TactilePressStyle())
            }

            if let bodyCopy = capture.cleanTakeaway ?? capture.cleanSummary, bodyCopy != capture.smartHeadline {
                Text(bodyCopy)
                    .font(.system(size: 13.5))
                    .foregroundStyle(skin.inkSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Tags + Drawer pill row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if let slug = capture.primaryDrawerSlug {
                        HStack(spacing: 4) {
                            Image(systemName: "tray.full")
                                .font(.system(size: 10))
                            Text(slug == "general" ? "General" : (projectMap[slug] ?? slug))
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(skin.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(skin.accentSoft, in: Capsule())
                    }

                    ForEach(capture.tags.prefix(4), id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(skin.inkSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(skin.elevated.opacity(0.85), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(skin.line, lineWidth: 0.7))
                    }
                }
            }

            // 4-Column Icon Action Rail (exact Porcelain render composition)
            Rectangle()
                .fill(skin.line.opacity(0.75))
                .frame(height: 0.7)

            HStack(spacing: 6) {
                inspectorActionButton(
                    icon: copiedKind == "agent" ? "checkmark" : "doc.on.doc",
                    label: copiedKind == "agent" ? "Copied" : "Copy Agent",
                    tint: copiedKind == "agent" ? skin.accent : skin.inkSecondary
                ) {
                    onCopyAgent(capture)
                    copiedKind = "agent"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        if copiedKind == "agent" { copiedKind = nil }
                    }
                }

                inspectorActionButton(
                    icon: copiedKind == "samantha" ? "checkmark" : "paperplane",
                    label: copiedKind == "samantha" ? "Ready" : "Samantha",
                    tint: copiedKind == "samantha" ? skin.accent : skin.inkSecondary
                ) {
                    onCopySamantha(capture)
                    copiedKind = "samantha"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        if copiedKind == "samantha" { copiedKind = nil }
                    }
                }

                if let urlStr = capture.url, let url = URL(string: urlStr) {
                    Link(destination: url) {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 14.5, weight: .medium))
                            Text("Open")
                                .font(.system(size: 10.5, weight: .medium))
                        }
                        .foregroundStyle(skin.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                } else {
                    inspectorActionButton(
                        icon: "wand.and.stars",
                        label: "Tidy",
                        tint: skin.inkSecondary
                    ) {
                        onTidy(capture)
                    }
                }

                inspectorActionButton(
                    icon: "trash",
                    label: confirmPrune ? "Confirm" : "Prune",
                    tint: confirmPrune ? skin.danger : skin.inkSecondary
                ) {
                    if !confirmPrune {
                        confirmPrune = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            confirmPrune = false
                        }
                    } else {
                        confirmPrune = false
                        onPrune(capture)
                    }
                }
            }
        }
        .padding(16)
        .crystalSurface(skin: skin, cornerRadius: 22, elevated: true, liveBlur: true)
    }

    private func inspectorActionButton(
        icon: String,
        label: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .medium))
                Text(label)
                    .font(.system(size: 10.5, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(TactilePressStyle())
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Circle().fill(skin.accent).frame(width: 9, height: 9)
            Text("Your constellation lights up as soon as you capture your first link or thought.")
                .font(.subheadline)
                .foregroundStyle(skin.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    // MARK: - Deterministic Harmonic Layout (1:1 with ConstellationView.tsx)

    private func buildGraph(
        captures: [Capture],
        projects: [BrainProject],
        projectMap: [String: String],
        filter: ConstellationFilter
    ) -> ConstellationGraph {
        let W: CGFloat = 520
        let H: CGFloat = 520
        let cx = W * 0.5
        let cy = H * 0.5

        var countBySlug: [String: Int] = [:]
        for c in captures {
            let primary = c.projects.first ?? c.suggestedProject ?? "general"
            countBySlug[primary, default: 0] += 1
        }

        var drawerSlugs = Array(countBySlug.keys)
        if drawerSlugs.isEmpty {
            drawerSlugs = projects.prefix(4).map(\.slug)
            if drawerSlugs.isEmpty { drawerSlugs = ["general"] }
        }
        drawerSlugs.sort {
            let c0 = countBySlug[$0, default: 0]
            let c1 = countBySlug[$1, default: 0]
            return c0 != c1 ? c0 > c1 : $0 < $1
        }

        let drawers: [DrawerAnchorNode] = drawerSlugs.enumerated().map { idx, slug in
            let name = slug == "general" ? "General" : (projectMap[slug] ?? slug.capitalized)
            let count = countBySlug[slug, default: 0]
            if drawerSlugs.count == 1 {
                return DrawerAnchorNode(id: "d-\(slug)", slug: slug, name: name, point: CGPoint(x: cx, y: cy), count: count)
            }
            let angle = (CGFloat(idx) / CGFloat(drawerSlugs.count)) * (.pi * 2) - (.pi * 0.72)
            let rx: CGFloat = drawerSlugs.count <= 3 ? 128 : 148
            let ry: CGFloat = drawerSlugs.count <= 3 ? 116 : 138
            return DrawerAnchorNode(
                id: "d-\(slug)",
                slug: slug,
                name: name,
                point: CGPoint(x: cx + cos(angle) * rx, y: cy + sin(angle) * ry),
                count: count
            )
        }

        let drawerBySlug = Dictionary(uniqueKeysWithValues: drawers.map { ($0.slug, $0) })
        var indexWithinDrawer: [String: Int] = [:]

        let nodes: [CaptureStarNode] = captures.map { c in
            let primary = c.projects.first ?? c.suggestedProject ?? "general"
            let anchor = drawerBySlug[primary] ?? drawers[0]
            let idx = indexWithinDrawer[primary, default: 0]
            indexWithinDrawer[primary] = idx + 1

            let groupCount = max(1, countBySlug[primary, default: 1])
            let baseAngle = atan2(anchor.point.y - cy, anchor.point.x - cx)
            let spread = min(CGFloat.pi * 1.35, max(CGFloat.pi * 0.65, CGFloat(groupCount) * 0.55))
            let slot: CGFloat = groupCount == 1
                ? baseAngle - 0.35
                : baseAngle - spread / 2 + (CGFloat(idx) / CGFloat(max(1, groupCount - 1))) * spread

            let jitter = (hashAngle(c.id).truncatingRemainder(dividingBy: 0.24)) - 0.12
            let ringRadius: CGFloat = 78 + CGFloat(idx % 3) * 24
            let rawX = anchor.point.x + cos(slot + jitter) * ringRadius
            let rawY = anchor.point.y + sin(slot + jitter) * ringRadius
            let clampedPt = CGPoint(
                x: min(W - 86, max(86, rawX)),
                y: min(H - 58, max(54, rawY))
            )
            return CaptureStarNode(
                capture: c,
                label: c.shortConstellationLabel,
                point: clampedPt,
                drawerSlug: anchor.slug,
                labelBelow: clampedPt.y > anchor.point.y + 42
            )
        }

        var edges: [ConstellationEdge] = []

        if filter == .all || filter == .drawers {
            for n in nodes {
                if let d = drawerBySlug[n.drawerSlug] {
                    edges.append(cubicEdge(id: "p-\(d.slug)-\(n.id)", from: d.point, to: n.point, bend: 0.17, kind: .primary, captureId: n.id))
                }
                for extraSlug in n.capture.projects.dropFirst() {
                    if let extraD = drawerBySlug[extraSlug] {
                        edges.append(cubicEdge(id: "s-\(extraSlug)-\(n.id)", from: extraD.point, to: n.point, bend: -0.18, kind: .secondary, captureId: n.id))
                    }
                }
            }
            if drawers.count > 1 {
                for i in 0..<(drawers.count - 1) {
                    let a = drawers[i]
                    let b = drawers[i + 1]
                    edges.append(cubicEdge(id: "d-\(a.slug)-\(b.slug)", from: a.point, to: b.point, bend: 0.14, kind: .secondary, captureId: nil))
                }
            }
        }

        if filter == .all || filter == .tags {
            var byTag: [String: [CaptureStarNode]] = [:]
            for n in nodes {
                for tag in n.capture.tags.prefix(3) {
                    byTag[tag, default: []].append(n)
                }
            }
            for (tag, group) in byTag where group.count >= 2 && group.count <= 8 {
                for i in 0..<(group.count - 1) {
                    let a = group[i]
                    let b = group[i + 1]
                    edges.append(cubicEdge(id: "t-\(tag)-\(a.id)-\(b.id)", from: a.point, to: b.point, bend: 0.12, kind: .tag, captureId: a.id))
                }
            }
        }

        return ConstellationGraph(canvasSize: CGSize(width: W, height: H), drawers: drawers, nodes: nodes, edges: edges)
    }

    private func cubicEdge(
        id: String,
        from p1: CGPoint,
        to p2: CGPoint,
        bend: CGFloat,
        kind: ConstellationEdge.Kind,
        captureId: String?
    ) -> ConstellationEdge {
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let mx = (p1.x + p2.x) * 0.5
        let my = (p1.y + p2.y) * 0.5
        let nx = -dy * bend
        let ny = dx * bend
        return ConstellationEdge(
            id: id,
            start: p1,
            end: p2,
            control1: CGPoint(x: mx + nx * 0.65, y: my + ny * 0.65),
            control2: CGPoint(x: mx + nx * 0.35, y: my + ny * 0.35),
            captureId: captureId,
            kind: kind
        )
    }

    private func hashAngle(_ str: String) -> CGFloat {
        var h: UInt32 = 2166136261
        for byte in str.utf8 {
            h ^= UInt32(byte)
            h = h &* 16777619
        }
        return CGFloat(h % 360) * (.pi / 180.0)
    }

    private func fourPointStarPath(center: CGPoint, outer: CGFloat, inner: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - outer))
        path.addLine(to: CGPoint(x: center.x + inner, y: center.y - inner))
        path.addLine(to: CGPoint(x: center.x + outer, y: center.y))
        path.addLine(to: CGPoint(x: center.x + inner, y: center.y + inner))
        path.addLine(to: CGPoint(x: center.x, y: center.y + outer))
        path.addLine(to: CGPoint(x: center.x - inner, y: center.y + inner))
        path.addLine(to: CGPoint(x: center.x - outer, y: center.y))
        path.addLine(to: CGPoint(x: center.x - inner, y: center.y - inner))
        path.closeSubpath()
        return path
    }
}
