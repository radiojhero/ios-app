import OneSignalFramework
import SwiftUI
import SwiftUIIntrospect

enum StreamingMode: String, CaseIterable, Identifiable {
    case full = "settings.stream.full"
    case medium = "settings.stream.medium"
    case low = "settings.stream.low"

    var id: String { self.rawValue }
    var localized: String { String(localized: String.LocalizationValue(self.rawValue)) }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "settings.appearance.system"
    case light = "settings.appearance.light"
    case dark = "settings.appearance.dark"

    var id: String { self.rawValue }
    var localized: String { String(localized: String.LocalizationValue(self.rawValue)) }

    var colorScheme: ColorScheme? {
        switch self {
            case .system: return nil
            case .light: return .light
            case .dark: return .dark
        }
    }
}

enum NotificationMode: String, CaseIterable, Identifiable {
    case none = "settings.notification.none"
    case radioShows = "settings.notification.radio_shows"
    case all = "settings.notification.all"

    var id: String { self.rawValue }
    var localized: String { String(localized: String.LocalizationValue(self.rawValue)) }
}

extension Bundle {
    var appVersion: String {
        return infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }
}

@Observable
class NavigationRouter {
    var path = NavigationPath()

    func navigate(to url: URL) {
        path.append(url)
    }
}

struct SettingsView: View {
    @AppStorage("stream")
    private var stream: StreamingMode = .full

    @AppStorage("appearance")
    private var appearance: AppearanceMode = .system

    @AppStorage("notification")
    private var notification: NotificationMode = .none

    @State
    private var router = NavigationRouter()

    @State
    private var promptAppSettings = false

    private func changeStream(_ mode: StreamingMode) {
        StreamingFetcher.quality = mode
    }

    private func setupNotifications(_ mode: NotificationMode) {
        guard mode != .none else {
            doSetValue(.none)
            return
        }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                OneSignal.setConsentGiven(true)
                OneSignal.Notifications.requestPermission({ accepted in
                    DispatchQueue.main.async {
                        doSetValue(accepted ? mode : .none)
                    }
                }, fallbackToSettings: false)
            case .denied:
                DispatchQueue.main.async {
                    doSetValue(.none)
                    self.promptAppSettings = true
                }
            case .authorized:
                DispatchQueue.main.async {
                    doSetValue(mode)
                }
            default:
                DispatchQueue.main.async {
                    doSetValue(.none)
                }
            }
        }
    }

    private func doSetValue(_ mode: NotificationMode) {
        let internalId = switch mode {
        case .none: 0
        case .radioShows: 1
        case .all: 2
        }

        print("Setting notification mode to \(mode) (\(internalId))...")
        OneSignal.User.addTag(key: "notification_mode", value: "\(internalId)")
    }

    init() {
        let internalId = OneSignal.User.getTags()["notification_mode"] ?? "0"
        notification = switch internalId {
        case "1": .radioShows
        case "2": .all
        default: .none
        }
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            Form {
                Section {
                    Button {
                        router.navigate(to: URL(string: ConfigFetcher.getConfig("aboutUrl") as! String)!)
                    } label: {
                        HStack {
                            Text("settings.about")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                                .imageScale(.small)
                        }
                    }
                }
                .listRowSeparatorTint(Color("JHBorderColor"))
                .listRowBackground(Color("JHBackgroundColor3"))

                Picker("settings.stream", selection: $stream) {
                    ForEach(StreamingMode.allCases) {
                        Text($0.localized).tag($0)
                    }
                }
                .onChange(of: stream) { _, newValue in
                    changeStream(newValue)
                }
                .listRowSeparatorTint(Color("JHBorderColor"))
                .listRowBackground(Color("JHBackgroundColor3"))

                Picker("settings.appearance", selection: $appearance) {
                    ForEach(AppearanceMode.allCases) {
                        Text($0.localized).tag($0)
                    }
                }
                .listRowSeparatorTint(Color("JHBorderColor"))
                .listRowBackground(Color("JHBackgroundColor3"))

                Picker("settings.notification", selection: $notification) {
                    ForEach(NotificationMode.allCases) {
                        Text($0.localized).tag($0)
                    }
                }
                .onChange(of: notification) { _, newValue in
                    setupNotifications(newValue)
                }
                .listRowSeparatorTint(Color("JHBorderColor"))
                .listRowBackground(Color("JHBackgroundColor3"))
                .alert("settings.notification.denied", isPresented: $promptAppSettings) {
                    Button("yes", role: .confirm) {
                        OneSignal.Notifications.requestPermission(nil, fallbackToSettings: true)
                    }
                    Button("no", role: .cancel) {}
                } message: {
                    Text("settings.notification.denied.blurb")
                }

                Section {
                    Text(verbatim: "v\(Bundle.main.appVersion) — Made with love by Armando Meziat")
                        .font(.footnote)
                        .foregroundStyle(Color("JHForegroundColor"))
                        .opacity(0.5)
                        .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
            }
            .navigationBarTitleDisplayMode(.inline)
            .formStyle(.grouped)
            .pickerStyle(.inline)
            .scrollContentBackground(.hidden)
            .tintIndicator()
            .background(Color("JHBackgroundColor2"))
            .logoNavigationBar()
            .navigationTitle("settings")
            .handleDeepLinks()
        }
        .environment(router)
    }
}

#Preview {
    SettingsView()
}
