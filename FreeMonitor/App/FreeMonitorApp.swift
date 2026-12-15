import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct FreeMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var displayManager = DisplayManager()

    var body: some Scene {
        Window("FreeMonitor", id: "main") {
            MainWindowView(manager: displayManager)
        }
        .defaultSize(width: 560, height: 460)
        .defaultPosition(.center)

        MenuBarExtra {
            MenuBarView(manager: displayManager)
        } label: {
            Label {
                Text("FreeMonitor")
            } icon: {
                Image(systemName: displayManager.activeCount > 0 ? "display.2" : "display")
            }
        }
        .menuBarExtraStyle(.window)
    }
}
