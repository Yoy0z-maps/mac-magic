import AppKit

/// 박수 감지 → 앱 활성화 → 창 배치 전체 흐름 조율
class LayoutTriggerManager: ObservableObject {

    private let clapDetector  = ClapDetector()
    private let windowPlacer  = WindowPlacer()
    private let displayLayout: DisplayLayoutManager

    @Published var profile: LayoutProfile = .load() {
        didSet {
            profile.save()
            clapDetector.updateThreshold(profile.clapThreshold)
        }
    }

    init(displayLayout: DisplayLayoutManager) {
        self.displayLayout = displayLayout

        clapDetector.threshold = profile.clapThreshold
        clapDetector.onDoubleClap = { [weak self] in
            self?.trigger()
        }
    }

    func start() {
        guard profile.clapEnabled else { return }
        clapDetector.start()
    }

    func restart() {
        clapDetector.stop()
        if profile.clapEnabled {
            clapDetector.start()
        }
    }

    // MARK: - Trigger

    func trigger() {
        print("[LayoutTrigger] 더블 박수! 앱 배치 시작...")

        // 트리거 사운드 재생 (재생 중에는 박수 감지 억제)
        if let path = profile.triggerSoundPath,
           FileManager.default.fileExists(atPath: path),
           let sound = NSSound(contentsOfFile: path, byReference: false) {
            let duration = sound.duration
            sound.play()
            clapDetector.suppressUntil(Date().addingTimeInterval(duration + 0.3))
        }

        let placements = profile.placements.filter(\.isEnabled)
        let screens    = displayLayout.screens

        // 1단계: 모든 앱 activate (로딩 시작)
        let bundleNames = placements.map(\.bundleName)
        windowPlacer.activateApps(bundleNames)

        // 2단계: 1.5초 후 창 배치
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.placeAll(placements: placements, screens: screens)
        }

        // 3단계: 0.8초 후 재배치 (macOS 자동 repositioning 방지)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) { [weak self] in
            self?.placeAll(placements: placements, screens: screens)
        }
    }

    // MARK: - Private

    private func placeAll(placements: [AppPlacement], screens: [NSScreen]) {
        for p in placements {
            let idx    = p.safeScreenIndex(screenCount: screens.count)
            let screen = screens[idx]
            let rect   = displayLayout.appleScriptRect(screen: screen, region: p.region)
            windowPlacer.place(processName: p.processName,
                               x: rect.x, y: rect.y, w: rect.w, h: rect.h)
        }
    }
}
