import AppKit
import Combine

/// Manages per-event sound configuration and playback.
///
/// State is persisted to `UserDefaults` and restored on init so settings
/// survive app restarts. The `@Published` properties allow SwiftUI views
/// to observe changes and update reactively.
class SoundManager: ObservableObject {

    /// Custom sound file paths keyed by `SoundEvent.rawValue`.
    /// A missing entry (nil) means "use the default system sound".
    @Published var soundPaths: [String: String] = [:]

    /// Per-event enabled flags keyed by `SoundEvent.rawValue`.
    /// Defaults to `true` for any event not yet stored in UserDefaults.
    @Published var enabledEvents: [String: Bool] = [:]

    init() {
        for event in SoundEvent.allCases {
            soundPaths[event.rawValue] = UserDefaults.standard.string(forKey: event.userDefaultsKey)
            let enabled = UserDefaults.standard.object(forKey: event.enabledKey) as? Bool ?? true
            enabledEvents[event.rawValue] = enabled
        }
    }

    func isEnabled(_ event: SoundEvent) -> Bool {
        enabledEvents[event.rawValue] ?? true
    }

    /// Returns the custom path if one is set, otherwise the built-in default.
    func effectivePath(for event: SoundEvent) -> String {
        soundPaths[event.rawValue] ?? event.defaultSoundPath
    }

    /// Plays the sound for the given event, if the event is enabled and the file exists.
    func playSound(for event: SoundEvent) {
        guard isEnabled(event) else { return }
        let path = effectivePath(for: event)
        guard FileManager.default.fileExists(atPath: path) else { return }
        let sound = NSSound(contentsOfFile: path, byReference: false)
        sound?.play()
    }

    /// Persists a custom sound path (or clears it if `path` is nil) for the given event.
    func setSoundPath(_ path: String?, for event: SoundEvent) {
        soundPaths[event.rawValue] = path
        UserDefaults.standard.set(path, forKey: event.userDefaultsKey)
        objectWillChange.send()
    }

    /// Persists the enabled flag for the given event.
    func setEnabled(_ enabled: Bool, for event: SoundEvent) {
        enabledEvents[event.rawValue] = enabled
        UserDefaults.standard.set(enabled, forKey: event.enabledKey)
        objectWillChange.send()
    }
}
