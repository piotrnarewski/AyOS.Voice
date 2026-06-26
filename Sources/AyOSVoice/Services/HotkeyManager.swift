import AyOSVoiceCore
import CoreGraphics
import Foundation

final class HotkeyManager {
    var onAction: ((HotkeyPressStateMachine.Action) -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var stateMachine: HotkeyPressStateMachine

    init(keyCode: UInt16, modifiers: UInt64) {
        stateMachine = HotkeyPressStateMachine(configuredKeyCode: keyCode, configuredModifiers: modifiers)
    }

    func update(keyCode: UInt16, modifiers: UInt64) {
        stateMachine = HotkeyPressStateMachine(configuredKeyCode: keyCode, configuredModifiers: modifiers)
    }

    func start() -> Bool {
        guard eventTap == nil else {
            return true
        }

        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: HotkeyManager.eventTapCallback,
            userInfo: userInfo
        ) else {
            return false
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    private func handle(event: CGEvent, type: CGEventType) -> Unmanaged<CGEvent>? {
        guard type == .keyDown || type == .keyUp else {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let modifiers = event.flags.rawValue
        let input: HotkeyPressStateMachine.Input = type == .keyDown
            ? .keyDown(keyCode: keyCode, modifiers: modifiers)
            : .keyUp(keyCode: keyCode, modifiers: modifiers)
        let action = stateMachine.handle(input)
        if action != .none {
            onAction?(action)
            return nil
        }

        return Unmanaged.passUnretained(event)
    }

    private static let eventTapCallback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let manager = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
        return manager.handle(event: event, type: type)
    }
}
