import CoreGraphics
import Foundation

enum DisplayRotation: UInt32, CaseIterable, Codable, Identifiable, Sendable {
    case deg0 = 0
    case deg90 = 90
    case deg180 = 180
    case deg270 = 270

    var id: UInt32 { rawValue }

    var label: String {
        switch self {
        case .deg0: return "0°（默认）"
        case .deg90: return "90°"
        case .deg180: return "180°"
        case .deg270: return "270°"
        }
    }
}

struct VirtualDisplayConfig: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var name: String
    /// Logical width in points (when hiDPI is true, backing pixels = width * 2)
    var width: Int
    /// Logical height in points (when hiDPI is true, backing pixels = height * 2)
    var height: Int
    var refreshRate: Double
    var hiDPI: Bool
    /// Physical diagonal size in inches (used to compute physical size in mm for proper PPI)
    var diagonalInches: Double
    var rotation: DisplayRotation
    var serialNum: UInt32
    var isEnabled: Bool

    init(
        id: UUID = UUID(),
        name: String = "FreeMonitor Display",
        width: Int = 1920,
        height: Int = 1080,
        refreshRate: Double = 60,
        hiDPI: Bool = true,
        diagonalInches: Double = 24.0,
        rotation: DisplayRotation = .deg0,
        serialNum: UInt32 = 1,
        isEnabled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
        self.refreshRate = refreshRate
        self.hiDPI = hiDPI
        self.diagonalInches = diagonalInches
        self.rotation = rotation
        self.serialNum = serialNum
        self.isEnabled = isEnabled
    }

    var maxPixelsWide: UInt32 {
        UInt32(hiDPI ? width * 2 : width)
    }

    var maxPixelsHigh: UInt32 {
        UInt32(hiDPI ? height * 2 : height)
    }

    /// Computes physical dimensions in millimeters from diagonal inches and aspect ratio.
    var sizeInMillimeters: CGSize {
        let w = Double(max(width, 1))
        let h = Double(max(height, 1))
        let diagonalPixels = hypot(w, h)
        let diagonalMm = max(diagonalInches, 5.0) * 25.4
        return CGSize(
            width: diagonalMm * (w / diagonalPixels),
            height: diagonalMm * (h / diagonalPixels)
        )
    }

    var resolutionSummary: String {
        let dpiText = hiDPI ? "HiDPI" : "1x"
        let hzText = refreshRate.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(refreshRate))Hz"
            : String(format: "%.1fHz", refreshRate)
        return "\(width) × \(height) · \(hzText) · \(dpiText)"
    }
}
