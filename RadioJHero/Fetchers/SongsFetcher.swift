import Foundation

nonisolated struct Song: CustomStringConvertible, Hashable {
    let album: String
    let artist: String
    let title: String
    let cover: URL
    var path: String?

    var description: String { [album, artist, title].filter { !$0.isEmpty }.joined(separator: " - ") }
}

class SongsFetcher {
    private static var isFetching = false

    static func fetch() {
        print("Fetching songs...")

        let url = URL(string: ConfigFetcher.getConfig("songsUrl") as! String)!
        let task = URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data = data else {
                print("Error while fetching songs: \(error!)")
                NotificationCenter.default.post(name: .songsError, object: self, userInfo: [
                    "error": error!
                ])
                return
            }

            do {
                let dictionary = try JSONSerialization.jsonObject(with: data, options: []) as! [String: Any]
                let songs = dictionary.map { item in
                    let value = item.value as! [String: Any]
                    return Song(
                        album: value["album"] as! String,
                        artist: value["artist"] as! String,
                        title: value["title"] as! String,
                        cover: URL(string: value["cover"] as! String)!,
                        path: item.key,
                    )
                }.sorted { a, b in String(describing: a) < String(describing: b) }
                print("Songs fetched and parsed.")
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .songsFetched, object: self, userInfo: ["songs": songs])
                }
            } catch {
                print("Error while parsing songs: \(error)")
                NotificationCenter.default.post(name: .songsError, object: self, userInfo: ["error": error])
            }
        }

        task.resume()
    }
}

extension Notification.Name {
    static let songsFetched = Notification.Name("com.radiojhero.app.songsFetched")
    static let songsError = Notification.Name("com.radiojhero.app.songsError")
}
