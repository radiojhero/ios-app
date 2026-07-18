import SwiftUI

enum AppTab {
    case now
    case interact
    case posts
    case settings
    case search
}

struct ContentView: View {
    @AppStorage("appearance")
    private var appearance: AppearanceMode = .system

    @State
    private var selectedTab: AppTab = .now

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("now", systemImage: "music.note", value: .now) {
                NowView()
            }
            Tab("interact", systemImage: "bubble.right", value: .interact) {
                InteractView()
            }
            Tab("posts", systemImage: "newspaper", value: .posts) {
                PostsView()
            }
            Tab("settings", systemImage: "gear", value: .settings) {
                SettingsView()
            }
            Tab("search", systemImage: "magnifyingglass", value: .search, role: .search) {
                SearchView()
            }
        }
        .tabViewBottomAccessory(isEnabled: selectedTab != .now) {
            AccessoryView()
        }
        .tabBarMinimizeBehavior(selectedTab == .now ? .automatic : .onScrollDown)
        .foregroundStyle(Color("JHForegroundColor"))
        .preferredColorScheme(appearance.colorScheme)
    }
}

#Preview {
    ContentView()
}
