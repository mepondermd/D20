import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var navigation: AppNavigation

    var body: some View {
        TabView(selection: $navigation.tab) {
            NavigationStack(path: $navigation.contentsPath) {
                TableOfContentsView()
            }
            .tabItem { Label("Contents", systemImage: "list.bullet") }
            .tag(AppTab.contents)

            NavigationStack(path: $navigation.practicePath) {
                PracticeRootView()
            }
            .tabItem { Label("Practice", systemImage: "pencil.and.outline") }
            .tag(AppTab.practice)

            NavigationStack(path: $navigation.indexPath) {
                IndexView()
            }
            .tabItem { Label("Index", systemImage: "textformat") }
            .tag(AppTab.index)
        }
        .tint(Color(red: 0.043, green: 0.431, blue: 0.310))
    }
}

#Preview {
    ContentView()
        .environmentObject(AppNavigation())
        .environmentObject(PracticeStore.shared)
}
