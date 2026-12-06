import SwiftUI

@main
struct NexusApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var skin: NexusSkin = NexusSharedStore.shared.skin

    var body: some Scene {
        WindowGroup {
            ContentView(skin: $skin)
                .preferredColorScheme(skin.colorScheme)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task { _ = await NexusClient.shared.flushOfflineQueue() }
                    }
                }
        }
    }
}
