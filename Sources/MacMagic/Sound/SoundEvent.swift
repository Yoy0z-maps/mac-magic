import Foundation

/// All system events that can trigger a sound.
///
/// Each case maps to:
/// - a `displayName` shown in the Preferences UI
/// - a `groupName` used to cluster rows under a section header
/// - a `defaultSoundPath` pointing to a built-in macOS system sound
/// - UserDefaults keys for the custom path and the enabled flag
enum SoundEvent: String, CaseIterable {
    // 전원
    case chargerConnected
    case chargerDisconnected
    // 배터리
    case batteryLow20
    case batteryLow10
    case batteryFull
    // Thunderbolt / USB
    case deviceConnected
    case deviceDisconnected
    // 디스플레이
    case screenWake
    case screenSleep
    case systemSleep

    var displayName: String {
        switch self {
        case .chargerConnected:    return "충전기 연결"
        case .chargerDisconnected: return "충전기 해제"
        case .batteryLow20:        return "배터리 20% 미만"
        case .batteryLow10:        return "배터리 10% 미만"
        case .batteryFull:         return "배터리 100% 완충"
        case .deviceConnected:     return "Thunderbolt 기기 연결"
        case .deviceDisconnected:  return "Thunderbolt 기기 해제"
        case .screenWake:          return "화면 켜짐"
        case .screenSleep:         return "화면 슬립"
        case .systemSleep:         return "시스템 슬립"
        }
    }

    var groupName: String {
        switch self {
        case .chargerConnected, .chargerDisconnected:
            return "전원"
        case .batteryLow20, .batteryLow10, .batteryFull:
            return "배터리"
        case .deviceConnected, .deviceDisconnected:
            return "Thunderbolt / USB"
        case .screenWake, .screenSleep, .systemSleep:
            return "디스플레이"
        }
    }

    // macOS 기본 시스템 사운드 (기본값)
    var defaultSoundPath: String {
        switch self {
        case .chargerConnected:    return "/System/Library/Sounds/Glass.aiff"
        case .chargerDisconnected: return "/System/Library/Sounds/Pop.aiff"
        case .batteryLow20:        return "/System/Library/Sounds/Sosumi.aiff"
        case .batteryLow10:        return "/System/Library/Sounds/Basso.aiff"
        case .batteryFull:         return "/System/Library/Sounds/Glass.aiff"
        case .deviceConnected:     return "/System/Library/Sounds/Ping.aiff"
        case .deviceDisconnected:  return "/System/Library/Sounds/Funk.aiff"
        case .screenWake:          return "/System/Library/Sounds/Tink.aiff"
        case .screenSleep:         return "/System/Library/Sounds/Purr.aiff"
        case .systemSleep:         return "/System/Library/Sounds/Purr.aiff"
        }
    }

    var userDefaultsKey: String { "sound.\(rawValue)" }
    var enabledKey: String { "enabled.\(rawValue)" }

    /// Returns events grouped by category in declaration order (stable, not sorted).
    /// Used by `SoundSettingsView` to render section headers.
    static var groups: [(name: String, events: [SoundEvent])] {
        var dict: [(String, [SoundEvent])] = []
        var seen: [String: Int] = [:]
        for event in allCases {
            let group = event.groupName
            if let idx = seen[group] {
                dict[idx].1.append(event)
            } else {
                seen[group] = dict.count
                dict.append((group, [event]))
            }
        }
        return dict
    }
}
