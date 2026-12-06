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
        let first = content.split(separator: "\n").first.map(String.init) ?? content
        return String(first.prefix(92))
    }

    public var primaryDrawerSlug: String? {
        projects.first ?? suggestedProject
    }

    public var isDusty: Bool {
        guard status != "archived" && status != "delivered" else { return false }
        let ref = touchedAt ?? createdAt
        return Int(Date().timeIntervalSince1970) - ref >= 30 * 86400
    }

    /// Crisp Markdown dossier for 1-tap "Copy for Agent / Samantha" on iOS.
    public func formattedForAgent(projectNames: [String: String]) -> String {
        let drawers = projects.isEmpty
            ? (suggestedProject ?? "unsorted")
            : projects.map { projectNames[$0] ?? $0 }.joined(separator: ", ")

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

/// Offline-resilient capture item stored in the App Group if shared while offline.
public struct QueuedCapture: Codable, Identifiable {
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
