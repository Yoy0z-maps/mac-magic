import AppKit

/// Creates and manages the menu bar status item (the wand icon).
///
/// The Preferences window is created lazily on first open and kept alive
/// (`isReleasedWhenClosed = false`) so its state persists across openings.
///
/// `layoutTrigger` is injected after init because `LayoutTriggerManager`
/// depends on `DisplayLayoutManager`, which must be initialized first.
/// A weak reference is used here because `AppDelegate` is the true owner.
class StatusBarManager {
    private var statusItem: NSStatusItem!
    private let soundManager:  SoundManager
    private let displayLayout: DisplayLayoutManager
    private var prefsWindowController: PreferencesWindowController?

    // LayoutTriggerManager를 weak 참조 — AppDelegate가 strong 소유
    weak var layoutTrigger: LayoutTriggerManager?

    init(soundManager: SoundManager, displayLayout: DisplayLayoutManager) {
        self.soundManager  = soundManager
        self.displayLayout = displayLayout
        setupStatusBar()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "wand.and.stars",
                                   accessibilityDescription: "Mac Magic")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()

        let title = NSMenuItem(title: "Mac Magic 실행 중", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)

        menu.addItem(.separator())

        let prefsItem = NSMenuItem(title: "설정...", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "종료", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func openPreferences() {
        guard let trigger = layoutTrigger else { return }

        if prefsWindowController == nil {
            prefsWindowController = PreferencesWindowController(
                soundManager: soundManager,
                displayLayout: displayLayout,
                layoutTrigger: trigger
            )
        }
        prefsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
