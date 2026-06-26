import Foundation

public protocol AutomaticTerminationManaging {
    func disableAutomaticTermination(_ reason: String)
}

extension ProcessInfo: AutomaticTerminationManaging {}

public struct AppLifetimeController {
    public static let menuBarLifetimeReason = "AyOS Voice runs from the menu bar"

    private let automaticTerminationManager: AutomaticTerminationManaging

    public init(automaticTerminationManager: AutomaticTerminationManaging = ProcessInfo.processInfo) {
        self.automaticTerminationManager = automaticTerminationManager
    }

    public func keepMenuBarAppRunning() {
        automaticTerminationManager.disableAutomaticTermination(Self.menuBarLifetimeReason)
    }
}
