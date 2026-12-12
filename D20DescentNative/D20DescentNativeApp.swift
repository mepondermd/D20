import SwiftUI

@main
struct D20DescentNativeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                // Prefer a playable minimum size when iPadOS presents a resizable window.
                .frame(minWidth: 320, minHeight: 480)
        }
    }
}
