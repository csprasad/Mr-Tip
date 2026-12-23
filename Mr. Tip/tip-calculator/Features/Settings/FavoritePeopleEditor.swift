import SwiftUI

struct FavoritePeopleEditor: View {
    @ObservedObject var store: TipStore
    @State private var newFavorite = ""
    @FocusState.Binding var isInputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TextField("Add a favourite person", text: $newFavorite)
                    .focused($isInputFocused)
                    .textContentType(.name)
                    .submitLabel(.done)
                    .onSubmit { addFavorite(); isInputFocused = false }
                Button(action: addFavorite) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Palette.accent)
                }
                .disabled(newFavorite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Add favourite person")
            }
            if !store.favoritePeople.isEmpty {
                DisclosureGroup {
                    VStack(spacing: 0) {
                        ForEach(store.favoritePeople, id: \.self) { person in
                            HStack(spacing: 9) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Palette.accent)
                                Text(person)
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                Spacer()
                                Button(role: .destructive) {
                                    store.removeFavorite(person)
                                } label: {
                                    Image(systemName: "xmark.circle")
                                        .font(.system(size: 15))
                                }
                                .accessibilityLabel("Remove \(person) from favourite people")
                            }
                            .padding(.vertical, 7)
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                        Text("Favourite people · \(store.favoritePeople.count)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(Palette.secondary)
                    }
                }
                .tint(Palette.secondary)
            }
        }
    }

    private func addFavorite() {
        if store.addFavorite(newFavorite) {
            newFavorite = ""
        }
    }
}
