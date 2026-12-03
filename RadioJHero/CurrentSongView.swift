import SwiftUI

struct CurrentSongView: View {
    @EnvironmentObject
    private var metadataObject: MetadataObject

    private var hasMetadata: Bool { metadataObject.data != nil }

    private var song: Metadata.SongEntry? { metadataObject.data?.song_history.first }

    var body: some View {
        HStack(spacing: 10) {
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
                                .font(.title)
                        }
                    }
                }
            }
            .frame(width: 65, height: 65)
            .clipShape(.rect(cornerRadius: 5))

            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 0)

                Text(verbatim: song?.title ?? "Song Title Placeholder")
                    .font(.subheadline)
                    .bold()
                    .marquee()

                Spacer(minLength: 0)

                if !hasMetadata || !(song?.artist ?? "").isEmpty {
                    Text(verbatim: song?.artist ?? "Song Artist Placeholder")
                        .font(.subheadline)
                        .marquee()

                    Spacer(minLength: 0)
                }

                if !hasMetadata || !(song?.album ?? "").isEmpty {
                    Text(verbatim: song?.album ?? "Song Album Placeholder")
                        .font(.subheadline)
                        .italic()
                        .marquee()

                    Spacer(minLength: 0)
                }

                if !(song?.requested_by ?? "").isEmpty {
                    Text("now.requested_by \(song?.requested_by ?? "")")
                        .font(.caption)
                        .marquee()

                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: 65)
    }
}

#Preview {
    let metadataObject = MetadataObject()

    let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    CurrentSongView()
        .onReceive(metadataPublisher) { notification in
            metadataObject.data = notification.userInfo?["metadata"] as? Metadata
        }
        .environmentObject(metadataObject)
}
