import AppKit

/// Application delegate — owns every subsystem and wires them together.
///
/// Dependency graph (all strong references unless noted):
/// ```
/// AppDelegate
///   ├── SoundManager          (shared by StatusBarManager + all monitors)
///   ├── DisplayLayoutManager  (shared by StatusBarManager + LayoutTriggerManager)
///   ├── StatusBarManager      ──weak──> LayoutTriggerManager
///   ├── PowerMonitor
///   ├── DeviceMonitor
///   ├── DisplayMonitor
///   └── LayoutTriggerManager
/// ```
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarManager: StatusBarManager!
    private let soundManager   = SoundManager()
    private let displayLayout  = DisplayLayoutManager()
    private var powerMonitor:  PowerMonitor!
    private var deviceMonitor: DeviceMonitor!
    private var displayMonitor: DisplayMonitor!
    private var layoutTrigger: LayoutTriggerManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // ── Display layout (real-time screen monitoring) ──────────────────
        displayLayout.startMonitoring()

        // ── Status bar ────────────────────────────────────────────────────
        statusBarManager = StatusBarManager(
            soundManager: soundManager,
            displayLayout: displayLayout
        )
        // ── SoundBank: Power + Battery ────────────────────────────────────
        powerMonitor = PowerMonitor()
        powerMonitor.onChargerConnected    = { [weak self] in self?.play(.chargerConnected) }
        powerMonitor.onChargerDisconnected = { [weak self] in self?.play(.chargerDisconnected) }
        powerMonitor.onBatteryLow20        = { [weak self] in self?.play(.batteryLow20) }
        powerMonitor.onBatteryLow10        = { [weak self] in self?.play(.batteryLow10) }
        powerMonitor.onBatteryFull         = { [weak self] in self?.play(.batteryFull) }
        powerMonitor.start()

        // ── SoundBank: Thunderbolt / USB devices ──────────────────────────
        deviceMonitor = DeviceMonitor()
        deviceMonitor.onDeviceConnected    = { [weak self] in self?.play(.deviceConnected) }
        deviceMonitor.onDeviceDisconnected = { [weak self] in self?.play(.deviceDisconnected) }
        deviceMonitor.start()

        // ── SoundBank: Display / system sleep-wake ────────────────────────
        displayMonitor = DisplayMonitor()
        displayMonitor.onScreenWake  = { [weak self] in self?.play(.screenWake) }
        displayMonitor.onScreenSleep = { [weak self] in self?.play(.screenSleep) }
        displayMonitor.onSystemSleep = { [weak self] in self?.play(.systemSleep) }
        displayMonitor.start()

        // ── Layout trigger (clap detection) ──────────────────────────────
        layoutTrigger = LayoutTriggerManager(displayLayout: displayLayout)
        layoutTrigger.start()

        // layoutTrigger 생성 후 statusBarManager에 주입
        statusBarManager.layoutTrigger = layoutTrigger
    }

    private func play(_ event: SoundEvent) {
        soundManager.playSound(for: event)
    }
}
