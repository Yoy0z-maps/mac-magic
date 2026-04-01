// MacMagic — entry point
//
// .accessory activation policy hides the app from the Dock and the
// Command-Tab switcher. The app lives exclusively in the menu bar.
import AppKit

NSApplication.shared.setActivationPolicy(.accessory)
let appDelegate = AppDelegate()
NSApplication.shared.delegate = appDelegate
NSApplication.shared.run()
