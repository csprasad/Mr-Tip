import SwiftUI

struct PremiumSettingsView: View {
    @ObservedObject var store: TipStore
    @State private var isEditingName = false
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                    .onTapGesture { isInputFocused = false }
                Form {
                    Section("About you") {
                        if !store.userName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isEditingName {
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Hi,")
                                        .font(.system(size: 10, weight: .medium, design: .serif))
                                        .foregroundStyle(Palette.secondary)
                                    Text(store.displayName)
                                        .font(.system(size: 23, weight: .semibold, design: .serif))
                                        .foregroundStyle(Palette.ink)
                                }
                                Spacer()
                                Button("Edit") {
                                    withAnimation(.snappy(duration: 0.2)) { isEditingName = true }
                                }
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Palette.accent)
                            }
                            .padding(.vertical, 4)
                        } else {
                            HStack(spacing: 8) {
                                TextField("Your name", text: $store.userName)
                                    .focused($isInputFocused)
                                    .textContentType(.name)
                                    .submitLabel(.done)
                                    .onSubmit {
                                        isInputFocused = false
                                        isEditingName = false
                                    }
                                Button("Done") {
                                    isInputFocused = false
                                    withAnimation(.snappy(duration: 0.2)) { isEditingName = false }
                                }
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Palette.accent)
                            }
                        }
                    }
                    Section("Your people") {
                        FavoritePeopleEditor(store: store, isInputFocused: $isInputFocused)
                    }
                    Section("Your defaults") {
                        Picker("Usual tip", selection: $store.defaultTip) {
                            ForEach([10, 15, 18, 20, 25], id: \.self) { Text("\($0)%").tag($0) }
                        }
                        Picker("Currency", selection: $store.currency) {
                            ForEach(["USD", "EUR", "GBP", "INR", "CAD", "AUD", "JPY", "SGD", "AED", "CHF"], id: \.self) { Text($0).tag($0) }
                        }
                    }
                    Section("Little details") {
                        Toggle("Haptic feedback", isOn: $store.haptics)
                        Toggle("Tap sounds", isOn: $store.sounds)
                    }
                    Section {
                        LabeledContent("Mr. Tip", value: "Version 2.2")
                        Text("Made for good meals and good company.")
                            .font(.system(size: 12, design: .serif)).italic().foregroundStyle(Palette.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isInputFocused = false }
                }
            }
            .onChange(of: store.defaultTip) { _, _ in store.persist() }
            .onChange(of: store.currency) { _, _ in store.persist() }
            .onChange(of: store.haptics) { _, _ in store.persist() }
            .onChange(of: store.sounds) { _, _ in store.persist() }
            .onChange(of: store.userName) { _, _ in store.persist() }
        }
    }
}
