import SwiftUI

// MARK: - App shell

struct MrTipRootView: View {
    @StateObject private var store = TipStore()
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            PremiumCalculatorView(store: store)
                .tabItem { Label("Tip", systemImage: "plus.forwardslash.minus") }.tag(0)
            PremiumSplitView(store: store)
                .tabItem { Label("Split", systemImage: "person.2") }.tag(1)
            PremiumHistoryView(store: store)
                .tabItem { Label("Activity", systemImage: "clock") }.tag(2)
            PremiumSettingsView(store: store)
                .tabItem { Label("More", systemImage: "ellipsis") }.tag(3)
        }
        .tint(Palette.accent)
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: tab)
        .preferredColorScheme(.light)
        .sensoryFeedback(.impact(weight: .light), trigger: store.hapticFeedbackTrigger)
    }
}
