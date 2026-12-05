import SwiftUI

struct PlayButtonView: View {
    private let streamingStartedPublisher = NotificationCenter.default.publisher(for: .streamingStarted)
    private let streamingBufferingPublisher = NotificationCenter.default.publisher(for: .streamingBuffering)
    private let streamingStoppedPublisher = NotificationCenter.default.publisher(for: .streamingStopped)

    @State
    private var playButtonIcon = StreamingFetcher.state == .playing
    ? "pause.fill"
    : StreamingFetcher.state == .buffering
    ? "progress.indicator"
    : "play.fill"

    @State
    var forceWhite: Bool = false

    var body: some View {
        Button(action: {
            StreamingFetcher.toggle()
        }) {
            if playButtonIcon == "progress.indicator" {
                if forceWhite {
                    ProgressView()
                        .colorScheme(.dark)
                        .progressViewStyle(.circular)
                } else {
                    ProgressView()
                        .progressViewStyle(.circular)
                }
            } else {
                Image(systemName: playButtonIcon)
                    .padding(4)
            }
        }
        .labelStyle(.iconOnly)
        .accessibilityLabel(StreamingFetcher.state == .playing ? "now.pause" : "now.play")
        .onReceive(streamingStartedPublisher) { _ in
            playButtonIcon = "pause.fill"
        }
        .onReceive(streamingBufferingPublisher) { _ in
            playButtonIcon = "progress.indicator"
        }
        .onReceive(streamingStoppedPublisher) { _ in
            playButtonIcon = "play.fill"
        }
    }
}

#Preview {
    PlayButtonView()
}
