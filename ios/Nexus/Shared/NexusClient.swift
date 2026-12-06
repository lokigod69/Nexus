import Foundation

public enum NexusAPIError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Nexus server URL."
        case .unauthorized: return "Incorrect Nexus password — update it in Settings."
        case .serverError(let code, let msg): return msg.isEmpty ? "Server error (\(code))" : msg
        }
    }
}

/// Lightweight async/await HTTP client shared by the Nexus iOS app & Share Extension.
public final class NexusClient {
    public static let shared = NexusClient()
    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 14
        cfg.timeoutIntervalForResource = 28
        cfg.waitsForConnectivity = false
        self.session = URLSession(configuration: cfg)
    }

    private func makeRequest(
        path: String,
        method: String = "GET",
        body: Data? = nil,
        overrideBaseURL: String? = nil,
        overrideToken: String? = nil
    ) throws -> URLRequest {
        let base = (overrideBaseURL ?? NexusSharedStore.shared.baseURL)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + path) else { throw NexusAPIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let token = (overrideToken ?? NexusSharedStore.shared.token)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !token.isEmpty {
            req.setValue(token, forHTTPHeaderField: "x-nexus-token")
        }
        req.httpBody = body
        return req
    }

    private func send<T: Decodable>(_ req: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw NexusAPIError.serverError(0, "No HTTP response")
        }
        if http.statusCode == 401 { throw NexusAPIError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            let msg = (try? JSONDecoder().decode([String: String].self, from: data))?["error"] ?? ""
            throw NexusAPIError.serverError(http.statusCode, msg)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    public func testConnection(baseURL: String, token: String) async throws -> Int {
        struct Res: Decodable { let projects: [BrainProject] }
        let req = try makeRequest(path: "/api/projects", overrideBaseURL: baseURL, overrideToken: token)
        let res: Res = try await send(req)
        return res.projects.count
    }

    public func listCaptures(status: String = "all", limit: Int = 140) async throws -> [Capture] {
        struct Res: Decodable { let captures: [Capture] }
        let req = try makeRequest(path: "/api/captures?status=\(status)&limit=\(limit)")
        let res: Res = try await send(req)
        NexusSharedStore.shared.cachedCaptures = res.captures
        return res.captures
    }

    public func listProjects() async throws -> [BrainProject] {
        struct Res: Decodable { let projects: [BrainProject] }
        let req = try makeRequest(path: "/api/projects")
        let res: Res = try await send(req)
        NexusSharedStore.shared.cachedProjects = res.projects
        return res.projects
    }

    /// Replace the Cupboard drawer registry on Cloudflare D1 + App Group cache.
    @discardableResult
    public func syncProjects(_ projects: [BrainProject]) async throws -> Int {
        struct Item: Encodable {
            let slug: String
            let name: String
            let path: String
            let description: String
        }
        struct Body: Encodable { let projects: [Item] }
        struct Res: Decodable { let count: Int }

        let body = Body(projects: projects.map {
            Item(slug: $0.slug, name: $0.name, path: $0.path, description: $0.description)
        })
        let req = try makeRequest(
            path: "/api/projects",
            method: "PUT",
            body: try JSONEncoder().encode(body)
        )
        let res: Res = try await send(req)
        NexusSharedStore.shared.cachedProjects = projects
        return res.count
    }

    /// Instant capture (0 LLM tokens by default) + immediate free server harvest.
    @discardableResult
    public func createCapture(
        content: String,
        note: String? = nil,
        projects: [String] = [],
        skipEnrich: Bool = true,
        triggerHarvest: Bool = true
    ) async throws -> Capture {
        struct Body: Encodable {
            let content: String
            let skipEnrich: Bool
            let note: String?
            let projects: [String]?
        }
        struct Res: Decodable { let capture: Capture }

        let payload = Body(
            content: content,
            skipEnrich: skipEnrich,
            note: (note?.isEmpty == false) ? note : nil,
            projects: projects.isEmpty ? nil : projects
        )
        let req = try makeRequest(
            path: "/api/captures",
            method: "POST",
            body: try JSONEncoder().encode(payload)
        )
        let res: Res = try await send(req)
        let created = res.capture

        if triggerHarvest {
            if let harvested = try? await harvest(id: created.id) {
                return harvested
            }
        }
        return created
    }

    public func harvest(id: String) async throws -> Capture {
        struct Res: Decodable { let capture: Capture }
        let req = try makeRequest(path: "/api/captures/\(id)/harvest", method: "POST")
        let res: Res = try await send(req)
        return res.capture
    }

    public func enrich(id: String) async throws -> Capture {
        struct Res: Decodable { let capture: Capture }
        let req = try makeRequest(path: "/api/captures/\(id)/enrich", method: "POST", body: Data("{}".utf8))
        let res: Res = try await send(req)
        return res.capture
    }

    public func runDigest(limit: Int = 10) async throws -> DigestReport {
        struct Body: Encodable { let limit: Int }
        let req = try makeRequest(
            path: "/api/digest",
            method: "POST",
            body: try JSONEncoder().encode(Body(limit: limit))
        )
        return try await send(req)
    }

    public func route(id: String, projects: [String]) async throws -> Capture {
        struct Body: Encodable { let projects: [String] }
        struct Res: Decodable { let capture: Capture }
        let req = try makeRequest(
            path: "/api/captures/\(id)",
            method: "PATCH",
            body: try JSONEncoder().encode(Body(projects: projects))
        )
        let res: Res = try await send(req)
        return res.capture
    }

    public func setArchived(id: String, archived: Bool) async throws -> Capture {
        struct Body: Encodable { let status: String }
        struct Res: Decodable { let capture: Capture }
        let req = try makeRequest(
            path: "/api/captures/\(id)",
            method: "PATCH",
            body: try JSONEncoder().encode(Body(status: archived ? "archived" : "inbox"))
        )
        let res: Res = try await send(req)
        return res.capture
    }

    public func sendToNoosphere(id: String) async throws -> NoosphereResult {
        let req = try makeRequest(path: "/api/captures/\(id)/noosphere", method: "POST", body: Data("{}".utf8))
        return try await send(req)
    }

    public func deleteCapture(id: String) async throws {
        struct Res: Decodable { let ok: Bool }
        let req = try makeRequest(path: "/api/captures/\(id)", method: "DELETE")
        let _: Res = try await send(req)
    }

    /// Flush any captures saved while offline (beach / flight / subway).
    public func flushOfflineQueue() async -> Int {
        let queued = NexusSharedStore.shared.offlineQueue
        guard !queued.isEmpty else { return 0 }
        var flushed = 0
        for item in queued {
            do {
                _ = try await createCapture(
                    content: item.content,
                    note: item.note,
                    projects: item.projects,
                    skipEnrich: true,
                    triggerHarvest: true
                )
                NexusSharedStore.shared.removeOffline(id: item.id)
                flushed += 1
            } catch {
                break // Still offline; retry next foreground
            }
        }
        return flushed
    }
}
