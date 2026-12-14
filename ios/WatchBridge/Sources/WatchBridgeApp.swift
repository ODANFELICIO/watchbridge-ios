import SwiftUI

@main
struct WatchBridgeApp: App {
    @StateObject private var ble = BLEManager()
    @StateObject private var server = LocalSyncServer()
    @StateObject private var health = HealthBridge()
    @AppStorage("watchModel") private var watchModelRaw = WatchModel.watch4Plus.rawValue
    @AppStorage("onboarded") private var onboarded = false

    var body: some Scene {
        WindowGroup {
            if onboarded {
                ContentView()
                    .environmentObject(ble)
                    .environmentObject(server)
                    .environmentObject(health)
            } else {
                OnboardingView(onboarded: $onboarded, watchModelRaw: $watchModelRaw)
            }
        }
    }
}
