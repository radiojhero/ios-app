import SwiftUI

fileprivate struct DeepLinksModifier: ViewModifier {
    @Environment(NavigationRouter.self)
    private var router

    func body(content: Content) -> some View {
        content
            .onOpenURL { url in
                router.navigate(to: url)
            }
            .navigationDestination(for: URL.self) { url in
                WebPageView(url: url)
            }
    }
}

extension View {
    func handleDeepLinks() -> some View {
        modifier(DeepLinksModifier())
    }
}
