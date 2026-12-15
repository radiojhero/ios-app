import Foundation

nonisolated struct Settings {
    static let configuration = "configuration"
    static let remoteConfigLoaded = "remoteConfigLoaded"
}

class ConfigFetcher {
    static var isRunning: Bool {
        _isRunning
    }
    private static var configTimer: Timer?
    private static var urlSession: URLSession?
    private static var _isRunning = false

    static func start(_ async: Bool = true) {
        guard !_isRunning else {
            return
        }

        _isRunning = true
        print("Configuration fetcher started.")
        urlSession = URLSession(configuration: .default)
        fetch(async)
        configTimer = .scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in
            fetch(async)
        }
    }

    static func stop() {
        guard _isRunning else {
            return
        }
        _isRunning = false
        configTimer?.invalidate()
        configTimer = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
        print("Configuration fetcher stopped.")
    }

    private static func fetch(_ async: Bool) {
        print("Fetching configuration...")

        let configUrl = URL(string: "https://api.radiojhero.com/ios-app.plist")!
        let urlRequest = URLRequest(url: configUrl, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20.0)
        var semaphore: DispatchSemaphore?

        if !async {
            semaphore = DispatchSemaphore(value: 0)
        }

        var data: Data?
        var error: Error?

        let task = urlSession!.dataTask(with: urlRequest) { innerData, _, innerError in
            data = innerData
            error = innerError

            guard async else {
                semaphore?.signal()
                return
            }

            try! serialize(data: data, error: error)
            return
        }

        task.resume()

        guard !async else {
            return
        }

        semaphore?.wait()
        try! serialize(data: data, error: error)
    }

    private static func serialize(data: Data?, error: Error?) throws {
        guard error == nil else {
            throw error!
        }

        let dictionary = try! PropertyListSerialization.propertyList(from: data!, options: .mutableContainers, format: nil) as! [String: AnyObject]
        UserDefaults.standard.set(dictionary, forKey: Settings.configuration)
        UserDefaults.standard.set(true, forKey: Settings.remoteConfigLoaded)
        print("Configuration fetched and parsed.")
    }

    nonisolated static func getConfig(_ key: String) -> Any? {
        return UserDefaults.standard.dictionary(forKey: Settings.configuration)?[key]
    }
}
