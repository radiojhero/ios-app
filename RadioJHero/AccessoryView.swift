import SwiftUI

struct AccessoryView: View {
    private let streamingStartedPublisher = NotificationCenter.default.publisher(for: .streamingStarted)
    private let streamingStoppedPublisher = NotificationCenter.default.publisher(for: .streamingStopped)

    @EnvironmentObject
    private var metadataObject: MetadataObject

    @Environment(\.tabViewBottomAccessoryPlacement)
    private var placement

    private var hasMetadata: Bool { metadataObject.data != nil }

    private var song: Metadata.SongEntry? { metadataObject.data?.song_history.first }

    @State
    private var playButtonIcon = StreamingFetcher.isRunning ? "pause.fill" : "play.fill"

    @State
    private var isDisplayingInteract = false

    @State
    private var isAnimating = false

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: getImage(song?.cover)) { phase in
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
                        if hasMetadata {
                            Image(systemName: "music.note")
                                .opacity(0.5)
                        }
                    }
                }
            }
            .frame(width: 32, height: 32)
            .clipShape(.rect(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: song?.title ?? "Song Title Placeholder")
                    .dynamicTypeSize(.xSmall)
                    .bold()
                    .marquee()

                if !hasMetadata || !(song?.artist ?? "").isEmpty {
                    Text(verbatim: song?.artist ?? "Song Artist Placeholder")
                        .dynamicTypeSize(.xSmall)
                        .marquee()
                }
            }

            Spacer()

            HStack(spacing: 20) {
                if placement == .expanded {
                    Button("interact", systemImage: "bubble.right.fill") {
                        isDisplayingInteract.toggle()
                    }
                    .labelStyle(.iconOnly)
                    .sheet(isPresented: $isDisplayingInteract) {
                        InteractView()
                            .presentationDetents([.large])
                    }
                }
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
        }
        .opacity(!hasMetadata && isAnimating ? 0.5 : 1.0)
        .disabled(!hasMetadata)
        .redacted(reason: hasMetadata ? [] : .placeholder)
        .padding(.horizontal, 20)
        .task {
            if !hasMetadata {
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
        }
    }
}

#Preview {
    let metadataObject = MetadataObject()

    let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    AccessoryView()
        .onReceive(metadataPublisher) { notification in
            metadataObject.data = notification.userInfo?["metadata"] as? Metadata
        }
        .environmentObject(metadataObject)
}
