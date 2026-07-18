import SwiftUI

struct CurrentSongView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    @State
    private var noMetadata = true

    @State
    private var songTitle = "Song Title Placeholder"

    @State
    private var songArtist = "Song Artist Placeholder"

    @State
    private var songAlbum = "Song Album Placeholder"

    @State
    private var songRequestedBy = ""

    @State
    private var songCover = getImage([])

    private func setMetadata(_ metadata: Metadata?) {
        guard let song = metadata?.song_history.first else {
            return
        }

        noMetadata = false
        songTitle = song.title
        songArtist = song.artist
        songAlbum = song.album
        songRequestedBy = song.requested_by ?? ""
        songCover = getImage(song.cover)
    }

    var body: some View {
        HStack(spacing: 10) {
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
                        if !noMetadata {
                            Image(systemName: "music.note")
                                .opacity(0.5)
                                .font(.title)
                        }
                    }
                }
            }
            .frame(width: 65, height: 65)
            .clipShape(.rect(cornerRadius: 5))

            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 0)

                Text(verbatim: songTitle)
                    .font(.subheadline)
                    .bold()
                    .marquee()

                Spacer(minLength: 0)

                if noMetadata || !songArtist.isEmpty {
                    Text(verbatim: songArtist)
                        .font(.subheadline)
                        .marquee()

                    Spacer(minLength: 0)
                }

                if noMetadata || !songAlbum.isEmpty {
                    Text(verbatim: songAlbum)
                        .font(.subheadline)
                        .italic()
                        .marquee()

                    Spacer(minLength: 0)
                }

                if !songRequestedBy.isEmpty {
                    Text("now.requested_by \(songRequestedBy)")
                        .font(.caption)
                        .marquee()

                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: 65)
        .task {
            setMetadata(MetadataFetcher.currentData)
        }
        .onReceive(metadataPublisher) { notification in
            setMetadata(notification.userInfo?["metadata"] as? Metadata)
        }
    }
}

#Preview {
    CurrentSongView()
}
