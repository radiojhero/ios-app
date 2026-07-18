import SwiftUI
import System
import WebKit

@MainActor
final class JHNavigationDecider: WebPage.NavigationDeciding {
    private var first = true

    var opener: ((URL?) -> Void)?

    func decidePolicy(
        for action: WebPage.NavigationAction,
        preferences: inout WebPage.NavigationPreferences
    ) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else {
            return .allow
        }

        guard !first else {
            first = false
            return .allow
        }

        switch action.navigationType {
        case .linkActivated:
            if url.host == ConfigFetcher.getConfig("host") as? String {
                if url.absoluteString.contains("#") {
                    return .allow
                }
                opener?(url)
            } else {
                await UIApplication.shared.open(url)
            }
            return .cancel
        default:
            return .allow
        }
    }
}

struct WebPageView: View {
    @State
    private var page: WebPage

    @State
    private var internalLinkURL: URL?

    @Environment(NavigationRouter.self)
    private var router

    private let navigationDecider = JHNavigationDecider()

    let url: URL

    init(url: URL) {
        self.url = url
        var config = WebPage.Configuration()
        config.applicationNameForUserAgent = "Mozilla/5.0 RadioJHero/\(Bundle.main.appVersion) (iOS)"
        _page = State(initialValue: WebPage(configuration: config, navigationDecider: navigationDecider))
        page.load(URLRequest(url: url))
    }

    func configureDecider() {
        navigationDecider.opener = { [self] url in
            router.navigate(to: url!)
        }
    }

    var body: some View {
        ZStack {
            ProgressView()
                .tint(.accentColor)
                .controlSize(.large)

            WebView(page)
                .webViewContentBackground(.hidden)
                .webViewLinkPreviews(.enabled)
                .webViewTextSelection(.enabled)
                .webViewMagnificationGestures(.enabled)
                .webViewElementFullscreenBehavior(.enabled)
                .navigationTitle(page.title)
                .onAppear {
                    configureDecider()
                }
        }
        .handleDeepLinks()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("JHBackgroundColor"))
        .logoNavigationBar()
        .toolbar {
            ShareLink(item: url, subject: Text(page.title))
        }
    }
}

#Preview {
    @Previewable
    @State
    var router = NavigationRouter()

    NavigationStack(path: $router.path) {
        WebPageView(url: URL(string: ConfigFetcher.getConfig("aboutUrl") as! String)!)
    }
    .environment(router)
}
