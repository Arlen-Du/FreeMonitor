import AppKit
import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
final class DisplayManager {
    var configs: [VirtualDisplayConfig]
    var preferences: AppPreferences
    var lastError: String?

    private var instances: [UUID: VirtualDisplayInstance] = [:]
    private(set) var activeDisplayIDs: [UUID: CGDirectDisplayID] = [:]

    var activeCount: Int {
        instances.count
    }

    init() {
        self.configs = ConfigStore.loadConfigs()
        self.preferences = ConfigStore.loadPreferences()

        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.teardownAll(persistDisabledState: false)
            }
        }

        if preferences.restoreOnLaunch {
            restoreEnabledDisplays()
        } else {
            for index in configs.indices {
                configs[index].isEnabled = false
            }
            persistConfigs()
        }
    }

    func isActive(_ id: UUID) -> Bool {
        instances[id] != nil
    }

    func displayID(for id: UUID) -> CGDirectDisplayID? {
        activeDisplayIDs[id]
    }

    func setEnabled(_ id: UUID, enabled: Bool) {
        guard let index = configs.firstIndex(where: { $0.id == id }) else { return }
        lastError = nil

        if enabled {
            var config = configs[index]
            config.isEnabled = true
            do {
                try startDisplay(config)
                configs[index] = config
                persistConfigs()
            } catch {
                lastError = error.localizedDescription
                configs[index].isEnabled = false
                persistConfigs()
            }
        } else {
            stopDisplay(id)
            configs[index].isEnabled = false
            persistConfigs()
        }
    }

    func toggle(_ id: UUID) {
        let currentlyActive = isActive(id)
        setEnabled(id, enabled: !currentlyActive)
    }

    func addConfig(_ config: VirtualDisplayConfig, activateImmediately: Bool = true) {
        var newConfig = config
        if newConfig.serialNum == 0 {
            newConfig.serialNum = nextSerialNumber()
        }
        newConfig.isEnabled = false
        configs.append(newConfig)
        persistConfigs()

        if activateImmediately {
            setEnabled(newConfig.id, enabled: true)
        }
    }

    func updateConfig(_ updated: VirtualDisplayConfig) {
        guard let index = configs.firstIndex(where: { $0.id == updated.id }) else { return }
        lastError = nil

        let wasActive = isActive(updated.id)
        var target = updated
        target.isEnabled = wasActive

        if wasActive {
            let canHot = instances[updated.id]?.canHotUpdate(to: target) ?? false
            do {
                if canHot, let existing = instances[updated.id] {
                    try existing.hotUpdate(to: target)
                } else {
                    // Release the old CGVirtualDisplay completely before recreating with the same serialNum
                    stopDisplay(updated.id)
                    try startDisplay(target)
                }
                configs[index] = target
                persistConfigs()
            } catch {
                lastError = error.localizedDescription
                if !isActive(updated.id) {
                    configs[index].isEnabled = false
                    persistConfigs()
                }
            }
        } else {
            configs[index] = target
            persistConfigs()
        }
    }

    func applyPreset(_ preset: DisplayPreset, to id: UUID) {
        guard var config = configs.first(where: { $0.id == id }) else { return }
        config.width = preset.width
        config.height = preset.height
        config.diagonalInches = preset.diagonalInches
        config.hiDPI = preset.hiDPI
        updateConfig(config)
    }

    func deleteConfig(_ id: UUID) {
        stopDisplay(id)
        configs.removeAll { $0.id == id }
        persistConfigs()
    }

    func disableAll() {
        teardownAll(persistDisabledState: true)
    }

    func updatePreferences(_ newPreferences: AppPreferences) {
        preferences = newPreferences
        ConfigStore.savePreferences(newPreferences)
    }

    func nextSerialNumber() -> UInt32 {
        (configs.map(\.serialNum).max() ?? 0) + 1
    }

    private func restoreEnabledDisplays() {
        for index in configs.indices where configs[index].isEnabled {
            let config = configs[index]
            do {
                try startDisplay(config)
            } catch {
                configs[index].isEnabled = false
                lastError = error.localizedDescription
            }
        }
        persistConfigs()
    }

    private func startDisplay(_ config: VirtualDisplayConfig) throws {
        stopDisplay(config.id)
        let id = config.id
        let instance = try VirtualDisplayInstance(config: config) { [weak self] in
            Task { @MainActor [weak self] in
                self?.handleSystemTermination(for: id)
            }
        }
        instances[id] = instance
        activeDisplayIDs[id] = instance.displayID
    }

    private func stopDisplay(_ id: UUID) {
        instances.removeValue(forKey: id)
        activeDisplayIDs.removeValue(forKey: id)
    }

    private func handleSystemTermination(for id: UUID) {
        instances.removeValue(forKey: id)
        activeDisplayIDs.removeValue(forKey: id)
        if let index = configs.firstIndex(where: { $0.id == id }) {
            configs[index].isEnabled = false
            persistConfigs()
        }
    }

    private func teardownAll(persistDisabledState: Bool) {
        instances.removeAll()
        activeDisplayIDs.removeAll()
        if persistDisabledState {
            for index in configs.indices {
                configs[index].isEnabled = false
            }
            persistConfigs()
        }
    }

    private func persistConfigs() {
        ConfigStore.saveConfigs(configs)
    }
}
