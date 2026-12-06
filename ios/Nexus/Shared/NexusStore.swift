import Foundation

/// Shared App Group storage bridging the main Nexus iOS app and the Share Extension.
/// Both targets read the exact same endpoint, password token, visual skin, cached project
/// drawers (for zero-latency Share Sheet chips), and offline capture queue.
public final class NexusSharedStore {
    public static let appGroupID = "group.com.deepbluedodo.nexus"
    public static let defaultBaseURL = "https://nexus.deepbluedodo.com"
    public static let fallbackBaseURL = "https://nexus.laqy69.workers.dev"
    public static let shared = NexusSharedStore()

    private let defaults: UserDefaults

    private enum Key {
        static let baseURL = "nexus.baseURL"
        static let token = "nexus.token"
        static let skin = "nexus.skin"
        static let cachedProjects = "nexus.cachedProjects"
        static let cachedCaptures = "nexus.cachedCaptures"
        static let offlineQueue = "nexus.offlineQueue"
    }

    private init() {
        self.defaults = UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    public var baseURL: String {
        get {
            let stored = defaults.string(forKey: Key.baseURL)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (stored?.isEmpty == false ? stored! : Self.defaultBaseURL)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }
        set {
            let clean = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(clean.isEmpty ? Self.defaultBaseURL : clean, forKey: Key.baseURL)
        }
    }

    public var token: String {
        get { defaults.string(forKey: Key.token) ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Key.token) }
    }

    public var hasCredentials: Bool {
        !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var skin: NexusSkin {
        get {
            guard let raw = defaults.string(forKey: Key.skin), let parsed = NexusSkin(rawValue: raw) else {
                return .prism
            }
            return parsed
        }
        set { defaults.set(newValue.rawValue, forKey: Key.skin) }
    }

    public var cachedProjects: [BrainProject] {
        get {
            guard let data = defaults.data(forKey: Key.cachedProjects) else { return [] }
            return (try? JSONDecoder().decode([BrainProject].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Key.cachedProjects)
            }
        }
    }

    public var cachedCaptures: [Capture] {
        get {
            guard let data = defaults.data(forKey: Key.cachedCaptures) else { return [] }
            return (try? JSONDecoder().decode([Capture].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(Array(newValue.prefix(80))) {
                defaults.set(data, forKey: Key.cachedCaptures)
            }
        }
    }

    public var offlineQueue: [QueuedCapture] {
        get {
            guard let data = defaults.data(forKey: Key.offlineQueue) else { return [] }
            return (try? JSONDecoder().decode([QueuedCapture].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Key.offlineQueue)
            }
        }
    }

    public func enqueueOffline(_ item: QueuedCapture) {
        var list = offlineQueue
        list.append(item)
        offlineQueue = list
    }

    public func removeOffline(id: UUID) {
        offlineQueue = offlineQueue.filter { $0.id != id }
    }
}
