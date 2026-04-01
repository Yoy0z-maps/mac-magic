import AppKit
import Combine

/// NSScreen 실시간 감지 + NSScreen → AppleScript 좌표 변환
class DisplayLayoutManager: ObservableObject {

    @Published var screens: [NSScreen] = NSScreen.screens

    func startMonitoring() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.screens = NSScreen.screens
            print("[DisplayLayoutManager] 디스플레이 변경: \(NSScreen.screens.count)개")
        }
    }

    // MARK: - Coordinate conversion

    /// NSScreen.frame(Cocoa 좌표) → AppleScript 좌표로 화면의 top-left 반환
    ///
    /// Cocoa: Y=0 이 주 화면 하단, 위로 증가
    /// AppleScript: Y=0 이 주 화면 상단, 아래로 증가
    func appleScriptOrigin(for screen: NSScreen) -> (x: Int, y: Int) {
        let mainH = NSScreen.screens.first?.frame.height ?? 0
        let x = Int(screen.frame.origin.x)
        let y = Int(mainH - screen.frame.origin.y - screen.frame.height)
        return (x, y)
    }

    /// 특정 화면의 특정 영역에 해당하는 AppleScript 배치 좌표 반환
    func appleScriptRect(screen: NSScreen, region: PlacementRegion) -> (x: Int, y: Int, w: Int, h: Int) {
        let origin = appleScriptOrigin(for: screen)
        let W = Int(screen.frame.width)
        let H = Int(screen.frame.height)

        // 주 화면에만 메뉴바 보정 (25pt)
        let isMain = (screen.frame.origin == .zero)
        let menuBar = isMain ? 25 : 0
        let topY    = origin.y + menuBar
        let usableH = H - menuBar

        switch region {
        case .leftHalf:   return (origin.x,           topY,                W / 2, usableH)
        case .rightHalf:  return (origin.x + W / 2,   topY,                W / 2, usableH)
        case .topHalf:    return (origin.x,           topY,                W,     usableH / 2)
        case .bottomHalf: return (origin.x,           topY + usableH / 2,  W,     usableH / 2)
        case .fullScreen: return (origin.x,           topY,                W,     usableH)
        }
    }

    // MARK: - Display name

    func screenName(_ screen: NSScreen, index: Int) -> String {
        let name = screen.localizedName
        return index == 0 ? "\(name) (주 디스플레이)" : name
    }
}
