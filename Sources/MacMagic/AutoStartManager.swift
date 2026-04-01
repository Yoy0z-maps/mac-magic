import Foundation

/// Registers / unregisters Mac Magic as a login item using a LaunchAgent plist.
///
/// The plist is written to `~/Library/LaunchAgents/com.soundbank.macos.plist`
/// and loaded with `launchctl load` so the change takes effect immediately
/// without requiring a logout/login cycle.
///
/// The executable path is read from `Bundle.main.executablePath` so the agent
/// points to the correct binary whether running from Xcode or a built .app bundle.
struct AutoStartManager {
    static let label = "com.soundbank.macos"
    static var plistPath: String {
        "\(NSHomeDirectory())/Library/LaunchAgents/\(label).plist"
    }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistPath)
    }

    static func enable() {
        // Use the running executable path so it works both during dev and after install
        let execPath = Bundle.main.executablePath
            ?? ProcessInfo.processInfo.arguments[0]

        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" \
        "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>\(label)</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(execPath)</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <false/>
            <key>StandardOutPath</key>
            <string>\(NSHomeDirectory())/Library/Logs/SoundBank.log</string>
            <key>StandardErrorPath</key>
            <string>\(NSHomeDirectory())/Library/Logs/SoundBank.log</string>
        </dict>
        </plist>
        """

        do {
            try plist.write(toFile: plistPath, atomically: true, encoding: .utf8)
            shell("/bin/launchctl", "load", plistPath)
        } catch {
            print("AutoStart enable error: \(error)")
        }
    }

    static func disable() {
        shell("/bin/launchctl", "unload", plistPath)
        try? FileManager.default.removeItem(atPath: plistPath)
    }

    @discardableResult
    private static func shell(_ path: String, _ args: String...) -> Int32 {
        let task = Process()
        task.launchPath = path
        task.arguments = args
        task.launch()
        task.waitUntilExit()
        return task.terminationStatus
    }
}
