import SwiftUI

struct LyricsView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    @State
    private var metadata: Metadata? = nil

    private var lyrics: String {
        guard let item = metadata?.current_song_lyrics?.first(where: { item in item.id == "raw" }) else {
            return ""
        }

        return item.text
    }

    var body: some View {
        NavigationStack {
            Group {
                if lyrics.isEmpty {
                    VStack {
                        CurrentSongView()
                        Spacer()
                        Text("now.lyrics.none")
                        Spacer()
                    }
                    .padding(20)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            CurrentSongView()
                            Text(verbatim: lyrics)
                            Rectangle().frame(height: 0)
                        }
                        .padding(20)
                    }
                    .tintIndicator()
                }
            }
            .navigationTitle("now.lyrics")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                metadata = MetadataFetcher.currentData
            }
            .onReceive(metadataPublisher) { notification in
                metadata = notification.userInfo?["metadata"] as? Metadata
            }
        }
    }
}

#Preview {
    LyricsView()
}
