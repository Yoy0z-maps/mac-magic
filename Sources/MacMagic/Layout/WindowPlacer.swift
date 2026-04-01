import AppKit

/// NSAppleScript를 통해 앱 활성화 및 창 배치를 수행합니다.
class WindowPlacer {

    // MARK: - Activate apps

    /// 여러 앱을 한 번에 activate (로딩 시작)
    func activateApps(_ bundleNames: [String]) {
        let lines = bundleNames.map { "tell application \"\($0)\" to activate" }.joined(separator: "\n")
        run(lines)
    }

    // MARK: - Place window

    /// 특정 프로세스의 front window를 지정 좌표/크기로 이동
    func place(processName: String, x: Int, y: Int, w: Int, h: Int) {
        let script = """
        tell application "System Events"
            tell process "\(processName)"
                if (count of windows) > 0 then
                    set frontWindow to front window
                    set position of frontWindow to {\(x), \(y)}
                    set size of frontWindow to {\(w), \(h)}
                end if
            end tell
        end tell
        """
        run(script)
    }

    // MARK: - Private

    private func run(_ source: String) {
        guard let script = NSAppleScript(source: source) else { return }
        var error: NSDictionary?
        script.executeAndReturnError(&error)
        if let err = error {
            let msg = err["NSAppleScriptErrorMessage"] as? String ?? "\(err)"
            print("[WindowPlacer] AppleScript 오류: \(msg)")
        }
    }
}
