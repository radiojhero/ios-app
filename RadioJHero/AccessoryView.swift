import SwiftUI

struct AccessoryView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)
    private let streamingStartedPublisher = NotificationCenter.default.publisher(for: .streamingStarted)
    private let streamingStoppedPublisher = NotificationCenter.default.publisher(for: .streamingStopped)

    @State
    private var songTitle = "Song Title Placeholder"

    @State
    private var songArtist = "Song Artist Placeholder"

    @State
    private var songCover = getImage([])

    @State
    private var playButtonIcon = StreamingFetcher.isRunning ? "pause.fill" : "play.fill"

    @State
    private var isAnimating = false

    private func setMetadata(_ metadata: Metadata?) {
        guard let song = metadata?.song_history.first else {
            return
        }

        songTitle = song.title
        songArtist = song.artist
        songCover = getImage(song.cover)
    }

    var body: some View {
        let noMetadata = MetadataFetcher.currentData == nil

        HStack(spacing: 12) {
            AsyncImage(url: songCover) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    ZStack {
                        Rectangle()
                            .fill(.jhBorder)
                            .aspectRatio(contentMode: .fit)
                        Image(systemName: "music.note")
                            .opacity(0.5)
                    }
                }
            }
            .frame(width: 32, height: 32)
            .clipShape(.rect(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: songTitle)
                    .dynamicTypeSize(.xSmall)
                    .bold()
                    .marquee()

                if !songArtist.isEmpty {
                    Text(verbatim: songArtist)
                        .dynamicTypeSize(.xSmall)
                        .marquee()
                }
            }

            Spacer()

            Button(StreamingFetcher.isRunning ? "now.pause" : "now.play", systemImage: playButtonIcon) {
                StreamingFetcher.toggle()
            }
            .labelStyle(.iconOnly)
            .onReceive(streamingStartedPublisher) { _ in
                playButtonIcon = "pause.fill"
            }
            .onReceive(streamingStoppedPublisher) { _ in
                playButtonIcon = "play.fill"
            }
        }
        .opacity(noMetadata && isAnimating ? 0.5 : 1.0)
        .disabled(noMetadata)
        .redacted(reason: noMetadata ? .placeholder : [])
        .padding(.horizontal, 20)
        .task {
            if noMetadata {
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
                return
            }

            setMetadata(MetadataFetcher.currentData)
        }
        .onReceive(metadataPublisher) { notification in
            setMetadata(notification.userInfo?["metadata"] as? Metadata)
        }
    }
}

#Preview {
    AccessoryView()
}
