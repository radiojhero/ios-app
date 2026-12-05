import AVFoundation
import MediaPlayer

class StreamingFetcher {
    enum StreamingState {
        case playing
        case buffering
        case paused
    }

    static var state: StreamingState {
        _state
    }
    static var quality: StreamingMode {
        get {
            _quality
        }
        set(value) {
            _quality = value
            switch value {
            case .low:
                MetadataFetcher.offset = 16384
                ext = "ogg"
            case .medium:
                MetadataFetcher.offset = 8192
                ext = "aac"
            case .full:
                MetadataFetcher.offset = 8192
                ext = "mp3"
            }

            MetadataFetcher.restart()

            if _state != .paused {
                stop()
                start()
            }
        }
    }
    private static let player = AVPlayer()
    private static var _state = StreamingState.paused
    private static var _quality: StreamingMode = .full
    private static var ext = "mp3"
    private static var albumArt = URL(string: "about:blank")!
    private static var firstTime = true
    private static var statusObservation: NSKeyValueObservation?

    static func start() {
        let audioSession = AVAudioSession.sharedInstance()

        if firstTime {
            firstTime = false
            registerForNotifications()
            setupRemoteTransportControls()
            observePlayer()
            do {
                try audioSession.setCategory(.playback, mode: .default, policy: .longFormAudio)
            } catch {
                print("Could not set audio session category: \(error)")
            }
        }

        guard _state == .paused else {
            return
        }

        _state = .buffering

        Task {
            do {
                try await audioSession.activate()
            } catch {
                print("No audio: \(error)")
            }
        }

        player.replaceCurrentItem(with: AVPlayerItem(url: URL(string: ConfigFetcher.getConfig("streamingUrlTemplate") as! String + ext)!))
        player.play()
        setupNowPlaying(MetadataFetcher.currentData)

        if UIApplication.shared.applicationState == .background {
            ConfigFetcher.start()
            MetadataFetcher.start()
        }
    }

    static func stop() {
        guard _state != .paused else {
            return
        }

        _state = .paused
        player.pause()
        player.replaceCurrentItem(with: nil)

        if UIApplication.shared.applicationState == .background {
            ConfigFetcher.stop()
            MetadataFetcher.stop()
        }
    }

    static func toggle() {
        _state == .paused ? start() : stop()
    }

    private static func registerForNotifications() {
        // swiftlint:disable:next discarded_notification_center_observer
        NotificationCenter.default.addObserver(forName: .metadataFetched, object: nil, queue: nil) { notification in
            setupNowPlaying(notification.userInfo?["metadata"] as? Metadata)
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.didBecomeInactiveNotification, object: AVAudioSession.sharedInstance(), queue: nil) { notification in
            guard let context = notification.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext else {
                return
            }


            switch context.source {
            case .app, .system:
                stop()
            @unknown default:
                break
            }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.resumptionRecommendationNotification, object: AVAudioSession.sharedInstance(), queue: nil) { notification in
            guard let context = notification.userInfo?[AVAudioSession.resumptionContextKey] as? AVAudioSession.ResumptionContext else {
                return
            }

            switch context.recommendation {
            case .shouldResume:
                start()
            case .shouldNotResume:
                break
            @unknown default:
                break
            }
        }
    }

    private static func setupRemoteTransportControls() {
        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { _ in
            if _state == .paused {
                start()
                return .success
            }
            return .commandFailed
        }

        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { _ in
            if _state != .paused {
                stop()
                return .success
            }
            return .commandFailed
        }
    }

    private static func observePlayer() {
        statusObservation = player.observe(\.timeControlStatus, options: [.new]) { player, _ in
            DispatchQueue.main.async {
                switch player.timeControlStatus {
                case .playing:
                    _state = .playing
                    NotificationCenter.default.post(name: .streamingStarted, object: nil)
                    print("Streaming is now playing.")
                case .waitingToPlayAtSpecifiedRate:
                    _state = .buffering
                    NotificationCenter.default.post(name: .streamingBuffering, object: nil)
                    print("Streaming is loading...")
                case .paused:
                    _state = .paused
                    NotificationCenter.default.post(name: .streamingStopped, object: nil)
                    print("Streaming has been paused.")
                @unknown default:
                    break
                }
            }
        }
    }

    private static func setupNowPlaying(_ metadata: Metadata?) {
        let nowPlaying = MPNowPlayingInfoCenter.default()

        if nowPlaying.nowPlayingInfo == nil {
            nowPlaying.nowPlayingInfo = [:]
        }

        let lyrics = metadata?.current_song_lyrics?.first { item in item.id == "raw" }
        guard let song = metadata?.song_history.first else {
            return
        }

        nowPlaying.nowPlayingInfo?[MPMediaItemPropertyTitle] = song.title.isEmpty ? nil : song.title
        nowPlaying.nowPlayingInfo?[MPMediaItemPropertyArtist] = song.artist.isEmpty ? nil : song.artist
        nowPlaying.nowPlayingInfo?[MPMediaItemPropertyAlbumTitle] = song.album.isEmpty ? nil : song.album
        nowPlaying.nowPlayingInfo?[MPMediaItemPropertyGenre] = metadata?.program.genre
        nowPlaying.nowPlayingInfo?[MPMediaItemPropertyLyrics] = lyrics?.text
        nowPlaying.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] = player.rate
        nowPlaying.nowPlayingInfo?[MPNowPlayingInfoPropertyIsLiveStream] = true

        let programImageSrc = getImage(song.cover)
        if albumArt != programImageSrc {
            albumArt = programImageSrc

            DispatchQueue.global().async {
                if let data = try? Data(contentsOf: albumArt) {
                    if let image = UIImage(data: data) {
                        DispatchQueue.main.async {
                            nowPlaying.nowPlayingInfo?[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
                        }
                    }
                } else {
                    nowPlaying.nowPlayingInfo?[MPMediaItemPropertyArtwork] = nil
                }
            }
        }
    }
}

extension Notification.Name {
    static let streamingStarted = Notification.Name("com.radiojhero.app.streamingStarted")
    static let streamingBuffering = Notification.Name("com.radiojhero.app.streamingBuffering")
    static let streamingStopped = Notification.Name("com.radiojhero.app.streamingStopped")
}
