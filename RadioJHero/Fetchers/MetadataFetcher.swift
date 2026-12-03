import Combine
import Foundation

func getImage(_ sizes: [Metadata.ImageSize]?) -> URL {
    for size in sizes ?? [] {
        if size.sizes == "any" {
            return URL(string: size.src) ?? URL(string: "about:blank")!
        }
    }
    return URL(string: "about:blank")!
}

// swiftlint:disable identifier_name
struct Metadata: Codable {
    enum RadioShowType: String, Codable {
        case playlist
        case podcast
        case commercialBreak = "commercial_break"
        case live
    }

    struct ImageSize: Codable {
        var src: String
        var sizes: String
        var type: String
    }

    struct DJEntry: Codable {
        var name: String
        var avatar: [ImageSize]
    }

    struct RadioShow: Codable {
        var name: String
        var type: RadioShowType
        var djs: [DJEntry]
        var cover: [ImageSize]
        var genre: String
        var description: String
    }

    struct Listeners: Codable {
        var current: Int
        var max: Int
    }

    struct SongEntry: Codable {
        var album: String
        var artist: String
        var title: String
        var duration: Int64?
        var start_time: Int64
        var requested_by: String?
        var cover: [ImageSize]?
    }

    struct SongLyricVerse: Codable, Identifiable {
        var id: String
        var startTime: Int64
        var endTime: Int64
        var text: String
    }

    var current_time: Int64
    var is_live: Bool
    var program: RadioShow
    var listeners: Listeners
    var song_history: [SongEntry]
    var current_song_lyrics: [SongLyricVerse]?
}
// swiftlint:enable identifier_name

class MetadataObject: ObservableObject {
    @Published
    var data: Metadata? = nil
}

class MetadataFetcher {
    static var currentData: Metadata? {
        _data
    }
    static var isRunning: Bool {
        _isRunning
    }
    static var offset: Int64 = 0
    private static var _data: Metadata?
    private static var metadataDelay: Timer?
    private static var urlSession: URLSession?
    private static var _isRunning = false
    private static let interval: Int64 = 15000

    static func start() {
        guard !_isRunning else {
            return
        }

        _isRunning = true
        print("Metadata fetcher started.")
        urlSession = URLSession(configuration: .default)
        fetch()
    }

    static func stop() {
        guard _isRunning else {
            return
        }

        _isRunning = false
        metadataDelay?.invalidate()
        metadataDelay = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
        print("Metadata fetcher stopped.")
    }

    static func fetch() {
        print("Fetching metadata...")

        let url = URL(string: ConfigFetcher.getConfig("metadataUrl") as! String)!
            .appending(queryItems: [URLQueryItem(name: "offset", value: String(offset))])
        let task = urlSession!.dataTask(with: url) { data, _, error in
            guard let data = data else {
                print("Error while fetching metadata: \(error!)")
                NotificationCenter.default.post(name: .metadataError, object: self, userInfo: [
                    "error": error!
                ])
                setTimeout(interval)
                return
            }

            do {
                _data = try JSONDecoder().decode(Metadata.self, from: data)
                print("Metadata fetched and parsed.")
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .metadataFetched, object: self, userInfo: [
                        "metadata": _data!
                    ])

                    let song = _data!.song_history.first!
                    let songDuration = song.duration
                    let delay = songDuration == nil ? interval : max(0, min(interval, song.start_time + song.duration! - _data!.current_time))
                    setTimeout(delay)
                }
            } catch {
                print("Error while parsing metadata: \(error)")
                NotificationCenter.default.post(name: .metadataError, object: self, userInfo: [
                    "error": error
                ])
                setTimeout(interval)
            }
        }

        task.resume()
    }

    private static func setTimeout(_ delay: Int64) {
        metadataDelay?.invalidate()
        metadataDelay = .scheduledTimer(withTimeInterval: Double(delay) / 1000.0, repeats: false) { _ in
            fetch()
        }
    }
}

extension Notification.Name {
    static let metadataFetched = Notification.Name("com.radiojhero.app.metadataFetched")
    static let metadataError = Notification.Name("com.radiojhero.app.metadataError")
}
