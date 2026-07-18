import SwiftUI

fileprivate struct LogoNavigationBarViewModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 40)
                        .offset(y: -3)
                }
            }
    }
}

extension View {
    func logoNavigationBar() -> some View {
        modifier(LogoNavigationBarViewModifier())
    }
}
