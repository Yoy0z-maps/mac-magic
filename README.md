# Mac Magic

A macOS menu bar utility that adds sound feedback for system events and lets you arrange app windows with a double clap.

## Features

### Sound Events
Play a custom sound whenever any of these events occur:

| Category | Event |
|---|---|
| Power | Charger connected / disconnected |
| Battery | Below 20%, below 10%, fully charged |
| Thunderbolt / USB | Device connected / disconnected |
| Display | Screen wake, screen sleep, system sleep |

Every event has a default macOS system sound. You can replace any of them with your own audio file (.aiff, .mp3, etc.).

### Clap-to-Layout
Clap twice → all your configured apps snap to their assigned positions on each display.

- Configurable sensitivity (RMS threshold)
- Background noise compensation (won't false-trigger during music playback)
- Optional trigger sound that plays before the layout runs
- "Test now" button in Preferences to verify your layout without clapping

### Multi-Display Support
Each app placement is tied to a specific display index. If that display isn't connected, the app falls back to the main display automatically.

### Other
- **Auto-start at login** via LaunchAgent
- **Mute the system charging chime** (PowerChime.app) so only Mac Magic's sounds play
- Menu bar only — no Dock icon

---

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode Command Line Tools or Xcode (for building from source)
- **Accessibility permission** — required for AppleScript window placement  
  System Settings → Privacy & Security → Accessibility → enable Mac Magic
- **Microphone permission** — required for clap detection  
  Granted automatically on first launch

---

## Installation

### Option 1 — Build from source (recommended)

```bash
git clone https://github.com/YOUR_USERNAME/MacMagic.git
cd MacMagic
./build.sh
```

Then move the app to Applications:

```bash
cp -r MacMagic.app /Applications/
open /Applications/MacMagic.app
```

### Option 2 — Swift Package Manager (development)

```bash
swift build -c release
```

The binary is placed at `.build/release/MacMagic`. `build.sh` wraps this and creates a proper `.app` bundle.

---

## First Launch

1. Open **Mac Magic** — the wand icon (✦) appears in the menu bar.
2. macOS will ask for **microphone access** — click Allow.
3. Open **System Settings → Privacy & Security → Accessibility** and enable Mac Magic (required for window placement).
4. Click the menu bar icon → **Settings** to configure sounds and app layouts.

---

## Usage

### Sound Settings tab
- Toggle each sound event on/off with the switch on the left.
- Click **선택 (Choose)** to pick a custom audio file.
- Click **기본값 (Default)** to restore the system default.
- Click ▶ to preview the sound immediately.
- **로그인 시 자동 시작** — launch Mac Magic automatically when you log in.
- **macOS 기본 충전음 끄기** — silence PowerChime.app so only Mac Magic's sounds play.

### Layout Settings tab
- The **Detected Displays** section shows all connected screens and their resolutions.
- Click **+** to add an app to the layout list.
- For each app entry, choose the target display and placement region (left half, right half, top half, bottom half, full screen).
- Toggle the checkbox on the left to temporarily disable a placement without deleting it.
- Adjust the **감도 (Sensitivity)** slider — move right for higher sensitivity (picks up quieter claps).
- Optionally pick a **Trigger Sound** that plays the moment the double clap is detected.
- Click **지금 테스트 (Test Now)** to run the layout immediately without clapping.

---

## How Clap Detection Works

Mac Magic uses `AVAudioEngine` to continuously read the microphone. For each audio buffer it computes the [RMS](https://en.wikipedia.org/wiki/Root_mean_square) level and applies two thresholds:

1. **Absolute threshold** — the RMS must exceed the configured value (default 0.3).
2. **Relative threshold** — the RMS must be at least 2× the current background noise level.  
   This prevents music or ambient noise from triggering the layout.

When two peaks are detected within 0.8 seconds of each other, and the cooldown period (2 seconds) has elapsed since the last trigger, `onDoubleClap` fires.

The background noise level is tracked with an exponential moving average (`α = 0.02`, time constant ≈ 1–2 s).

---

## Project Structure

```
MacMagic/
├── Package.swift                         # Swift Package Manager manifest
├── build.sh                              # Release build + .app bundle creation
└── Sources/MacMagic/
    ├── main.swift                        # App entry point
    ├── AppDelegate.swift                 # Wires all subsystems together
    ├── StatusBarManager.swift            # Menu bar icon and menu
    ├── AutoStartManager.swift            # LaunchAgent for login item
    ├── NativeChimeManager.swift          # Mute/restore system PowerChime
    ├── Sound/
    │   ├── SoundEvent.swift              # Enum of all 10 sound events
    │   ├── SoundManager.swift            # Playback + UserDefaults persistence
    │   ├── PowerMonitor.swift            # IOKit battery / charger monitoring
    │   ├── DeviceMonitor.swift           # IOKit Thunderbolt / USB monitoring
    │   └── DisplayMonitor.swift          # NSWorkspace sleep/wake notifications
    ├── Layout/
    │   ├── ClapDetector.swift            # AVAudioEngine clap recognition
    │   ├── LayoutTriggerManager.swift    # Clap → activate apps → place windows
    │   ├── DisplayLayoutManager.swift    # NSScreen monitoring + coordinate math
    │   ├── WindowPlacer.swift            # AppleScript window positioning
    │   └── AppLayoutConfig.swift        # Data models: LayoutProfile, AppPlacement
    └── Preferences/
        ├── PreferencesView.swift         # Root tabbed preferences window (SwiftUI)
        ├── SoundSettingsView.swift       # Sound tab UI
        ├── LayoutSettingsView.swift      # Layout tab UI
        └── PreferencesWindowController.swift  # NSWindow wrapper
```

---

## Permissions Explained

| Permission | Why it's needed |
|---|---|
| Microphone | `AVAudioEngine` reads the mic input to detect claps. Audio is processed locally in real time and never stored or transmitted. |
| Accessibility | `NSAppleScript` + System Events is used to move and resize windows. macOS requires Accessibility permission for any app that controls other apps' windows. |

---

## Building & Signing

`build.sh` performs an **ad-hoc code signature** (`codesign -s -`). This is sufficient for local use. For distribution outside the Mac App Store you would need a Developer ID certificate from Apple.

```bash
# Ad-hoc (local use only)
codesign --force -s - MacMagic.app

# Developer ID (distribution)
codesign --force -s "Developer ID Application: Your Name (TEAMID)" MacMagic.app
```

---

## Contributing

1. Fork the repo and create a feature branch.
2. Keep changes focused — one feature or fix per PR.
3. Run the app manually and verify the affected feature works before opening a PR.
4. Open a pull request with a clear description of what changed and why.

There are no external dependencies — only Apple frameworks — so `swift build` is all you need.

---

## License

MIT License — see [LICENSE](LICENSE) for details.
