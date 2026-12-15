# FreeMonitor

一个轻量、原生的 macOS 虚拟显示器管理工具，基于 CoreGraphics 的 `CGVirtualDisplay` 接口实现，无需外接 HDMI 欺骗器或第三方内核驱动，即可在 macOS 上创建、配置和管理多块虚拟显示器。

## 功能特性

- **多虚拟屏管理**：支持同时创建和挂载多块虚拟显示器，独立开关、实时查看系统分配的 `CGDirectDisplayID`，并支持一键全部关闭。
- **开箱即用的快捷预设**：内置 6 种常见分辨率与比例预设，支持在主窗口或编辑页一键切换。
- **高度自定义参数**：
  - 自定义分辨率（宽度 `640–7680 px`，高度 `480–4320 px`）
  - 刷新率可选：`60 Hz` / `75 Hz` / `90 Hz` / `120 Hz`
  - **HiDPI（Retina 2x 缩放）**开关，自动注册逻辑分辨率与 2x 物理渲染像素
  - 屏幕旋转角度：`0°` / `90°` / `180°` / `270°`
  - 模拟物理尺寸（`5–100` 英寸），自动换算物理毫米尺寸以获得合理的系统 PPI 与缩放比例
- **参数热更新**：在兼容条件下（名称、序列号、物理尺寸与最大像素上限不变）修改分辨率、刷新率、HiDPI 或旋转角度时直接热更新，无需重新插拔虚拟屏。
- **主窗口 + 菜单栏双形态**：
  - 打开主窗口时显示在 Dock 中，提供完整的配置、预设切换与偏好设置界面；
  - 关闭主窗口后自动转为菜单栏常驻模式（`.accessory`），保持虚拟屏在后台运行，可随时通过菜单栏弹窗快速启停虚拟屏或跳转至 macOS 系统显示器设置。
- **持久化与自启**：
  - 自动保存虚拟屏配置与偏好设置；
  - 支持启动时自动恢复上次开启的虚拟屏；
  - 支持通过 `SMAppService` 配置登录 macOS 时开机自启；
  - 退出应用时自动安全卸载所有虚拟显示器。

## 适用场景

- **无头 Mac（Mac mini / Mac Studio）远程桌面**：配合屏幕共享、VNC、Parsec、Sunshine/Moonlight、RustDesk 等工具使用，无需物理显卡欺骗器即可获得高分辨率 HiDPI 画面。
- **多屏扩展与串流**：为 iPad、平板或副机提供独立比例（如 4:3、16:10、21:9）的扩展虚拟屏。
- **录屏与演示**：创建固定分辨率（如 1080p / 2K HiDPI）的干净屏幕专门用于演示或录制。

## 内置预设

| 预设名称 | 分辨率 | 宽高比 | 模拟尺寸 | HiDPI |
| --- | --- | --- | --- | --- |
| 1080p Full HD | 1920 × 1080 | 16:9 | 24" | 开启 |
| 2K QHD | 2560 × 1440 | 16:9 | 27" | 开启 |
| MacBook 16:10 | 2560 × 1600 | 16:10 | 16" | 开启 |
| 4K UHD (原生) | 3840 × 2160 | 16:9 | 32" | 关闭 |
| 21:9 超宽屏 | 3440 × 1440 | 21:9 | 34" | 关闭 |
| 平板比例 4:3 | 1366 × 1024 | 4:3 | 12.9" | 开启 |

## 系统要求

- **芯片架构**：Apple Silicon（M 系列芯片）
- **操作系统**：macOS 15.0 (Sequoia) 及以上
- **构建环境**（仅源码编译需要）：Xcode 16+（Swift 6.0）

## 安装与构建

### 方式一：直接安装

从 [Releases](https://github.com/Arlen-Du/FreeMonitor/releases) 下载最新的 `.dmg` 安装包，将 `FreeMonitor.app` 拖入「应用程序」文件夹即可使用。

> **提示**：由于应用未经过 Apple 公证（Notarization），首次打开若提示「无法验证开发者」，请前往 **系统设置 → 隐私与安全性** 中选择「仍要打开」，或在终端执行：
>
> ```bash
> xattr -cr /Applications/FreeMonitor.app
> ```

### 方式二：从源码构建

```bash
git clone https://github.com/Arlen-Du/FreeMonitor.git
cd FreeMonitor
```

使用 Xcode 打开 `FreeMonitor.xcodeproj` 直接运行，或通过命令行构建：

```bash
xcodebuild -project FreeMonitor.xcodeproj \
  -scheme FreeMonitor \
  -configuration Release \
  build
```

## 项目结构

```text
FreeMonitor/
├── FreeMonitor.xcodeproj        # Xcode 工程配置
└── FreeMonitor/
    ├── App/
    │   ├── FreeMonitorApp.swift # 应用入口、主窗口与 MenuBarExtra 定义
    │   └── Info.plist
    ├── Bridge/
    │   ├── CGVirtualDisplay.h   # CoreGraphics 私有 CGVirtualDisplay API 桥接声明
    │   └── FreeMonitor-Bridging-Header.h
    ├── Core/
    │   ├── DisplayManager.swift         # 虚拟显示器生命周期与状态管理
    │   ├── VirtualDisplayInstance.swift # CGVirtualDisplay 实例封装与热更新逻辑
    │   └── ConfigStore.swift            # UserDefaults 持久化与开机自启管理
    ├── Models/
    │   ├── VirtualDisplayConfig.swift   # 虚拟显示器配置模型与物理尺寸换算
    │   └── DisplayPreset.swift          # 内置分辨率预设与支持刷新率
    ├── Views/
    │   ├── MainWindowView.swift         # 主窗口与动态 Dock 显示策略
    │   ├── MenuBarView.swift            # 菜单栏快捷控制弹窗
    │   ├── DisplayEditorView.swift      # 新建 / 编辑虚拟屏表单
    │   └── SettingsView.swift           # 偏好设置界面
    ├── Assets.xcassets
    └── FreeMonitor.entitlements
```

## 注意事项

- 本项目调用了 macOS CoreGraphics 的私有 API（`CGVirtualDisplay`），因此关闭了 App Sandbox（`com.apple.security.app-sandbox = false`），无法上架 Mac App Store，且未来 macOS 大版本更新可能存在接口变动风险。
- 当应用完全退出后，所有通过 FreeMonitor 创建的虚拟显示器都会随之断开，不会在系统中留下残留设备。
