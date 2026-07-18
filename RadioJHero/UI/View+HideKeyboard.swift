import SwiftUI

fileprivate struct HideKeyboardViewModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        // Triggers the iOS system to resign the active keyboard focus
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil,
                            from: nil,
                            for: nil
                        )
                    }
            )
    }
}

extension View {
    func hideKeyboardOnTap() -> some View {
        modifier(HideKeyboardViewModifier())
    }
}
