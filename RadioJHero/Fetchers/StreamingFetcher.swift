import AVFoundation
import MediaPlayer

class StreamingFetcher {

    static var isRunning: Bool {
        _isRunning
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

            if isRunning {
                stop()
                start()
            }
        }
    }
    private static let player = AVPlayer()
    private static var _isRunning = false
    private static var _quality: StreamingMode = .full
    private static var ext = "mp3"
    private static var albumArt = URL(string: "about:blank")!
    private static var firstTime = true

    static func start() {
        let audioSession = AVAudioSession.sharedInstance()

        if firstTime {
            firstTime = false
            registerForNotifications()
            setupRemoteTransportControls()
            do {
                try audioSession.setCategory(.playback, mode: .default, policy: .longFormAudio)
            } catch {
                print("Could not set audio session category: \(error)")
            }
        }

        guard !_isRunning else {
            return
        }

        _isRunning = true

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
        NotificationCenter.default.post(name: .streamingStarted, object: self)
        print("Streaming is now playing.")

        if UIApplication.shared.applicationState == .background {
            ConfigFetcher.start()
            MetadataFetcher.start()
        }
    }

    static func stop() {
        guard _isRunning else {
            return
        }

        _isRunning = false
        player.replaceCurrentItem(with: nil)
        NotificationCenter.default.post(name: .streamingStopped, object: self)
        print("Streaming has been paused.")

        if UIApplication.shared.applicationState == .background {
            ConfigFetcher.stop()
            MetadataFetcher.stop()
        }
    }

    static func toggle() {
        _isRunning ? stop() : start()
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
            if !_isRunning {
                start()
                return .success
            }
            return .commandFailed
        }

        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { _ in
            if _isRunning {
                stop()
                return .success
            }
            return .commandFailed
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
    static let streamingStopped = Notification.Name("com.radiojhero.app.streamingStopped")
}
