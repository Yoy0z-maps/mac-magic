import AppKit
import SwiftUI

/// Wraps the SwiftUI `PreferencesView` in an `NSWindow`.
///
/// The window is set to `isReleasedWhenClosed = false` so that closing it
/// only hides it. `StatusBarManager` keeps the controller alive as long as
/// the app is running, preserving the tab selection and scroll position.
class PreferencesWindowController: NSWindowController, NSWindowDelegate {

    init(soundManager: SoundManager,
         displayLayout: DisplayLayoutManager,
         layoutTrigger: LayoutTriggerManager) {

        let rootView = PreferencesView(
            soundManager: soundManager,
            displayLayout: displayLayout,
            layoutTrigger: layoutTrigger
        )

        let hosting = NSHostingView(rootView: rootView)
        hosting.autoresizingMask = [.width, .height]

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 580),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Mac Magic 설정"
        window.center()
        window.contentView = hosting
        window.isReleasedWhenClosed = false

        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) { fatalError() }
}
