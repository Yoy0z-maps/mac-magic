import SwiftUI

struct PreferencesView: View {
    @ObservedObject var soundManager: SoundManager
    @ObservedObject var displayLayout: DisplayLayoutManager
    @ObservedObject var layoutTrigger: LayoutTriggerManager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Image(systemName: "wand.and.stars")
                    .foregroundColor(.purple)
                    .font(.title2)
                Text("Mac Magic")
                    .font(.title2.bold())
                Spacer()
            }
            .padding([.horizontal, .top], 20)
            .padding(.bottom, 12)

            Divider()

            TabView {
                SoundSettingsView(soundManager: soundManager)
                    .tabItem {
                        Label("사운드", systemImage: "speaker.wave.2")
                    }

                LayoutSettingsView(
                    displayLayout: displayLayout,
                    profile: $layoutTrigger.profile,
                    onTriggerTest: { layoutTrigger.trigger() }
                )
                .tabItem {
                    Label("레이아웃", systemImage: "rectangle.3.group")
                }
            }
            .frame(minHeight: 440)
        }
        .frame(width: 620)
    }
}
