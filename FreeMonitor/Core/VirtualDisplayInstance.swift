import CoreGraphics
import Foundation

enum VirtualDisplayError: LocalizedError {
    case creationFailed
    case applySettingsFailed

    var errorDescription: String? {
        switch self {
        case .creationFailed:
            return "无法创建虚拟显示器，请检查分辨率设置是否超出系统限制。"
        case .applySettingsFailed:
            return "虚拟显示器已创建，但应用分辨率或刷新率配置失败。"
        }
    }
}

final class VirtualDisplayInstance {
    private let display: CGVirtualDisplay
    private let queue: DispatchQueue
    private(set) var appliedConfig: VirtualDisplayConfig

    var displayID: CGDirectDisplayID {
        display.displayID
    }

    init(config: VirtualDisplayConfig, onTerminated: @escaping @Sendable () -> Void) throws {
        let queue = DispatchQueue(label: "com.vmonitor.display.\(config.id.uuidString)")
        self.queue = queue

        let descriptor = CGVirtualDisplayDescriptor()
        descriptor.queue = queue
        descriptor.name = config.name
        descriptor.maxPixelsWide = config.maxPixelsWide
        descriptor.maxPixelsHigh = config.maxPixelsHigh
        descriptor.sizeInMillimeters = config.sizeInMillimeters
        descriptor.serialNum = config.serialNum
        // Generic virtual display vendor/product identifiers
        descriptor.vendorID = 0x1E6D
        descriptor.productID = 0x5B11
        // Display P3 / Rec.709-compatible chromaticity primaries
        descriptor.redPrimary = CGPoint(x: 0.680, y: 0.320)
        descriptor.greenPrimary = CGPoint(x: 0.265, y: 0.690)
        descriptor.bluePrimary = CGPoint(x: 0.150, y: 0.060)
        descriptor.whitePoint = CGPoint(x: 0.3127, y: 0.3290)
        descriptor.terminationHandler = { _, _ in
            onTerminated()
        }

        guard let display = CGVirtualDisplay(descriptor: descriptor) else {
            throw VirtualDisplayError.creationFailed
        }

        self.display = display
        self.appliedConfig = config

        let settings = Self.makeSettings(for: config)
        guard display.apply(settings) else {
            throw VirtualDisplayError.applySettingsFailed
        }
    }

    /// Returns true if the new config can be applied via `applySettings:` without recreating the display.
    func canHotUpdate(to newConfig: VirtualDisplayConfig) -> Bool {
        newConfig.name == appliedConfig.name &&
        newConfig.serialNum == appliedConfig.serialNum &&
        newConfig.diagonalInches == appliedConfig.diagonalInches &&
        newConfig.maxPixelsWide <= appliedConfig.maxPixelsWide &&
        newConfig.maxPixelsHigh <= appliedConfig.maxPixelsHigh
    }

    func hotUpdate(to newConfig: VirtualDisplayConfig) throws {
        let settings = Self.makeSettings(for: newConfig)
        guard display.apply(settings) else {
            throw VirtualDisplayError.applySettingsFailed
        }
        appliedConfig = newConfig
    }

    private static func makeSettings(for config: VirtualDisplayConfig) -> CGVirtualDisplaySettings {
        let settings = CGVirtualDisplaySettings()
        settings.hiDPI = config.hiDPI ? 1 : 0
        settings.rotation = config.rotation.rawValue

        var modes: [CGVirtualDisplayMode] = []
        let targetWidth = UInt(max(config.width, 640))
        let targetHeight = UInt(max(config.height, 480))
        let rate = CGFloat(config.refreshRate)

        if config.hiDPI {
            // Register logical resolution and 2x backing resolution for Retina HiDPI
            modes.append(CGVirtualDisplayMode(width: targetWidth, height: targetHeight, refreshRate: rate))
            modes.append(CGVirtualDisplayMode(width: targetWidth * 2, height: targetHeight * 2, refreshRate: rate))
        } else {
            modes.append(CGVirtualDisplayMode(width: targetWidth, height: targetHeight, refreshRate: rate))
        }

        settings.modes = modes
        return settings
    }
}
