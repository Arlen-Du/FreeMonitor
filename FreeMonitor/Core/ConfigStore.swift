import Foundation
import ServiceManagement

struct AppPreferences: Codable, Equatable, Sendable {
    var restoreOnLaunch: Bool = true
}

enum ConfigStore {
    private static let configsKey = "vMonitor.savedConfigs.v1"
    private static let preferencesKey = "vMonitor.preferences.v1"

    static func loadConfigs() -> [VirtualDisplayConfig] {
        guard let data = UserDefaults.standard.data(forKey: configsKey),
              let decoded = try? JSONDecoder().decode([VirtualDisplayConfig].self, from: data),
              !decoded.isEmpty else {
            return [
                VirtualDisplayConfig(
                    name: "FreeMonitor 1080p",
                    width: 1920,
                    height: 1080,
                    refreshRate: 60,
                    hiDPI: true,
                    diagonalInches: 24.0,
                    serialNum: 1,
                    isEnabled: false
                )
            ]
        }
        return decoded
    }

    static func saveConfigs(_ configs: [VirtualDisplayConfig]) {
        guard let data = try? JSONEncoder().encode(configs) else { return }
        UserDefaults.standard.set(data, forKey: configsKey)
    }

    static func loadPreferences() -> AppPreferences {
        guard let data = UserDefaults.standard.data(forKey: preferencesKey),
              let decoded = try? JSONDecoder().decode(AppPreferences.self, from: data) else {
            return AppPreferences()
        }
        return decoded
    }

    static func savePreferences(_ preferences: AppPreferences) {
        guard let data = try? JSONEncoder().encode(preferences) else { return }
        UserDefaults.standard.set(data, forKey: preferencesKey)
    }

    static var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func setLaunchAtLogin(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
