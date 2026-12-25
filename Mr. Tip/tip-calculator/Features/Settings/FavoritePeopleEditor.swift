import SwiftUI

struct FavoritePeopleEditor: View {
    @ObservedObject var store: TipStore
    @State private var newFavorite = ""
    @State private var isExpanded = false
    @State private var activeAlert: FavoriteAlert?
    @FocusState.Binding var isInputFocused: Bool

    private enum FavoriteAlert: Identifiable {
        case limitReached
        case duplicate
        case invalid

        var id: Int {
            switch self {
            case .limitReached: return 0
            case .duplicate: return 1
            case .invalid: return 2
            }
        }

        var title: String {
            switch self {
            case .limitReached: return "Maximum favourites reached"
            case .duplicate: return "Already saved"
            case .invalid: return "Name required"
            }
        }

        var message: String {
            switch self {
            case .limitReached:
                return "You can save up to 8 people. Remove one favourite before adding another."
            case .duplicate:
                return "This person is already in your favourites."
            case .invalid:
                return "Enter a name that is different from your profile name."
            }
        }
    }

    private var trimmedInput: String {
        newFavorite.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                TextField("Add a favourite person", text: $newFavorite)
                    .focused($isInputFocused)
                    .textContentType(.name)
                    .submitLabel(.done)
                    .onSubmit {
                        addFavorite()
                        isInputFocused = false
                    }

                Button {
                    addFavorite()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Palette.accent, in: Circle())
                }
                .buttonStyle(PressButtonStyle())
                .disabled(trimmedInput.isEmpty)
                .opacity(trimmedInput.isEmpty ? 0.45 : 1)
                .accessibilityLabel("Add favourite person")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Palette.paper, in: RoundedRectangle(cornerRadius: 12))

            HStack {
                Text("\(store.favoritePeople.count) of 8 saved")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Palette.secondary)
                Spacer()
                if store.favoritePeople.count == 8 {
                    Text("LIMIT REACHED")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(0.7)
                        .foregroundStyle(Palette.accent)
                }
            }

            if !store.favoritePeople.isEmpty {
                VStack(spacing: 0) {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.accent)

                            Text("Favourite people")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Palette.ink)

                            Text("\(store.favoritePeople.count)")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(Palette.secondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Palette.paper, in: Capsule())

                            Spacer()

                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.secondary)
                                .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if isExpanded {
                        Rule()
                            .padding(.horizontal, 12)

                        VStack(spacing: 0) {
                            ForEach(store.favoritePeople, id: \.self) { person in
                                let index = store.favoritePeople.firstIndex(of: person) ?? 0
                                HStack(spacing: 10) {
                                    Text(String(format: "%02d", index + 1))
                                        .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(Palette.secondary)
                                        .frame(width: 22, alignment: .leading)

                                    Text(person)
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundStyle(Palette.ink)

                                    Spacer()

                                    Button(role: .destructive) {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            store.removeFavorite(person)
                                        }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(Palette.accent)
                                            .frame(width: 30, height: 30)
                                            .background(Palette.paper, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Delete \(person) from favourites")
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)

                                if index < store.favoritePeople.count - 1 {
                                    Rule().padding(.leading, 44).padding(.trailing, 12)
                                }
                            }
                        }
                        .padding(.bottom, 5)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 13))
                .overlay {
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(Palette.line.opacity(0.75), lineWidth: 0.8)
                }
            }
        }
        .alert(item: $activeAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private func addFavorite() {
        switch store.addFavorite(newFavorite) {
        case .added:
            newFavorite = ""
        case .limitReached:
            activeAlert = .limitReached
        case .duplicate:
            activeAlert = .duplicate
        case .invalid:
            activeAlert = .invalid
        }
    }
}
