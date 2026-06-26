import AppKit

@MainActor
final class StatusBarController: NSObject {
    enum Status {
        case idle
        case loadingModel
        case recording
        case transcribing
        case error
    }

    private let statusItem: NSStatusItem
    var onSettingsRequested: (() -> Void)?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        configureButton()
        configureMenu()
        setStatus(.idle)
    }

    func setStatus(_ status: Status) {
        guard let button = statusItem.button else {
            return
        }

        button.image = NSImage(systemSymbolName: symbolName(for: status), accessibilityDescription: accessibilityDescription(for: status))
        button.image?.isTemplate = status != .recording && status != .error
        button.toolTip = accessibilityDescription(for: status)
        button.wantsLayer = true
        button.layer?.cornerRadius = 4
        button.layer?.backgroundColor = backgroundColor(for: status)
    }

    private func configureButton() {
        guard let button = statusItem.button else {
            return
        }
        button.wantsLayer = true
    }

    private func configureMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "AyOS Voice", action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    @objc private func openSettings() {
        onSettingsRequested?()
    }

    private func symbolName(for status: Status) -> String {
        switch status {
        case .idle:
            return "waveform"
        case .loadingModel:
            return "arrow.down.circle"
        case .recording:
            return "waveform"
        case .transcribing:
            return "text.bubble"
        case .error:
            return "exclamationmark.triangle"
        }
    }

    private func accessibilityDescription(for status: Status) -> String {
        switch status {
        case .idle:
            return "AyOS Voice idle"
        case .loadingModel:
            return "AyOS Voice loading model"
        case .recording:
            return "AyOS Voice recording"
        case .transcribing:
            return "AyOS Voice transcribing"
        case .error:
            return "AyOS Voice error"
        }
    }

    private func backgroundColor(for status: Status) -> CGColor? {
        switch status {
        case .recording:
            return NSColor.systemRed.withAlphaComponent(0.85).cgColor
        case .error:
            return NSColor.systemOrange.withAlphaComponent(0.85).cgColor
        case .idle, .loadingModel, .transcribing:
            return nil
        }
    }
}
