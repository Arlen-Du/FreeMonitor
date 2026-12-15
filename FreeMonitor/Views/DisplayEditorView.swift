import SwiftUI

struct DisplayEditorView: View {
    @Bindable var manager: DisplayManager
    let editingID: UUID?
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = "FreeMonitor Display"
    @State private var width: Int = 1920
    @State private var height: Int = 1080
    @State private var refreshRate: Double = 60
    @State private var hiDPI: Bool = true
    @State private var diagonalInches: Double = 24.0
    @State private var rotation: DisplayRotation = .deg0
    @State private var serialNum: UInt32 = 1
    @State private var activateImmediately: Bool = true
    @State private var loaded = false

    private var isEditing: Bool { editingID != nil }

    var body: some View {
        Form {
            Section("快捷预设") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 8) {
                    ForEach(DisplayPreset.all) { preset in
                        let selected = isPresetSelected(preset)
                        Button {
                            applyPreset(preset)
                        } label: {
                            HStack(alignment: .top, spacing: 6) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.title)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(selected ? Color.accentColor : Color.primary)
                                    Text(preset.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selected ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(selected ? Color.accentColor : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("显示参数") {
                TextField("名称", text: $name)

                HStack {
                    TextField("宽度", value: $width, format: .number)
                        .textFieldStyle(.roundedBorder)
                    Text("×")
                        .foregroundStyle(.secondary)
                    TextField("高度", value: $height, format: .number)
                        .textFieldStyle(.roundedBorder)
                    Text("px")
                        .foregroundStyle(.secondary)
                }

                Picker("刷新率", selection: $refreshRate) {
                    ForEach(DisplayPreset.supportedRefreshRates, id: \.self) { rate in
                        Text("\(Int(rate)) Hz").tag(rate)
                    }
                }

                Toggle("启用 HiDPI（Retina 2x 缩放）", isOn: $hiDPI)

                if hiDPI {
                    Text("物理渲染像素：\(max(width, 640) * 2) × \(max(height, 480) * 2)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Picker("旋转角度", selection: $rotation) {
                    ForEach(DisplayRotation.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }

                HStack {
                    Text("模拟物理尺寸")
                    Spacer()
                    TextField("英寸", value: $diagonalInches, format: .number.precision(.fractionLength(0...1)))
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 72)
                    Text("英寸")
                        .foregroundStyle(.secondary)
                }

                if !isEditing {
                    Toggle("创建后立即启用", isOn: $activateImmediately)
                }
            }

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(isEditing ? "保存" : "创建") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || width < 640 || height < 480)
            }
            .padding(.top, 4)
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 500)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let editingID, let existing = manager.configs.first(where: { $0.id == editingID }) {
                name = existing.name
                width = existing.width
                height = existing.height
                refreshRate = existing.refreshRate
                hiDPI = existing.hiDPI
                diagonalInches = existing.diagonalInches
                rotation = existing.rotation
                serialNum = existing.serialNum
            } else {
                let next = manager.nextSerialNumber()
                serialNum = next
                name = "FreeMonitor \(next)"
            }
        }
    }

    private func isPresetSelected(_ preset: DisplayPreset) -> Bool {
        width == preset.width && height == preset.height && hiDPI == preset.hiDPI
    }

    private func applyPreset(_ preset: DisplayPreset) {
        width = preset.width
        height = preset.height
        diagonalInches = preset.diagonalInches
        hiDPI = preset.hiDPI
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let clampedWidth = min(max(width, 640), 7680)
        let clampedHeight = min(max(height, 480), 4320)
        let clampedInches = min(max(diagonalInches, 5.0), 100.0)

        if let editingID {
            let updated = VirtualDisplayConfig(
                id: editingID,
                name: trimmedName,
                width: clampedWidth,
                height: clampedHeight,
                refreshRate: refreshRate,
                hiDPI: hiDPI,
                diagonalInches: clampedInches,
                rotation: rotation,
                serialNum: serialNum,
                isEnabled: manager.isActive(editingID)
            )
            manager.updateConfig(updated)
        } else {
            let created = VirtualDisplayConfig(
                name: trimmedName,
                width: clampedWidth,
                height: clampedHeight,
                refreshRate: refreshRate,
                hiDPI: hiDPI,
                diagonalInches: clampedInches,
                rotation: rotation,
                serialNum: serialNum,
                isEnabled: false
            )
            manager.addConfig(created, activateImmediately: activateImmediately)
        }
        dismiss()
    }
}
