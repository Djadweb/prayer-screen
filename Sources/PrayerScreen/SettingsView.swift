import SwiftUI
import AppKit

final class SettingsUIState: ObservableObject {
    @Published var loginError: String?
}

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject private var location = LocationService.shared
    @StateObject private var uiState = SettingsUIState()

    var body: some View {
        Form {
            Section("Location") {
                Picker("Source", selection: $settings.locationMode) {
                    Text("Automatic").tag(LocationMode.automatic)
                    Text("Manual city").tag(LocationMode.manual)
                }
                .pickerStyle(.segmented)

                if settings.locationMode == .automatic {
                    HStack(alignment: .top) {
                        Text(location.statusText)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        if !location.isAuthorized {
                            Button("Allow access") { location.request() }
                        }
                    }
                    if location.isAuthorized && settings.automaticLocation == nil {
                        Text("Waiting for a location fix…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Picker("City", selection: $settings.manualCityID) {
                        ForEach(City.all) { city in
                            Text("\(city.name), \(city.country)").tag(city.id)
                        }
                        Text("Custom coordinates…").tag(City.customID)
                    }
                    if settings.manualCityID == City.customID {
                        HStack {
                            TextField("Latitude", value: $settings.customLatitude, format: .number)
                            TextField("Longitude", value: $settings.customLongitude, format: .number)
                        }
                    }
                }
            }

            Section("Prayer times") {
                Picker("Calculation method", selection: $settings.method) {
                    ForEach(CalculationMethod.allCases) { method in
                        Text(method.displayName).tag(method)
                    }
                }
                Text("Times are computed offline on this Mac. Asr uses the standard (Shafi'i) shadow length.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("General") {
                Toggle("Launch at login", isOn: $settings.launchAtLogin)
                    .onChange(of: settings.launchAtLogin) { _, enabled in
                        do {
                            try LaunchAtLogin.set(enabled: enabled)
                            uiState.loginError = nil
                        } catch {
                            uiState.loginError = "Could not update login item: \(error.localizedDescription)"
                            settings.launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    }
                if let loginError = uiState.loginError {
                    Text(loginError)
                        .font(.caption)
                        .foregroundStyle(.red)
                } else {
                    Text("Login item: \(LaunchAtLogin.statusDescription)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("PrayerScreen 1.0.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 540)
        .onAppear {
            settings.launchAtLogin = LaunchAtLogin.isEnabled
        }
    }
}

final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        if window == nil {
            let controller = NSHostingController(rootView: SettingsView().environmentObject(SettingsStore.shared))
            let window = NSWindow(contentViewController: controller)
            window.title = "PrayerScreen Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        window?.makeKeyAndOrderFront(nil)
    }
}
