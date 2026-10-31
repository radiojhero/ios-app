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

    @State
    private var nowRouter = NavigationRouter()
    @State
    private var interactRouter = NavigationRouter()
    @State
    private var postsRouter = NavigationRouter()
    @State
    private var settingsRouter = NavigationRouter()
    @State
    private var searchRouter = NavigationRouter()

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("now", systemImage: "music.note", value: .now) {
                NavigationStack(path: $nowRouter.path) {
                    NowView()
                        .navigationDestination(for: URL.self) { url in
                            WebPageView(url: url)
                        }
                }
                .environment(nowRouter)
            }
            Tab("interact", systemImage: "bubble.right", value: .interact) {
                NavigationStack(path: $interactRouter.path) {
                    InteractView()
                        .navigationDestination(for: URL.self) { url in
                            WebPageView(url: url)
                        }
                }
                .environment(interactRouter)
            }
            Tab("posts", systemImage: "newspaper", value: .posts) {
                NavigationStack(path: $postsRouter.path) {
                    PostsView()
                        .navigationDestination(for: URL.self) { url in
                            WebPageView(url: url)
                        }
                }
                .environment(postsRouter)
            }
            Tab("settings", systemImage: "gear", value: .settings) {
                NavigationStack(path: $settingsRouter.path) {
                    SettingsView()
                        .navigationDestination(for: URL.self) { url in
                            WebPageView(url: url)
                        }
                }
                .environment(settingsRouter)
            }
            Tab("search", systemImage: "magnifyingglass", value: .search, role: .search) {
                NavigationStack(path: $searchRouter.path) {
                    SearchView()
                        .navigationDestination(for: URL.self) { url in
                            WebPageView(url: url)
                        }
                }
                .environment(searchRouter)
            }
        }
        .onOpenURL { url in
            switch selectedTab {
            case .now: nowRouter.navigate(to: url)
            case .interact: interactRouter.navigate(to: url)
            case .posts: postsRouter.navigate(to: url)
            case .settings: settingsRouter.navigate(to: url)
            case .search: searchRouter.navigate(to: url)
            }
        }
        .tabViewBottomAccessory(isEnabled: selectedTab != .now) {
            AccessoryView()
        }
        .tabBarMinimizeBehavior(selectedTab == .now ? .automatic : .onScrollDown)
        .foregroundStyle(Color("JHForegroundColor"))
        .preferredColorScheme(appearance.colorScheme)
        .tabViewSearchActivation(.searchTabSelection)
    }
}

#Preview {
    ContentView()
}
