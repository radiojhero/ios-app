import SwiftUI

struct NowView: View {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)
    private let streamingStartedPublisher = NotificationCenter.default.publisher(for: .streamingStarted)
    private let streamingStoppedPublisher = NotificationCenter.default.publisher(for: .streamingStopped)

    @AppStorage("appearance")
    private var appearance: AppearanceMode = .system

    @State
    private var metadata: Metadata? = nil

    @State
    private var router = NavigationRouter()

    private let timeFormatter = {
        var formatter = DateComponentsFormatter()
        formatter.unitsStyle = .positional
        formatter.allowedUnits = [.minute, .second]
        formatter.zeroFormattingBehavior = [.pad]
        return formatter
    }()

    @State
    private var lastUpdatedAt: TimeInterval = -.infinity

    @State
    private var currentProgress = 0.0

    @State
    private var isAnimating = false

    @State
    private var playButtonIcon = "play.fill"

    @State
    private var isDisplayingLyrics = false

    @State
    private var isDisplayingHistory = false

    private func buildSecondaryRow() -> String {
        var djText = metadata?.program.djs.first?.name ?? ""
        if djText.isEmpty {
            djText = "Playlist"
        } else {
            djText = "DJ \(djText)"
        }

        return "\(djText) · \(metadata?.program.genre ?? "")"
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            let noMetadata = metadata == nil

            ScrollView {
                VStack(spacing: 10) {
                    Text("now.blurb")
                        .padding(.top, 15)
                        .font(.headline)

                    let radioShow = metadata?.program
                    let radioShowName = radioShow?.name
                    let radioShowCover = radioShow?.cover

                    ZStack(alignment: .bottom) {
                        AsyncImage(url: getImage(radioShowCover)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            default:
                                Rectangle()
                                    .fill(.secondary)
                                    .aspectRatio(contentMode: .fit)
                                    .opacity(0.25)

                            }
                        }
                        .aspectRatio(1, contentMode: .fit)
                        .containerRelativeFrame(.horizontal) { length, _ in length * 0.75 }

                        let dj = radioShow?.djs.first
                        let avatar = dj?.avatar

                        HStack(spacing: 10) {
                            if metadata?.is_live ?? true {
                                AsyncImage(url: getImage(avatar)) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    default:
                                        Rectangle()
                                            .fill(.secondary)
                                            .aspectRatio(contentMode: .fit)
                                    }
                                }
                                .frame(width: 50, height: 50)
                                .clipShape(.rect(cornerRadius: 25))
                            }

                            VStack(alignment: .leading, spacing: 0) {
                                Spacer(minLength: 0)
                                Text(verbatim: radioShowName ?? "Program Name")
                                    .font(.headline)
                                    .marquee()
                                Spacer(minLength: 0)
                                Text(verbatim: buildSecondaryRow())
                                    .font(.subheadline)
                                    .marquee()
                                Spacer(minLength: 0)
                            }
                            .frame(width: .infinity, height: 50)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .padding(.top, 70)
                        .colorScheme(.dark)
                        .background(
                            LinearGradient(
                                colors: [.clear, .black],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .opacity(noMetadata ? 0.25 : 1)
                        )
                    }
                    .clipShape(.rect(cornerRadius: 10))

                    HStack {
                        Button(StreamingFetcher.isRunning ? "now.pause" : "now.play", systemImage: playButtonIcon) {
                            StreamingFetcher.toggle()
                        }
                        .font(.largeTitle)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glassProminent)
                        .foregroundStyle(.white)
                        .controlSize(.extraLarge)
                        .buttonBorderShape(.circle)
                        .onReceive(streamingStartedPublisher) { _ in
                            playButtonIcon = "pause.fill"
                        }
                        .onReceive(streamingStoppedPublisher) { _ in
                            playButtonIcon = "play.fill"
                        }
                    }
                    .foregroundStyle(Color.accentColor)

                    CurrentSongView()

                    TimelineView(.animation) { context in
                        let song = metadata?.song_history.first
                        let duration = song?.duration == nil ? .infinity : TimeInterval((song?.duration ?? -1) / 1000)

                        let currentTime = metadata?.current_time ?? 0
                        let startTime = song?.start_time ?? 0

                        let currentProgress = TimeInterval((currentTime - startTime) / 1000)
                        let songProgress = noMetadata && duration == .infinity
                        ? 0
                        : min(duration, currentProgress + context.date.timeIntervalSince1970 - lastUpdatedAt)

                        let formattedProgress = timeFormatter.string(from: songProgress) ?? ""
                        let formattedDuration = duration == .infinity
                        ? noMetadata
                        ? "00:00"
                        : NSLocalizedString("now.live", comment: "")
                        : (timeFormatter.string(from: duration) ?? "")

                        HStack {
                            Text(verbatim: formattedProgress)
                                .font(.caption)
                                .monospacedDigit()

                            ProgressView(
                                value: noMetadata || duration == .infinity ? 0 : songProgress,
                                total: noMetadata ? 1 : TimeInterval(song?.duration ?? 1) / 1000,
                            )
                            .progressViewStyle(.linear)
                            .tint(.accentColor)

                            Text(verbatim: formattedDuration)
                                .font(.caption)
                                .monospacedDigit()
                        }
                    }

                    Text(verbatim: radioShow?.description ?? "Program description placeholder. It should wrap a few lines so the skeleton will properly pick them up and display them.")
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
                .containerRelativeFrame(.horizontal) { length, _ in length * 0.75 }
                .opacity(noMetadata && isAnimating ? 0.5 : 1.0)
                .disabled(noMetadata)
                .onAppear {
                    if noMetadata {
                        withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                            isAnimating = true
                        }
                    }
                }
                .onReceive(metadataPublisher) { notification in
                    metadata = notification.userInfo?["metadata"] as? Metadata
                    isAnimating = false
                    lastUpdatedAt = Date().timeIntervalSince1970
                }

                Rectangle()
                    .opacity(0)
                    .frame(height: 15)
            }
            .redacted(reason: noMetadata ? .placeholder : [])
            .tintIndicator()
            .background(Color("JHBackgroundColor"))
            .logoNavigationBar()
            .navigationTitle("now")
            .handleDeepLinks()
            .toolbar {
                if !noMetadata {
                    Menu("now.more", systemImage: "ellipsis") {
                        Button("now.lyrics", systemImage: "quote.bubble") {
                            isDisplayingLyrics.toggle()
                        }
                        Button("now.history", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90") {
                            isDisplayingHistory.toggle()
                        }
                        Button("now.schedule", systemImage: "calendar") {
                            router.navigate(to: URL(string: ConfigFetcher.getConfig("scheduleUrl") as! String)!)
                        }
                    }
                    .sheet(isPresented: $isDisplayingLyrics) {
                        LyricsView()
                            .presentationDetents([.medium, .large])
                    }
                    .sheet(isPresented: $isDisplayingHistory) {
                        HistoryView()
                            .presentationDetents([.medium, .large])
                    }
                }
            }
        }
        .environment(router)
    }
}


#Preview {
    NowView()
}
