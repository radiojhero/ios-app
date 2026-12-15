import Foundation
import SwiftUI

struct HistoryView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    @EnvironmentObject
    private var metadataObject: MetadataObject

    private var metadata: Metadata? { metadataObject.data }

    private var formatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = getLocale()
        formatter.setLocalizedDateFormatFromTemplate("jmm")
        return formatter
    }

    private var songs: ArraySlice<Metadata.SongEntry> { (metadata?.song_history ?? []).dropFirst(1) }

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if songs.isEmpty {
                    Text("now.history.none")
                        .padding(20)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 20) {
                            ForEach(songs, id: \.start_time) { song in
                                HStack {
                                    Text(formatter.string(from: Date(timeIntervalSince1970: TimeInterval(song.start_time) / 1000)))
                                        .font(.caption2)
                                        .monospacedDigit()
                                        .padding(.vertical, 3)
                                        .padding(.horizontal, 5)
                                        .background(Color("JHForegroundColor").opacity(0.1))
                                        .clipShape(.rect(cornerRadius: 3))
                                        .rotationEffect(.degrees(-90))
                                        .padding(.horizontal, -12)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Spacer(minLength: 0)

                                        Text(verbatim: song.title)
                                            .bold()
                                            .lineLimit(1)
                                            .truncationMode(.tail)

                                        Spacer(minLength: 0)

                                        if !song.artist.isEmpty {
                                            Text(verbatim: song.artist)
                                                .lineLimit(1)
                                                .truncationMode(.tail)

                                            Spacer(minLength: 0)
                                        }

                                        if !song.album.isEmpty {
                                            Text(verbatim: song.album)
                                                .italic()
                                                .lineLimit(1)
                                                .truncationMode(.tail)

                                            Spacer(minLength: 0)
                                        }
                                    }
                                    .font(.caption)
                                    .frame(height: 30)
                                }
                            }
                        }
                        .padding(20)
                    }
                    .tintIndicator()
                }
            }
            .navigationTitle("now.history")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button(role: .close) {
                    dismiss()
                }
            }
        }
    }
}

#Preview {
    let metadataObject = MetadataObject()

    let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    HistoryView()
        .onReceive(metadataPublisher) { _ in
            metadataObject.data = MetadataFetcher.currentData
        }
        .environmentObject(metadataObject)
}
