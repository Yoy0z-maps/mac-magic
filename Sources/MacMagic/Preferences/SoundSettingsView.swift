import SwiftUI
import UniformTypeIdentifiers

// MARK: - Sound settings
//
// Layout:
//   ┌─ ScrollView ───────────────────────────┐
//   │  SoundGroupSection  (전원)              │
//   │  SoundGroupSection  (배터리)            │
//   │  SoundGroupSection  (Thunderbolt/USB)  │
//   │  SoundGroupSection  (디스플레이)        │
//   └────────────────────────────────────────┘
//   ┌─ Footer ───────────────────────────────┐
//   │  Auto-start toggle                     │
//   │  System chime mute toggle  |  v1.0     │
//   └────────────────────────────────────────┘

struct SoundSettingsView: View {
    @ObservedObject var soundManager: SoundManager
    @State private var autoStart        = AutoStartManager.isEnabled
    @State private var systemChimeMuted = NativeChimeManager.isDisabled

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(SoundEvent.groups, id: \.name) { group in
                        SoundGroupSection(name: group.name, events: group.events,
                                         soundManager: soundManager)
                    }
                }
                .padding(20)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Toggle("로그인 시 자동 시작", isOn: $autoStart)
                    .onChange(of: autoStart) { newVal in
                        if newVal { AutoStartManager.enable() } else { AutoStartManager.disable() }
                    }

                HStack(alignment: .top, spacing: 6) {
                    Toggle("macOS 기본 충전음 끄기 (이 앱 소리만 재생)", isOn: $systemChimeMuted)
                        .onChange(of: systemChimeMuted) { newVal in
                            if newVal { NativeChimeManager.disable() } else { NativeChimeManager.enable() }
                        }
                    Spacer()
                    Text("v1.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if systemChimeMuted {
                    Text("⚠️  macOS 기본 충전음이 비활성화됩니다. 이 앱을 종료하면 직접 다시 켜야 합니다.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }
}

// MARK: - Group section

struct SoundGroupSection: View {
    let name: String
    let events: [SoundEvent]
    @ObservedObject var soundManager: SoundManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name)
                .font(.headline)
                .foregroundColor(.secondary)

            VStack(spacing: 4) {
                ForEach(events, id: \.rawValue) { event in
                    SoundEventRow(event: event, soundManager: soundManager)
                }
            }
            .padding(10)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }
}

// MARK: - Event row

struct SoundEventRow: View {
    let event: SoundEvent
    @ObservedObject var soundManager: SoundManager

    private var isEnabled: Bool { soundManager.isEnabled(event) }

    private var soundFileName: String {
        let path = soundManager.effectivePath(for: event)
        let name = URL(fileURLWithPath: path).lastPathComponent
        let isDefault = soundManager.soundPaths[event.rawValue] == nil
        return isDefault ? "\(name) (기본)" : name
    }

    var body: some View {
        HStack(spacing: 8) {
            Toggle("", isOn: Binding(
                get: { soundManager.isEnabled(event) },
                set: { soundManager.setEnabled($0, for: event) }
            ))
            .labelsHidden()
            .frame(width: 36)

            Text(event.displayName)
                .frame(width: 160, alignment: .leading)
                .foregroundColor(isEnabled ? .primary : .secondary)

            Text(soundFileName)
                .font(.caption)
                .foregroundColor(.secondary)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 4) {
                Button("선택") { chooseSoundFile(for: event) }
                    .frame(width: 44)

                Button("기본값") { soundManager.setSoundPath(nil, for: event) }
                    .frame(width: 52)
                    .disabled(soundManager.soundPaths[event.rawValue] == nil)

                Button { soundManager.playSound(for: event) } label: {
                    Image(systemName: "play.fill")
                }
                .frame(width: 28)
                .disabled(!isEnabled)
            }
        }
        .padding(.vertical, 2)
    }

    private func chooseSoundFile(for event: SoundEvent) {
        let panel = NSOpenPanel()
        panel.title = "사운드 파일 선택 — \(event.displayName)"
        panel.allowedContentTypes = [.audio, .aiff, .mp3, UTType("public.aifc-audio")].compactMap { $0 }
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            soundManager.setSoundPath(url.path, for: event)
        }
    }
}
