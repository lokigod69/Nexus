import Foundation

public extension String {
    /// Decodes common HTML entities returned by OpenGraph fallback scrapers (`&amp;`, `&#x27;`, `&quot;`, etc.).
    var decodedHTMLEntities: String {
        guard contains("&") else { return self }
        var out = self
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#x27;", with: "'")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&nbsp;", with: " ")

        // Numeric decimal / hex character references (e.g. &#8217; / &#x2019;)
        if let regex = try? NSRegularExpression(pattern: "&#(?:x([0-9a-fA-F]+)|([0-9]+));") {
            let ns = out as NSString
            let matches = regex.matches(in: out, range: NSRange(location: 0, length: ns.length))
            for match in matches.reversed() {
                var scalarVal: UInt32?
                if match.range(at: 1).location != NSNotFound {
                    scalarVal = UInt32(ns.substring(with: match.range(at: 1)), radix: 16)
                } else if match.range(at: 2).location != NSNotFound {
                    scalarVal = UInt32(ns.substring(with: match.range(at: 2)), radix: 10)
                }
                if let scalarVal, let scalar = UnicodeScalar(scalarVal) {
                    out = (out as NSString).replacingCharacters(in: match.range, with: String(scalar))
                }
            }
        }
        return out
    }
}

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

    public var cleanSummary: String? {
        guard let s = summary?.decodedHTMLEntities.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else {
            return nil
        }
        return s
    }

    public var cleanTakeaway: String? {
        guard let t = takeaway?.decodedHTMLEntities.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else {
            return nil
        }
        return t
    }

    public var displayTitle: String {
        if let t = title?.decodedHTMLEntities.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty {
            return t
        }
        let first = content
            .decodedHTMLEntities
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? content
        return String(first.prefix(96))
    }

    /// True when the raw title is just a generic X/Twitter wrapper like "Florian Baumann (@_florianbaumann) on X".
    public var isGenericXTitle: Bool {
        let t = displayTitle
        return t.hasSuffix(" on X") || t.hasSuffix(" on Twitter") || t.lowercased().hasPrefix("https://x.com/") || t.lowercased().hasPrefix("http://x.com/")
    }

    /// Smart readable headline shown prominently on cards — promotes actual tweet copy when title is just "Name on X".
    public var smartHeadline: String {
        if isGenericXTitle, let tweetCopy = cleanSummary ?? cleanTakeaway {
            let compact = tweetCopy
                .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !compact.isEmpty {
                return compact
            }
        }
        return displayTitle
    }

    /// Secondary preview body shown at rest under `smartHeadline` so you always recognize what the capture is.
    public var smartPreviewCopy: String? {
        if isGenericXTitle {
            // Tweet text was already promoted into `smartHeadline`; only show takeaway if distinct
            return cleanTakeaway
        }
        if let copy = cleanTakeaway ?? cleanSummary {
            let normalizedCopy = copy.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
            if !normalizedCopy.isEmpty && normalizedCopy != smartHeadline {
                return normalizedCopy
            }
        }
        if kind == "text" {
            let clean = content.decodedHTMLEntities.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean != smartHeadline && clean.count > smartHeadline.count {
                return clean
            }
        }
        return nil
    }

    /// Extracts `@handle` cleanly even when `author` and `meta.handle` were omitted by fallback scrapers.
    public var resolvedHandle: String? {
        if let h = meta?.handle, !h.isEmpty {
            return h.hasPrefix("@") ? h : "@\(h)"
        }
        if let a = author, !a.isEmpty {
            return a
        }
        if let urlStr = url ?? (content.hasPrefix("http") ? content : nil),
           let parsed = URL(string: urlStr),
           let host = parsed.host?.lowercased(),
           host.contains("x.com") || host.contains("twitter.com") {
            let comps = parsed.pathComponents.filter { $0 != "/" }
            if let first = comps.first, !first.isEmpty, first != "i", first != "intent" {
                return "@\(first)"
            }
        }
        return nil
    }

    /// Friendly author display extracted from "Florian Baumann (@_florianbaumann) on X" or handle.
    public var resolvedAuthorEyebrow: String? {
        let t = displayTitle
        if t.hasSuffix(" on X") {
            return String(t.dropLast(5)).trimmingCharacters(in: .whitespaces)
        }
        if t.hasSuffix(" on Twitter") {
            return String(t.dropLast(11)).trimmingCharacters(in: .whitespaces)
        }
        if let repo = meta?.repoFullName, !repo.isEmpty { return repo }
        if let handle = resolvedHandle { return handle }
        return source
    }

    /// Decoded, iOS-ready thumbnail URL (`&amp;` fixed, `pbs.twimg.com` `format=webp` upgraded to fast `jpg&name=medium`).
    public var resolvedImageURL: URL? {
        if let raw = ogImage?.decodedHTMLEntities.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
            return Self.normalizedImageURL(from: raw)
        }
        // Fallback: if Jina scraped an X post without `ogImage`, check `extract` for a tweet media URL
        if let extract, let regex = try? NSRegularExpression(
            pattern: "https://pbs\\.twimg\\.com/(?:media|amplify_video_thumb|ext_tw_video_thumb)/[^\\s)\\]\"']+"
        ) {
            let ns = extract as NSString
            if let match = regex.firstMatch(in: extract, range: NSRange(location: 0, length: ns.length)) {
                let found = ns.substring(with: match.range).decodedHTMLEntities
                return Self.normalizedImageURL(from: found)
            }
        }
        return nil
    }

    public var isVideoThumbnail: Bool {
        let raw = (ogImage ?? "").lowercased()
        if raw.contains("video_thumb") || raw.contains("amplify_video") || raw.contains("ytimg.com") {
            return true
        }
        let s = (source ?? url ?? "").lowercased()
        return s.contains("youtube.com") || s.contains("youtu.be")
    }

    private static func normalizedImageURL(from raw: String) -> URL? {
        var cleaned = raw.decodedHTMLEntities
        if cleaned.contains("pbs.twimg.com") {
            cleaned = cleaned
                .replacingOccurrences(of: "format=webp", with: "format=jpg")
                .replacingOccurrences(of: "name=large", with: "name=medium")
        }
        return URL(string: cleaned)
    }

    public var openSourceLabel: String {
        switch resolvedSourceType {
        case "x": return "Open X"
        case "github": return "GitHub"
        default: return "Open"
        }
    }

    public var friendlyModelName: String? {
        guard let raw = meta?.digestedBy, !raw.isEmpty else { return nil }
        switch raw {
        case "deepseek-v4-flash": return "DeepSeek V4 Flash"
        case "deepseek-v4-pro": return "DeepSeek V4 Pro"
        case "gemma-4-26b-free": return "Gemma 4 26B"
        case "ollama-qwen3.5": return "Qwen 3 (Local Ollama)"
        case "gpt-4o-mini": return "GPT-4o Mini"
        default: return raw
        }
    }

    public var shortConstellationLabel: String {
        let base = smartHeadline.trimmingCharacters(in: .whitespacesAndNewlines)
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
        if let handle = resolvedHandle { return handle }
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
        if resolvedSourceType == "x", let eyebrow = resolvedAuthorEyebrow {
            parts.append(eyebrow)
        } else if let source, !source.isEmpty {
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
            "## \(smartHeadline)",
            "_\(source ?? kind) · drawer: \(drawers)_",
        ]
        if let url { lines.append("URL: \(url)") }
        if !tags.isEmpty { lines.append("Tags: \(tags.map { "#\($0)" }.joined(separator: " "))") }
        if let t = cleanTakeaway { lines.append("\n**Takeaway:** \(t)") }
        if let s = cleanSummary { lines.append("\n\(s)") }
        if kind == "text" {
            lines.append("\n### Content\n\(content.decodedHTMLEntities)")
        } else if let extract, !extract.isEmpty {
            lines.append("\n### Extract\n\(String(extract.decodedHTMLEntities.prefix(3500)))")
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

    public static var projects: [BrainProject] {
        let now = Int(Date().timeIntervalSince1970)
        return [
            BrainProject(slug: "animal-studio", name: "Animal Studio", path: "~/Desktop/AnimalStudio", description: "Metal shaders, PBR lighting & spatial game engine", syncedAt: now),
            BrainProject(slug: "samantha", name: "Samantha", path: "~/Desktop/Samantha", description: "Native iOS voice companion & real-time reasoning", syncedAt: now),
            BrainProject(slug: "nexus", name: "Nexus", path: "~/Desktop/NEXUS", description: "Second-brain capture studio & Share Extension", syncedAt: now),
        ]
    }

    public static var captures: [Capture] {
        let now = Int(Date().timeIntervalSince1970)
        return [
            Capture(
                id: "demo-florian",
                kind: "url",
                content: "https://x.com/_florianbaumann/status/2128806626711027799",
                url: "https://x.com/_florianbaumann/status/2128806626711027799",
                title: "Florian Baumann (@_florianbaumann) on X",
                summary: "Hi X - first post. I&#x27;m Florian, 20 years in 3D and VFX.\n\nSince the beginning of this year I&#x27;ve been digging deep into new techniques. For this film I built a creature machine in ComfyUI. My one rule: only my own machines, only open models.",
                takeaway: nil,
                tags: ["x-post", "comfyui", "vfx"],
                suggestedProject: "general",
                suggestedReason: nil,
                projects: [],
                status: "inbox",
                enrichStatus: "skipped",
                extract: nil,
                source: "x.com",
                author: nil,
                ogImage: "https://pbs.twimg.com/amplify_video_thumb/2128806480895778817/img/A0ZA5u5nscH_UAcQ?format=webp&amp;name=large",
                meta: CaptureMeta(sourceType: "x"),
                createdAt: now - 900,
                touchedAt: now - 900,
                routedAt: nil,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-vibemarketer",
                kind: "url",
                content: "https://x.com/vibemarketer_/status/2129580400691601874",
                url: "https://x.com/vibemarketer_/status/2129580400691601874",
                title: "J.B. (@VibeMarketer_) on X",
                summary: "marketing is just game theory\n\nand once you see it, growth feels too easy:",
                takeaway: nil,
                tags: ["x-post"],
                suggestedProject: "general",
                suggestedReason: nil,
                projects: ["nexus"],
                status: "routed",
                enrichStatus: "skipped",
                extract: nil,
                source: "x.com",
                author: nil,
                ogImage: "https://pbs.twimg.com/media/HY3KENRaYAATpHE?format=webp&amp;name=large",
                meta: CaptureMeta(sourceType: "x"),
                createdAt: now - 3600,
                touchedAt: now - 3600,
                routedAt: now - 3000,
                deliveredAt: nil
            ),
            Capture(
                id: "demo-zstack",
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
                meta: CaptureMeta(sourceType: "github", repoFullName: "studio-z/z-stack", stars: 4200, language: "Rust", digestedBy: "deepseek-v4-flash"),
                createdAt: now - 7200,
                touchedAt: now - 7200,
                routedAt: now - 7000,
                deliveredAt: nil
            ),
        ]
    }
}
