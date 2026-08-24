import SwiftUI

@main
struct CalculusMadeEasyApp: App {
    @StateObject private var navigation = AppNavigation()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(navigation)
                .environmentObject(PracticeStore.shared)
        }
    }
}
