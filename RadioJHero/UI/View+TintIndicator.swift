import SwiftUI
import SwiftUIIntrospect

fileprivate struct TintIndicatorViewModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .introspect(.scrollView, on: .iOS(.v26, .v27)) { scrollView in
                if let verticalIndicator = scrollView.subviews.last?.subviews.first {
                    verticalIndicator.backgroundColor = UIColor(named: "AccentColor")
                }
            }
    }
}

extension View {
    func tintIndicator() -> some View {
        modifier(TintIndicatorViewModifier())
    }
}
