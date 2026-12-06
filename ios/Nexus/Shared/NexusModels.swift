import Foundation

public struct CaptureMeta: Codable, Hashable {
    public var harvestedAt: Int?
    public var sourceType: String?
    public var repoFullName: String?
    public var stars: Int?
    public var language: String?
    public var topics: [String]?
    public var handle: String?
    public var embeddedUrls: [String]?
    public var termCount: Int?
    public var digestedBy: String?
    public var duplicateOf: String?

    public init(
        harvestedAt: Int? = nil,
        sourceType: String? = nil,
        repoFullName: String? = nil,
        stars: Int? = nil,
        language: String? = nil,
        topics: [String]? = nil,
        handle: String? = nil,
        embeddedUrls: [String]? = nil,
        termCount: Int? = nil,
        digestedBy: String? = nil,
        duplicateOf: String? = nil
    ) {
        self.harvestedAt = harvestedAt
        self.sourceType = sourceType
        self.repoFullName = repoFullName
        self.stars = stars
        self.language = language
        self.topics = topics
        self.handle = handle
        self.embeddedUrls = embeddedUrls
        self.termCount = termCount
        self.digestedBy = digestedBy
        self.duplicateOf = duplicateOf
    }
}

public struct Capture: Codable, Identifiable, Hashable {
    public let id: String
    public let kind: String
    public let content: String
    public let url: String?
    public let title: String?
    public let summary: String?
    public let takeaway: String?
    public let tags: [String]
    public let suggestedProject: String?
    public let suggestedReason: String?
    public let projects: [String]
    public let status: String
    public let enrichStatus: String
    public let extract: String?
    public let source: String?
    public let author: String?
    public let ogImage: String?
    public let meta: CaptureMeta?
    public let createdAt: Int
    public let touchedAt: Int?
    public let routedAt: Int?
    public let deliveredAt: Int?

    public var displayTitle: String {
        if let t = title, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return t
        }
        let first = content
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? content
        return String(first.prefix(96))
    }

    public var shortConstellationLabel: String {
        let base = (title?.isEmpty == false ? title! : content)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let separators = CharacterSet(charactersIn: "—–:\n")
        let head = base.components(separatedBy: separators).first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Capture"
        if head.count > 19 {
            return String(head.prefix(17)).trimmingCharacters(in: .whitespaces) + "…"
        }
        return head
    }

    public var primaryDrawerSlug: String? {
        projects.first ?? suggestedProject
    }

    public var isConfirmedDrawer: Bool {
        !projects.isEmpty
    }

    public var isDusty: Bool {
        guard status != "archived" && status != "delivered" else { return false }
        let ref = touchedAt ?? createdAt
        return Int(Date().timeIntervalSince1970) - ref >= 30 * 86400
    }

    public var resolvedSourceType: String {
        if let explicit = meta?.sourceType, !explicit.isEmpty { return explicit }
        let s = (source ?? url ?? "").lowercased()
        if s.contains("x.com") || s.contains("twitter.com") { return "x" }
        if s.contains("github.com") || meta?.repoFullName != nil { return "github" }
        if kind == "url" { return "web" }
        return "note"
    }

    public var isGitHub: Bool {
        resolvedSourceType == "github" || meta?.repoFullName != nil
    }

    public var xDisplayHandle: String {
        if let repo = meta?.repoFullName, !repo.isEmpty { return repo }
        if let handle = meta?.handle, !handle.isEmpty {
            return handle.hasPrefix("@") ? handle : "@\(handle)"
        }
        if let author, !author.isEmpty { return author }
        if resolvedSourceType == "lexicon" { return "Glossary" }
        return source ?? "Note"
    }

    public var relativeTimestamp: String {
        let diff = max(0, Int(Date().timeIntervalSince1970) - createdAt)
        if diff < 60 { return "now" }
        if diff < 3600 { return "\(diff / 60)m" }
        if diff < 86400 { return "\(diff / 3600)h" }
        let days = diff / 86400
        if days < 30 { return "\(days)d" }
        return "\(days / 30)mo"
    }

    public var formattedStars: String? {
        guard let stars = meta?.stars else { return nil }
        if stars >= 10000 { return String(format: "%.0fk", Double(stars) / 1000.0) }
        if stars >= 1000 { return String(format: "%.1fk", Double(stars) / 1000.0) }
        return "\(stars)"
    }

    public var metadataLine: String {
        var parts: [String] = []
        if let source, !source.isEmpty {
            parts.append(source)
        } else if resolvedSourceType == "lexicon" {
            parts.append("note")
            parts.append("lexicon")
        } else {
            parts.append("note")
        }
        if let stars = formattedStars {
            parts.append("★ \(stars)")
        }
        if let lang = meta?.language, !lang.isEmpty {
            parts.append(lang)
        }
        if let handle = meta?.handle, !handle.isEmpty, meta?.stars == nil {
            parts.append(handle.hasPrefix("@") ? handle : "@\(handle)")
        }
        if let terms = meta?.termCount, terms > 0 {
            parts.append("\(terms) terms")
        }
        parts.append(relativeTimestamp)
        return parts.joined(separator: " · ")
    }

    /// Crisp Markdown dossier for 1-tap "Copy for Agent" on iOS.
    public func formattedForAgent(projectNames: [String: String]) -> String {
        let drawers = projects.isEmpty
            ? (suggestedProject ?? "unsorted")
            : projects.map { $0 == "general" ? "General" : (projectNames[$0] ?? $0) }.joined(separator: ", ")

        var lines: [String] = [
            "## \(displayTitle)",
            "_\(source ?? kind) · drawer: \(drawers)_",
        ]
        if let url { lines.append("URL: \(url)") }
        if !tags.isEmpty { lines.append("Tags: \(tags.map { "#\($0)" }.joined(separator: " "))") }
        if let takeaway, !takeaway.isEmpty { lines.append("\n**Takeaway:** \(takeaway)") }
        if let summary, !summary.isEmpty { lines.append("\n\(summary)") }
        if kind == "text" {
            lines.append("\n### Content\n\(content)")
        } else if let extract, !extract.isEmpty {
            lines.append("\n### Extract\n\(String(extract.prefix(3500)))")
        }
        return lines.joined(separator: "\n")
    }

    public func formattedForSamantha(projectNames: [String: String]) -> String {
        "Context Drop from Nexus — discuss or teach what matters from this:\n\n\(formattedForAgent(projectNames: projectNames))"
    }

    public static func formattedDrawerBundle(
        drawerName: String,
        captures: [Capture],
        projectNames: [String: String]
    ) -> String {
        let header = "# Nexus Drawer: \(drawerName)\n_\(captures.count) captures_\n"
        let body = captures.prefix(25).map { $0.formattedForAgent(projectNames: projectNames) }.joined(separator: "\n\n---\n\n")
        return header + "\n" + body
    }
}

public struct BrainProject: Codable, Identifiable, Hashable {
    public var id: String { slug }
    public let slug: String
    public let name: String
    public let path: String
    public let description: String
    public let syncedAt: Int
}

public struct DigestReport: Codable {
    public let processed: Int
    public let succeeded: Int
    public let failed: Int
    public let modelUsed: String?
    public let free: Bool
    public let duplicatesFlagged: Int
    public let summary: String
    public let captures: [Capture]
}

public struct NoosphereResult: Codable {
    public let sent: Bool
    public let markdown: String
}

/// Offline-resilient capture item stored in the App Group if shared while offline.
public struct QueuedCapture: Codable, Identifiable, Hashable {
    public let id: UUID
    public let content: String
    public let note: String?
    public let projects: [String]
    public let createdAt: Date

    public init(content: String, note: String?, projects: [String]) {
        self.id = UUID()
        self.content = content
        self.note = note
        self.projects = projects
        self.createdAt = Date()
    }
}

// MARK: - Rich Demo Dataset (strictly gated behind `--demo` launch arg for Simulator visual QA)

public enum NexusDemoFixtures {
    public static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("--demo")
    }

    public static var initialSkinOverride: NexusSkin? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--skin"), idx + 1 < args.count else { return nil }
        return NexusSkin(rawValue: args[idx + 1])
    }

    public static var initialTabOverride: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--tab"), idx + 1 < args.count else { return nil }
        return args[idx + 1]
    }

    public static var showSharePreview: Bool {
        ProcessInfo.processInfo.arguments.contains("--share-preview")
    }

    public static var projects: [BrainProject] {
        let now = Int(Date().timeIntervalSince1970)
        return [
            BrainProject(slug: "animal-studio", name: "Animal Studio", path: "~/Desktop/AnimalStudio", description: "Metal shaders, PBR lighting & spatial game engine", syncedAt: now),
            BrainProject(slug: "samantha", name: "Samantha", path: "~/Desktop/Samantha", description: "Native iOS voice companion & real-time reasoning", syncedAt: now),
            BrainProject(slug: "nexus", name: "Nexus", path: "~/Desktop/NEXUS", description: "Second-brain capture studio & Share Extension", syncedAt: now),
            BrainProject(slug: "noosphere", name: "Noosphere", path: "~/Desktop/Noosphere", description: "Research graph, local Ollama & autonomous agents", syncedAt: now),
        ]
    }

    public static var captures: [Capture] {
        let now = Int(Date().timeIntervalSince1970)
        return [
            Capture(
                id: "demo-1",
                kind: "url",
                content: "https://x.com/karpathy/status/19001",
                url: "https://x.com/karpathy/status/19001",
                title: "As simple as possible, but not simpler — open-source AI design",
                summary: "Minimalist architecture notes on keeping model tooling transparent, local-first, and inspectable without framework sprawl.",
                takeaway: "Strip away orchestration layers until every prompt, cache key, and latency cost is visible in one file.",
                tags: ["ai-tools", "architecture", "minimalism"],
                suggestedProject: "nexus",
                suggestedReason: "Directly aligns with Nexus zero-LLM instant capture philosophy",
                projects: ["nexus"],
                status: "routed",
                enrichStatus: "done",
                extract: nil,
                source: "x.com",
                author: "@karpathy",
                ogImage: nil,
                meta: CaptureMeta(sourceType: "x", handle: "@karpathy", digestedBy: "ollama"),
                createdAt: now - 720,
                touchedAt: now - 720,
                routedAt: now - 600,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-2",
                kind: "url",
                content: "https://github.com/studio-z/z-stack",
                url: "https://github.com/studio-z/z-stack",
                title: "studio-z/z-stack",
                summary: "Zero-config spatial audio and GPU shader primitives for indie game studios with lock-free real-time mixing.",
                takeaway: "Zero-overhead async state stack and Metal/WGSL shader primitives built for 120Hz local-first tools.",
                tags: ["shaders", "rust", "audio"],
                suggestedProject: "animal-studio",
                suggestedReason: "Matches Animal Studio Metal & audio pipeline",
                projects: ["animal-studio"],
                status: "routed",
                enrichStatus: "done",
                extract: nil,
                source: "github.com",
                author: "studio-z",
                ogImage: nil,
                meta: CaptureMeta(sourceType: "github", repoFullName: "studio-z/z-stack", stars: 4200, language: "Rust", digestedBy: "ollama"),
                createdAt: now - 7200,
                touchedAt: now - 7200,
                routedAt: now - 7000,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-3",
                kind: "text",
                content: "PBR lighting vs rollback netcode — 200-term glossary covering physically based rendering, frame pacing, and deterministic input.",
                url: nil,
                title: "PBR lighting vs rollback netcode (200 terms)",
                summary: "Reference index covering GGX microfacets, frame pacing, deterministic fixed-point physics, and Metal command buffers.",
                takeaway: "Use deterministic fixed-step simulation coupled with interpolated 120Hz render passes.",
                tags: ["shaders", "rendering", "glossary"],
                suggestedProject: "animal-studio",
                suggestedReason: "Core engine reference for Animal Studio",
                projects: ["animal-studio", "samantha"],
                status: "routed",
                enrichStatus: "done",
                extract: nil,
                source: nil,
                author: nil,
                ogImage: nil,
                meta: CaptureMeta(sourceType: "lexicon", termCount: 200),
                createdAt: now - 18000,
                touchedAt: now - 18000,
                routedAt: now - 17000,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-4",
                kind: "url",
                content: "https://developer.apple.com/videos/play/wwdc2018/803/",
                url: "https://developer.apple.com/videos/play/wwdc2018/803/",
                title: "Designing Fluid Interfaces — velocity handoff & springs",
                summary: "Project release momentum using exponential decay before picking snap points; stay 100% interruptible mid-flight.",
                takeaway: "Motion stops feeling like software when it starts from live presentation state and preserves flick velocity.",
                tags: ["spatial-ui", "springs", "ios"],
                suggestedProject: "samantha",
                suggestedReason: "Fluid gesture physics for Samantha iOS voice sheets",
                projects: ["samantha"],
                status: "routed",
                enrichStatus: "done",
                extract: nil,
                source: "developer.apple.com",
                author: "Apple Design",
                ogImage: nil,
                meta: CaptureMeta(sourceType: "web"),
                createdAt: now - 28800,
                touchedAt: now - 28800,
                routedAt: now - 28000,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-5",
                kind: "text",
                content: "Local Ollama 64GB unified memory batch digest runs overnight at $0 with structured JSON output and duplicate detection.",
                url: nil,
                title: "Ollama 64GB zero-cost overnight digest",
                summary: "Batch-classify inbox captures with Qwen/DeepSeek locally on Apple Silicon and write takeaways straight back to D1.",
                takeaway: "Capture synchronously at 0 tokens; let local unified-memory GPUs tidy in batches.",
                tags: ["ai-tools", "ollama", "local-first"],
                suggestedProject: "noosphere",
                suggestedReason: "Fits Noosphere local inference pipeline",
                projects: ["noosphere"],
                status: "inbox",
                enrichStatus: "skipped",
                extract: nil,
                source: nil,
                author: nil,
                ogImage: nil,
                meta: CaptureMeta(sourceType: "note"),
                createdAt: now - 43200,
                touchedAt: now - 43200,
                routedAt: nil,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-6",
                kind: "url",
                content: "https://github.com/gokayfem/glsl-studies",
                url: "https://github.com/gokayfem/glsl-studies",
                title: "gokayfem/glsl-studies — thin-film birefringence optics",
                summary: "Collection of 307 real-time shaders exploring thin-film interference, domain-warped FBM, and refractive caustics.",
                takeaway: "Phase-retarded RGB cosine dispersion vec3(0.88, 1.0, 1.14) yields natural pearl iridescence.",
                tags: ["shaders", "optics", "metal"],
                suggestedProject: "nexus",
                suggestedReason: "Direct shader inspiration for Liquid Prism & Velvet Pour",
                projects: ["nexus", "noosphere"],
                status: "routed",
                enrichStatus: "done",
                extract: nil,
                source: "github.com",
                author: "gokayfem",
                ogImage: nil,
                meta: CaptureMeta(sourceType: "github", repoFullName: "gokayfem/glsl-studies", stars: 1840, language: "GLSL"),
                createdAt: now - 86400,
                touchedAt: now - 86400,
                routedAt: now - 85000,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-7",
                kind: "text",
                content: "Voice notes spatial waveform shader idea: map mic RMS envelope directly to Fresnel rim dispersion.",
                url: nil,
                title: "Voice notes spatial rim dispersion",
                summary: "Reactive acoustic orb modulation for Samantha iOS sessions.",
                takeaway: "Tie voice amplitude smoothly to Fresnel specular intensity instead of jittery bar charts.",
                tags: ["spatial-ui", "audio", "shaders"],
                suggestedProject: "samantha",
                suggestedReason: nil,
                projects: [],
                status: "inbox",
                enrichStatus: "skipped",
                extract: nil,
                source: nil,
                author: nil,
                ogImage: nil,
                meta: CaptureMeta(sourceType: "note"),
                createdAt: now - 35 * 86400,
                touchedAt: now - 35 * 86400,
                routedAt: nil,
                deliveredAt: nil
            ),
        ]
    }
}
