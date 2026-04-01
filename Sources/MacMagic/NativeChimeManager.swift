import Foundation

/// Controls the system's built-in charging chime (/System/Library/CoreServices/PowerChime.app).
struct NativeChimeManager {
    private static let domain = "com.apple.PowerChime"
    private static let key    = "ChimeOnAllHardware"

    /// Returns true if the system chime is currently disabled by us.
    static var isDisabled: Bool {
        guard let prefs = UserDefaults(suiteName: domain) else { return false }
        // Key exists and is explicitly false  →  we disabled it
        return prefs.object(forKey: key) != nil && !prefs.bool(forKey: key)
    }

    /// Silence the system PowerChime.app chime.
    static func disable() {
        UserDefaults(suiteName: domain)?.set(false, forKey: key)
        UserDefaults(suiteName: domain)?.synchronize()
        killPowerChime()
    }

    /// Restore the system PowerChime.app chime.
    static func enable() {
        // Remove our override so the system default (true) takes effect again
        UserDefaults(suiteName: domain)?.removeObject(forKey: key)
        UserDefaults(suiteName: domain)?.synchronize()
        killPowerChime()
        relaunchPowerChime()
    }

    // MARK: - Helpers

    /// Kill the running PowerChime process so it picks up the new defaults on next launch.
    private static func killPowerChime() {
        shell("/usr/bin/killall", "PowerChime")
    }

    /// Ask launchd to relaunch PowerChime so it is ready for the next event.
    private static func relaunchPowerChime() {
        let plist = "/System/Library/LaunchAgents/com.apple.PowerChime.plist"
        // Unload then load to force a clean restart
        shell("/bin/launchctl", "unload", plist)
        shell("/bin/launchctl", "load",   plist)
    }

    @discardableResult
    private static func shell(_ path: String, _ args: String...) -> Int32 {
        let task = Process()
        task.launchPath = path
        task.arguments = args
        try? task.run()
        task.waitUntilExit()
        return task.terminationStatus
    }
}
