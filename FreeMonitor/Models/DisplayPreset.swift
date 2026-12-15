import Foundation

struct DisplayPreset: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let width: Int
    let height: Int
    let diagonalInches: Double
    let hiDPI: Bool

    static let all: [DisplayPreset] = [
        DisplayPreset(
            id: "1080p-hidpi",
            title: "1080p Full HD",
            subtitle: "1920 × 1080 (16:9)",
            width: 1920,
            height: 1080,
            diagonalInches: 24.0,
            hiDPI: true
        ),
        DisplayPreset(
            id: "1440p-hidpi",
            title: "2K QHD",
            subtitle: "2560 × 1440 (16:9)",
            width: 2560,
            height: 1440,
            diagonalInches: 27.0,
            hiDPI: true
        ),
        DisplayPreset(
            id: "1600p-hidpi",
            title: "MacBook 16:10",
            subtitle: "2560 × 1600 (16:10)",
            width: 2560,
            height: 1600,
            diagonalInches: 16.0,
            hiDPI: true
        ),
        DisplayPreset(
            id: "2160p-1x",
            title: "4K UHD (原生)",
            subtitle: "3840 × 2160 (16:9)",
            width: 3840,
            height: 2160,
            diagonalInches: 32.0,
            hiDPI: false
        ),
        DisplayPreset(
            id: "ultrawide-1440p",
            title: "21:9 超宽屏",
            subtitle: "3440 × 1440 (21:9)",
            width: 3440,
            height: 1440,
            diagonalInches: 34.0,
            hiDPI: false
        ),
        DisplayPreset(
            id: "ipad-landscape",
            title: "平板比例 4:3",
            subtitle: "1366 × 1024 (4:3)",
            width: 1366,
            height: 1024,
            diagonalInches: 12.9,
            hiDPI: true
        )
    ]

    static let supportedRefreshRates: [Double] = [60, 75, 90, 120]
}
