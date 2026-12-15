import SwiftUI

struct SettingsView: View {
    @Bindable var manager: DisplayManager
    @State private var launchAtLogin: Bool = ConfigStore.isLaunchAtLoginEnabled
    @State private var loginItemError: String?

    var body: some View {
        Form {
            Section("启动行为") {
                Toggle("启动时自动恢复上次开启的虚拟屏", isOn: Binding(
                    get: { manager.preferences.restoreOnLaunch },
                    set: { newValue in
                        var prefs = manager.preferences
                        prefs.restoreOnLaunch = newValue
                        manager.updatePreferences(prefs)
                    }
                ))

                Toggle("登录 macOS 时自动启动 FreeMonitor", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        do {
                            try ConfigStore.setLaunchAtLogin(newValue)
                            loginItemError = nil
                        } catch {
                            loginItemError = "设置开机自启失败：\(error.localizedDescription)"
                            launchAtLogin = ConfigStore.isLaunchAtLoginEnabled
                        }
                    }

                if let loginItemError {
                    Text(loginItemError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("关于") {
                LabeledContent("应用名称", value: "FreeMonitor")
                LabeledContent("版本", value: "1.0.0")
                LabeledContent("架构", value: "Apple Silicon (CGVirtualDisplay)")
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 240)
    }
}
