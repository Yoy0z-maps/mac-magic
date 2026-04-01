import Foundation

// MARK: - Placement region

/// The area of the screen that a window should occupy.
/// Raw values are Korean display strings used in the Preferences picker.
enum PlacementRegion: String, Codable, CaseIterable {
    case leftHalf    = "왼쪽 절반"
    case rightHalf   = "오른쪽 절반"
    case topHalf     = "위쪽 절반"
    case bottomHalf  = "아래쪽 절반"
    case fullScreen  = "전체화면"

    var displayName: String { rawValue }
}

// MARK: - App placement entry

/// Describes where a single app's window should be placed.
///
/// Three name fields are needed because macOS uses different identifiers in
/// different APIs:
/// - `bundleName`   → `tell application "..."` in AppleScript (CFBundleName)
/// - `processName`  → `tell process "..."` via System Events (CFBundleExecutable)
/// - `displayName`  → label shown in the Preferences UI only
struct AppPlacement: Codable, Identifiable {
    var id: UUID = UUID()
    var displayName: String   // UI에 보이는 이름 (예: "ChatGPT")
    var bundleName: String    // AppleScript `tell application "..."` 이름
    var processName: String   // System Events `tell process "..."` 이름
    var screenIndex: Int      // NSScreen.screens 인덱스 (0 = 주 디스플레이)
    var region: PlacementRegion
    var isEnabled: Bool = true

    /// Returns `screenIndex` if it is within bounds, otherwise 0 (main display).
    /// Prevents crashes when a display is disconnected after saving the profile.
    func safeScreenIndex(screenCount: Int) -> Int {
        screenIndex < screenCount ? screenIndex : 0
    }
}

// MARK: - Layout profile

/// The complete user-configured layout, persisted as JSON in UserDefaults.
struct LayoutProfile: Codable {
    var placements: [AppPlacement]
    /// Path to an audio file played when the double-clap is detected. `nil` = silent.
    var triggerSoundPath: String?
    var clapEnabled: Bool = true
    /// RMS amplitude threshold for clap detection (0 = very sensitive, 1 = not sensitive).
    var clapThreshold: Float = 0.3

    static let defaultProfile = LayoutProfile(
        placements: [
            AppPlacement(
                displayName: "ChatGPT",
                bundleName: "ChatGPT",
                processName: "ChatGPT",
                screenIndex: 0,
                region: .leftHalf
            ),
            AppPlacement(
                displayName: "Codex",
                bundleName: "Codex",
                processName: "Codex",
                screenIndex: 0,
                region: .rightHalf
            ),
            AppPlacement(
                displayName: "VS Code",
                bundleName: "Visual Studio Code",
                processName: "Code",
                screenIndex: 1,
                region: .fullScreen
            ),
        ],
        triggerSoundPath: nil,
        clapEnabled: true,
        clapThreshold: 0.3
    )

    // MARK: Persistence

    private static let udKey = "macmagic.layoutProfile"

    /// Loads the saved profile from UserDefaults, falling back to `defaultProfile`
    /// if no data exists or decoding fails.
    static func load() -> LayoutProfile {
        guard let data = UserDefaults.standard.data(forKey: udKey),
              let profile = try? JSONDecoder().decode(LayoutProfile.self, from: data)
        else { return .defaultProfile }
        return profile
    }

    /// Encodes the profile to JSON and writes it to UserDefaults.
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.udKey)
        }
    }
}
