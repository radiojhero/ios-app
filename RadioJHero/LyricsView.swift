import SwiftUI

fileprivate let placeholder = [
    Metadata.SongLyricVerse(id: "0", startTime: 0, endTime: 0, text: "We're no strangers to love"),
    Metadata.SongLyricVerse(id: "1", startTime: 0, endTime: 0, text: "You know the rules and so do I"),
    Metadata.SongLyricVerse(id: "2", startTime: 0, endTime: 0, text: "A full commitment's what I'm thinking of"),
    Metadata.SongLyricVerse(id: "3", startTime: 0, endTime: 0, text: "You wouldn't get this from any other guy"),
    Metadata.SongLyricVerse(id: "4", startTime: 0, endTime: 0, text: "I just wanna tell you how I'm feeling"),
    Metadata.SongLyricVerse(id: "5", startTime: 0, endTime: 0, text: "Gotta make you understand"),
    Metadata.SongLyricVerse(id: "6", startTime: 0, endTime: 0, text: "Never gonna give you up"),
    Metadata.SongLyricVerse(id: "7", startTime: 0, endTime: 0, text: "Never gonna let you down"),
    Metadata.SongLyricVerse(id: "8", startTime: 0, endTime: 0, text: "Never gonna run around and desert you"),
    Metadata.SongLyricVerse(id: "9", startTime: 0, endTime: 0, text: "Never gonna make you cry"),
    Metadata.SongLyricVerse(id: "a", startTime: 0, endTime: 0, text: "Never gonna say goodbye"),
    Metadata.SongLyricVerse(id: "b", startTime: 0, endTime: 0, text: "Never gonna tell a lie and hurt you"),
    Metadata.SongLyricVerse(id: "c", startTime: 0, endTime: 0, text: "We've known each other for so long"),
    Metadata.SongLyricVerse(id: "d", startTime: 0, endTime: 0, text: "Your heart's been aching, but you're too shy to say it"),
    Metadata.SongLyricVerse(id: "e", startTime: 0, endTime: 0, text: "Inside, we both know what's been going on"),
    Metadata.SongLyricVerse(id: "f", startTime: 0, endTime: 0, text: "We know the game, and we're gonna play it"),
    Metadata.SongLyricVerse(id: "g", startTime: 0, endTime: 0, text: "And if you ask me how I'm feeling"),
    Metadata.SongLyricVerse(id: "h", startTime: 0, endTime: 0, text: "Don't tell me you're too blind to see"),
]

struct LyricsView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    @EnvironmentObject
    private var metadataObject: MetadataObject

    private var metadata: Metadata? { metadataObject.data }

    private var hasMetadata: Bool { metadata != nil }

    @State
    private var isAnimating = false

    @State
    private var currentVerseId = ""

    private var isRawLyrics: Bool {
        guard metadata?.current_song_lyrics?.first(where: { item in item.id == "raw" }) != nil else {
            return false
        }

        return true
    }

    private var lyrics: [Metadata.SongLyricVerse] { metadata?.current_song_lyrics ?? [] }

    var expanded: Bool = false

    func adjustScroll(songProgress: TimeInterval, proxy: ScrollViewProxy, animate: Bool = true) {
        for verse in lyrics {
            if currentVerseId != verse.id
                && TimeInterval(verse.startTime) / 1000 <= songProgress
                && songProgress < TimeInterval(verse.endTime) / 1000
            {
                currentVerseId = verse.id

                if !animate {
                    proxy.scrollTo(verse.id, anchor: .top)
                    break
                }

                withAnimation(.easeInOut(duration: 0.15)) {
                    proxy.scrollTo(verse.id, anchor: .top)
                }
                break
            }
        }
    }

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if lyrics.isEmpty {
                    VStack {
                        if !expanded {
                            CurrentSongView()
                        }
                        Spacer()

                        if hasMetadata {
                            Text("now.lyrics.none")
                                .font(.title2)
                                .multilineTextAlignment(.center)
                            Spacer()
                        } else {
                            ScrollView {
                                LazyVStack(alignment: .leading) {
                                    ForEach(placeholder) { verse in
                                        Text(verbatim: verse.text)
                                            .padding([.top], 20)
                                            .font(.title2)
                                    }
                                }
                                .padding([.horizontal], 20)
                            }
                            .scrollDisabled(true)
                            .ignoresSafeArea(edges: [.bottom])
                        }
                    }
                    .padding(20)
                    .redacted(reason: hasMetadata ? [] : .placeholder)
                    .opacity(!hasMetadata && isAnimating ? 0.5 : 1.0)
                    .onAppear {
                        if hasMetadata {
                            isAnimating = false
                        } else {
                            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                                isAnimating = true
                            }
                        }
                    }
                } else if isRawLyrics {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            if !expanded {
                                CurrentSongView()
                            }
                            Text(verbatim: lyrics.first(where: { item in item.id == "raw" })?.text ?? "")
                                .font(.title2)
                            Rectangle().frame(height: 0)
                        }
                        .padding(20)
                    }
                    .tintIndicator()
                } else {
                    ScrollViewReader { proxy in
                        if !expanded {
                            CurrentSongView().padding(20)
                        }
                        ZStack(alignment: .topLeading) {
                            GeometryReader { geometry in
                                ScrollView {
                                    LazyVStack(alignment: .leading) {
                                        ForEach(lyrics) { verse in
                                            Text(verbatim: verse.text)
                                                .padding([.top], 20)
                                                .font(.title2)
                                                .opacity(currentVerseId == verse.id ? 1 : 0.25)
                                                .animation(.easeInOut(duration: 0.15), value: currentVerseId)
                                                .id(verse.id)
                                        }
                                        Spacer(minLength: geometry.size.height)
                                    }
                                    .padding([.horizontal], 20)
                                }
                                .scrollDisabled(true)
                                .ignoresSafeArea(edges: [.bottom])
                            }
                            TimelineView(.animation) { context in
                                let song = metadata?.song_history.first
                                let duration = song?.duration == nil ? .infinity : TimeInterval(song?.duration ?? -1) / 1000

                                let currentTime = metadata?.current_time ?? 0
                                let startTime = song?.start_time ?? 0

                                let currentProgress = TimeInterval(currentTime - startTime) / 1000
                                let offset = currentProgress + context.date.timeIntervalSince1970 - TimeInterval(currentTime) / 1000
                                let songProgress = !hasMetadata && duration == .infinity ? 0 : min(duration, offset)

                                Image(systemName: "chevron.forward")
                                    .foregroundColor(.red)
                                    .offset(y: 25)
                                    .onAppear {
                                        adjustScroll(songProgress: songProgress, proxy: proxy, animate: false)
                                    }
                                    .onChange(of: songProgress) { oldValue, newValue in
                                        if oldValue - 10 <= newValue {
                                            adjustScroll(songProgress: newValue, proxy: proxy)
                                        } else {
                                            currentVerseId = ""
                                            proxy.scrollTo(metadata?.current_song_lyrics?.first?.id ?? "", anchor: .top)
                                        }
                                    }
                            }
                        }
                        .mask {
                            VStack(spacing: 0) {
                                LinearGradient(
                                    colors: [.clear, .black],
                                    startPoint: .top,
                                    endPoint: .bottom,
                                ).frame(height: 20)
                                LinearGradient(
                                    stops: [
                                        Gradient.Stop(color: .black, location: 1 / 3),
                                        Gradient.Stop(color: .clear, location: 1),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom,
                                )
                            }
                            .ignoresSafeArea(edges: [.bottom])
                        }
                    }
                }
            }
            .background(Color("JHBackgroundColor3"))
            .navigationTitle("now.lyrics")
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

    LyricsView()
        .onReceive(metadataPublisher) { _ in
            metadataObject.data = MetadataFetcher.currentData
        }
        .environmentObject(metadataObject)
}
