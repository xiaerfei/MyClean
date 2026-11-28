import SwiftUI

@main
struct MyCleanApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(appState)
                .frame(minWidth: 960, minHeight: 660)
        }
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}
