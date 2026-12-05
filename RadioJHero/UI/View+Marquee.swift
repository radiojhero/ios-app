import Foundation
import SwiftUI

fileprivate struct MarqueeViewModifier: ViewModifier {
    @State
    var size: CGSize = .zero

    @State
    var outerSize: CGSize = .zero

    @State
    var startDate = Date.now

    @State
    var actualSpeed: CGFloat = 0

    let speed: CGFloat
    let spacing: CGFloat
    let edgePadding: CGFloat

    func body(content: Content) -> some View {
        if speed == 0 {
            effect(content: content, time: 0)
        } else if actualSpeed == 0 {
            effect(content: content, time: 0)
                .onAppear {
                    Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { _ in
                        startDate = Date.now
                        actualSpeed = speed
                    }
                }
        } else {
            TimelineView(.animation) { context in
                let time = context.date.timeIntervalSince(startDate) * speed
                effect(content: content, time: time)
            }
        }
    }

    func effect(content: Content, time: CGFloat) -> some View {
        Color.clear
            .overlay {
                HStack(spacing: 0) {
                    GeometryReader { outerGeometry in
                        content
                            .fixedSize()
                            .padding(.horizontal, edgePadding)
                            .background {
                                GeometryReader { geometry in
                                    Color.clear
                                        .anchorPreference(key: BoundsPreferenceKey.self, value: .bounds) {
                                            geometry[$0]
                                        }
                                }
                            }
                            .onPreferenceChange(BoundsPreferenceKey.self) {
                                size = $0.size
                            }

                        Rectangle()
                            .frame(height: 1)
                            .opacity(0.01)
                            .background {
                                Color.clear
                                    .anchorPreference(key: OuterBoundsPreferenceKey.self, value: .bounds) {
                                        outerGeometry[$0]
                                    }
                            }

                        if time * 50 >= size.width + spacing {
                            Rectangle()
                                .frame(width: 1, height: 1)
                                .onAppear {
                                    actualSpeed = 0
                                }
                        }
                    }
                    .onPreferenceChange(OuterBoundsPreferenceKey.self) {
                        outerSize = $0.size
                    }
                }
                .compositingGroup()
                .distortionEffect(
                    ShaderLibrary.marquee(.float(time), .float(size.width + spacing)),
                    maxSampleOffset: .zero,
                    isEnabled: speed > 0 && outerSize.width < size.width && outerSize.width > edgePadding * 2,
                )
            }
            .frame(height: size.height)
    }
}

fileprivate struct BoundsPreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

fileprivate struct OuterBoundsPreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

extension View {
    func marquee(speed: CGFloat = 1, spacing: CGFloat = 24, edgePadding: CGFloat = 10) -> some View {
        modifier(MarqueeViewModifier(speed: speed, spacing: spacing, edgePadding: edgePadding))
            .mask {
                HStack(spacing: 0) {
                    Rectangle().fill(LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)).frame(width: edgePadding)
                    Rectangle().fill(.black).frame(maxWidth: .infinity)
                    Rectangle().fill(LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)).frame(width: edgePadding)
                }
            }
            .padding(.horizontal, -edgePadding)
    }
}
