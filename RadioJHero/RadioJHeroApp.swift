import AVFoundation
import OneSignalFramework
import SwiftUI
import Sentry

@main
struct RadioJHeroApp: App {
    private let metadataPublisher = NotificationCenter.default.publisher(for: .metadataFetched)

    @AppStorage("stream")
    private var stream: StreamingMode = .full

    // SwiftUI apps don't have an AppDelegate by default
    // This adapter lets us use UIApplicationDelegate methods like didFinishLaunchingWithOptions
    @UIApplicationDelegateAdaptor(AppDelegate.self)
    var appDelegate

    init() {
        StreamingFetcher.quality = stream

        SentrySDK.start { options in
            options.dsn = ConfigFetcher.getConfig("sentryUrl") as? String

            // Adds IP for users.
            // For more information, visit: https://docs.sentry.io/platforms/apple/data-management/data-collected/
            options.sendDefaultPii = true

            // Set tracesSampleRate to 1.0 to capture 100% of transactions for performance monitoring.
            // We recommend adjusting this value in production.
            options.tracesSampleRate = 1.0

            // Configure profiling. Visit https://docs.sentry.io/platforms/apple/profiling/ to learn more.
            options.configureProfiling = {
                $0.sessionSampleRate = 1.0 // We recommend adjusting this value in production.
                $0.lifecycle = .trace
            }

            options.attachScreenshot = true // This adds a screenshot to the error events
            options.attachViewHierarchy = true // This adds the view hierarchy to the error events
        }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
        } catch {
            print("No BG audio controls: \(error)")
        }
    }

    var body: some Scene {
        let metadataObject = MetadataObject()

        WindowGroup {
            ContentView()
                .onReceive(metadataPublisher) { notification in
                    metadataObject.data = notification.userInfo?["metadata"] as? Metadata
                }
                .environmentObject(metadataObject)
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
    // Called once when the app finishes launching
    // This is the earliest point to initialize SDKs
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        ConfigFetcher.start(UserDefaults.standard.bool(forKey: Settings.remoteConfigLoaded))
        MetadataFetcher.start()

        // Enable verbose logging to debug issues (remove in production)
        //OneSignal.Debug.setLogLevel(.LL_VERBOSE)

        OneSignal.setConsentRequired(true)
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            OneSignal.setConsentGiven(settings.authorizationStatus == .authorized)
        }

        // Replace with your 36-character App ID from Dashboard > Settings > Keys & IDs
        OneSignal.initialize(ConfigFetcher.getConfig("onesignalApp") as! String, withLaunchOptions: launchOptions)

        return true
    }
}
