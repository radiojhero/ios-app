import Combine
import EventSource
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

fileprivate struct NextMetadata: Codable {
    struct NextLyrics: Codable {
        var start_time: Int64
        var lyrics: [Metadata.SongLyricVerse]
    }

    struct NextRadioShows: Codable {
        var timestamp: Int64
        var radio_show: [Metadata.RadioShow]
    }

    var next_lyrics: [NextLyrics]
    var next_radio_shows: [NextRadioShows]
    var next_songs: [Metadata.SongEntry]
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
    private static var eventSource: EventSource?
    private static var _isRunning = false
    private static var _timeouts: [Timer] = []
    private static let jsonDecoder = JSONDecoder()

    private static func setData(_ data: Metadata) {
        _data = data
    }

    private static func pushTimeout(_ timeout: Timer) {
        _timeouts.append(timeout)
    }

    private static func shiftTimeout() {
        _timeouts.remove(at: 0)
    }

    private static func clearTimeouts() {
        for timeout in _timeouts {
            timeout.invalidate()
        }
        _timeouts = []
    }

    static func start() {
        guard !_isRunning else {
            return
        }

        _isRunning = true
        print("Metadata fetcher started.")
        let url = URL(string: "\(ConfigFetcher.getConfig("metadataUrl") as! String)/sse")!
            .appending(queryItems: [URLQueryItem(name: "offset", value: String(offset))])
        eventSource = EventSource(url: url)
        eventSource?.onOpen = {
            print("Connection to metadata endpoint established.")
        }

        eventSource?.onMessage = { event in
            let type = event.event ?? "message"
            print("Received metadata event: \(type)")
            do {
                let currentTime = Int64(event.id ?? "0") ?? 0
                let isNext = type == "next"

                @Sendable
                func dispatch(_ event: [String : String], _ offset: Int64 = 0) async throws {
                    var data = await _data ?? Metadata(
                        current_time: 0,
                        is_live: false,
                        program: Metadata.RadioShow(name: "", type: .playlist, djs: [], cover: [], genre: "", description: ""),
                        listeners: Metadata.Listeners(current: 0, max: 0),
                        song_history: [],
                    )
                    data.current_time = currentTime + offset

                    switch (event["event"]) {
                    case "reset":
                        data = try await jsonDecoder.decode(Metadata.self, from: event["data"]?.data(using: .utf8, allowLossyConversion: true) ?? Data())
                    case "radioShow":
                        data.program = try await jsonDecoder.decode(Metadata.RadioShow.self, from: event["data"]?.data(using: .utf8, allowLossyConversion: true) ?? Data())
                    case "song":
                        let song = try await jsonDecoder.decode(Metadata.SongEntry.self, from: event["data"]?.data(using: .utf8, allowLossyConversion: true) ?? Data())
                        data.song_history.insert(song, at: 0)
                        _ = data.song_history.popLast()
                    case "listeners":
                        data.listeners = try await jsonDecoder.decode(Metadata.Listeners.self, from: event["data"]?.data(using: .utf8, allowLossyConversion: true) ?? Data())
                    case "lyrics":
                        data.current_song_lyrics = try await jsonDecoder.decode([Metadata.SongLyricVerse].self, from: event["data"]?.data(using: .utf8, allowLossyConversion: true) ?? Data())
                    default:
                        break
                    }

                    if offset > 0 {
                        if event["event"] == "song" && !isNext {
                            data.song_history[0].start_time += offset
                        }

                        await shiftTimeout()
                    }

                    await setData(data)

                    Task { @MainActor in
                        NotificationCenter.default.post(name: .metadataFetched, object: self, userInfo: [
                            "metadata": _data!
                        ])
                    }
                }

                @Sendable
                func delayDispatch(_ event: [String : String], _ offset: Int64) async throws {
                    Task { @MainActor in
                        let timeout = Timer.scheduledTimer(withTimeInterval: TimeInterval(offset) / 1000, repeats: false) { _ in
                            Task {
                                do {
                                    try await dispatch(event, offset)
                                } catch {
                                    print("Error while receiving metadata: \(error)")
                                    await NotificationCenter.default.post(name: .metadataError, object: self, userInfo: [
                                        "error": error
                                    ])
                                }
                            }
                        }
                        pushTimeout(timeout)
                    }
                }

                if await offset == 0 ||
                    event.event == "listeners" ||
                    event.event == "reset"
                {
                    try await dispatch(["event": type, "data": event.data])
                    return
                }

                @Sendable
                func parseNextMetadata() async throws -> NextMetadata {
                    try await jsonDecoder.decode(NextMetadata.self, from: event.data.data(using: .utf8, allowLossyConversion: true) ?? Data())
                }

                if !isNext {
                    try await delayDispatch(["event": type, "data": event.data], offset)
                    return
                }

                let data = try await parseNextMetadata()

                for item in data.next_lyrics {
                    try await delayDispatch(
                        ["event": "lyrics", "data": String(data: try JSONSerialization.data(withJSONObject: item.lyrics), encoding: .utf8)!],
                        item.start_time - currentTime,
                    )
                }

                for item in data.next_radio_shows {
                    try await delayDispatch(
                        ["event": "radioShow", "data": String(data: try JSONSerialization.data(withJSONObject: item.radio_show), encoding: .utf8)!],
                        item.timestamp - currentTime,
                    )
                }

                for song in data.next_songs {
                    try await delayDispatch(
                        ["event": "song", "data": String(data: try JSONSerialization.data(withJSONObject: song), encoding: .utf8)!],
                        song.start_time - currentTime,
                    )
                }
            } catch {
                print("Error while receiving metadata: \(error)")
                await NotificationCenter.default.post(name: .metadataError, object: self, userInfo: [
                    "error": error
                ])
            }
        }

        eventSource?.onError = { error in
            if let error = error {
                print("Metadata endpoint error: \(error)")
                await NotificationCenter.default.post(name: .metadataError, object: self, userInfo: [
                    "error": error
                ])
                return
            }

            print("Connection to metadata endpoint closed.")
        }
    }

    static func stop(_ restart: Bool = false) {
        guard _isRunning else {
            return
        }

        Task {
            _isRunning = false
            clearTimeouts()
            await eventSource?.close()
            eventSource = nil
            print("Metadata fetcher stopped.")

            if restart {
                start()
            }
        }
    }

    static func restart() {
        stop(true)
    }
}

extension Notification.Name {
    static let metadataFetched = Notification.Name("com.radiojhero.app.metadataFetched")
    static let metadataError = Notification.Name("com.radiojhero.app.metadataError")
}
