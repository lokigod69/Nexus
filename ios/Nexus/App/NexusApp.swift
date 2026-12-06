import SwiftUI

@main
struct NexusApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var skin: NexusSkin = NexusDemoFixtures.initialSkinOverride ?? NexusSharedStore.shared.skin

    var body: some Scene {
        WindowGroup {
            ContentView(skin: $skin)
                .preferredColorScheme(skin.colorScheme)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active && !NexusDemoFixtures.isEnabled {
                        Task { _ = await NexusClient.shared.flushOfflineQueue() }
                    }
                }
        }
    }
}
