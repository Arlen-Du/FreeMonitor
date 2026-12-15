import AppKit
import SwiftUI

struct MainWindowView: View {
    @Bindable var manager: DisplayManager
    @State private var isPresentingCreator = false
    @State private var editingConfig: VirtualDisplayConfig?
    @State private var isPresentingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            toolbarHeader

            if let error = manager.lastError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.callout)
                    Spacer()
                    Button("关闭") {
                        manager.lastError = nil
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.orange.opacity(0.12))
            }

            Divider()

            if manager.configs.isEmpty {
                ContentUnavailableView {
                    Label("暂无虚拟显示器", systemImage: "display")
                } description: {
                    Text("点击右上角“新建虚拟屏”创建一块 macOS 虚拟显示器。")
                } actions: {
                    Button("新建虚拟屏") {
                        isPresentingCreator = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(manager.configs) { config in
                            MainDisplayCard(
                                config: config,
                                isActive: manager.isActive(config.id),
                                displayID: manager.displayID(for: config.id),
                                onToggle: { enabled in
                                    manager.setEnabled(config.id, enabled: enabled)
                                },
                                onSelectPreset: { preset in
                                    manager.applyPreset(preset, to: config.id)
                                },
                                onEdit: {
                                    editingConfig = config
                                },
                                onDelete: {
                                    manager.deleteConfig(config.id)
                                }
                            )
                        }
                    }
                    .padding(16)
                }
            }

            Divider()

            bottomBar
        }
        .frame(minWidth: 520, minHeight: 400)
        .background(MainWindowDockPolicyBridge())
        .sheet(isPresented: $isPresentingCreator) {
            DisplayEditorView(manager: manager, editingID: nil)
        }
        .sheet(item: $editingConfig) { config in
            DisplayEditorView(manager: manager, editingID: config.id)
        }
        .sheet(isPresented: $isPresentingSettings) {
            VStack(spacing: 0) {
                SettingsView(manager: manager)
                Divider()
                HStack {
                    Spacer()
                    Button("完成") {
                        isPresentingSettings = false
                    }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                }
                .padding(12)
            }
        }
    }

    private var toolbarHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("FreeMonitor 虚拟显示器")
                    .font(.title3.weight(.semibold))
                Text(manager.activeCount > 0 ? "当前已挂载 \(manager.activeCount) 块虚拟屏" : "当前未启用虚拟屏")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isPresentingCreator = true
            } label: {
                Label("新建虚拟屏", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var bottomBar: some View {
        HStack {
            Button {
                if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Label("打开系统显示器设置", systemImage: "slider.horizontal.3")
            }
            .buttonStyle(.link)

            Spacer()

            if manager.activeCount > 0 {
                Button("全部关闭") {
                    manager.disableAll()
                }
                .buttonStyle(.bordered)
            }

            Button {
                isPresentingSettings = true
            } label: {
                Label("偏好设置", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

private struct MainDisplayCard: View {
    let config: VirtualDisplayConfig
    let isActive: Bool
    let displayID: CGDirectDisplayID?
    let onToggle: (Bool) -> Void
    let onSelectPreset: (DisplayPreset) -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: isActive ? "display" : "display.trianglebadge.exclamationmark")
                    .font(.title2)
                    .foregroundStyle(isActive ? Color.accentColor : Color.secondary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(config.name)
                            .font(.headline)
                        if let displayID {
                            Text("ID: \(displayID)")
                                .font(.caption2.monospaced())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.green.opacity(0.15), in: Capsule())
                                .foregroundStyle(.green)
                        } else {
                            Text("未挂载")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.secondary.opacity(0.12), in: Capsule())
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text("\(config.resolutionSummary) · \(String(format: "%.0f\"", config.diagonalInches)) · 旋转 \(config.rotation.rawValue)°")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle("", isOn: Binding(
                    get: { isActive },
                    set: { onToggle($0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
            }

            Divider()

            HStack(spacing: 12) {
                Menu {
                    ForEach(DisplayPreset.all) { preset in
                        let matched = config.width == preset.width && config.height == preset.height && config.hiDPI == preset.hiDPI
                        Button {
                            onSelectPreset(preset)
                        } label: {
                            if matched {
                                Label("\(preset.title) (\(preset.width)×\(preset.height)\(preset.hiDPI ? " HiDPI" : ""))", systemImage: "checkmark")
                            } else {
                                Text("\(preset.title) (\(preset.width)×\(preset.height)\(preset.hiDPI ? " HiDPI" : ""))")
                            }
                        }
                    }
                } label: {
                    Label("切换预设", systemImage: "aspectratio")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                Button("编辑参数", action: onEdit)
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("删除此虚拟屏")
            }
        }
        .padding(14)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Shows the app in the Dock while the main window is open, and switches to menu-bar-only
/// (`.accessory`) as soon as the main window is closed.
private struct MainWindowDockPolicyBridge: NSViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                context.coordinator.attach(to: window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let window = nsView.window {
            context.coordinator.attach(to: window)
        }
    }

    @MainActor
    final class Coordinator {
        private weak var observedWindow: NSWindow?
        nonisolated(unsafe) private var closeObserver: NSObjectProtocol?

        func attach(to window: NSWindow) {
            if NSApp.activationPolicy() != .regular {
                NSApp.setActivationPolicy(.regular)
            }

            guard observedWindow !== window else { return }
            if let closeObserver {
                NotificationCenter.default.removeObserver(closeObserver)
            }
            observedWindow = window
            closeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { _ in
                MainActor.assumeIsolated {
                    NSApp.setActivationPolicy(.accessory)
                }
            }
        }

        deinit {
            if let closeObserver {
                NotificationCenter.default.removeObserver(closeObserver)
            }
        }
    }
}
