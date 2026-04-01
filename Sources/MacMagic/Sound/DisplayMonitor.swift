import AppKit

/// Monitors display and system sleep/wake events via NSWorkspace notifications.
class DisplayMonitor {
    var onScreenWake: (() -> Void)?
    var onScreenSleep: (() -> Void)?
    var onSystemSleep: (() -> Void)?

    func start() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self,
                       selector: #selector(screensDidWake),
                       name: NSWorkspace.screensDidWakeNotification,
                       object: nil)
        nc.addObserver(self,
                       selector: #selector(screensDidSleep),
                       name: NSWorkspace.screensDidSleepNotification,
                       object: nil)
        nc.addObserver(self,
                       selector: #selector(willSleep),
                       name: NSWorkspace.willSleepNotification,
                       object: nil)
    }

    @objc private func screensDidWake()  { onScreenWake?() }
    @objc private func screensDidSleep() { onScreenSleep?() }
    @objc private func willSleep()       { onSystemSleep?() }

    deinit {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
}
