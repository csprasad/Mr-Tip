import Foundation
import SwiftUI

// MARK: - Store

@MainActor
final class TipStore: ObservableObject {
    @Published var history: [TipEntry] = []
    @Published var currency = Locale.current.currency?.identifier ?? "USD"
    @Published var defaultTip = 18
    @Published var haptics = true
    @Published var sounds = true
    @Published var userName = ""
    @Published var favoritePeople: [String] = []
    @Published private(set) var hapticFeedbackTrigger = 0

    private let audioPlayer: AudioPlayerService = DefaultAudioPlayer()
    private let key = "mrtip.premium.history"
    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([TipEntry].self, from: data) { history = decoded }
        currency = UserDefaults.standard.string(forKey: "mrtip.premium.currency") ?? currency
        defaultTip = UserDefaults.standard.object(forKey: "mrtip.premium.tip") as? Int ?? 18
        haptics = UserDefaults.standard.object(forKey: "mrtip.premium.haptics") as? Bool ?? true
        sounds = UserDefaults.standard.object(forKey: "mrtip.premium.sounds") as? Bool ?? true
        userName = UserDefaults.standard.string(forKey: "mrtip.premium.userName") ?? ""
        let savedFavorites = UserDefaults.standard.stringArray(forKey: "mrtip.premium.favoritePeople") ?? []
        favoritePeople = Self.uniqueFavoriteNames(savedFavorites, excluding: displayName)
    }
    func save(_ entry: TipEntry) {
        history.insert(entry, at: 0)
        history = Array(history.prefix(80))
        if let data = try? JSONEncoder().encode(history) { UserDefaults.standard.set(data, forKey: key) }
    }
    func delete(_ entry: TipEntry) {
        history.removeAll { $0.id == entry.id }
        if let data = try? JSONEncoder().encode(history) { UserDefaults.standard.set(data, forKey: key) }
    }
    func persist() {
        UserDefaults.standard.set(currency, forKey: "mrtip.premium.currency")
        UserDefaults.standard.set(defaultTip, forKey: "mrtip.premium.tip")
        UserDefaults.standard.set(haptics, forKey: "mrtip.premium.haptics")
        UserDefaults.standard.set(sounds, forKey: "mrtip.premium.sounds")
        UserDefaults.standard.set(userName, forKey: "mrtip.premium.userName")
        UserDefaults.standard.set(favoritePeople, forKey: "mrtip.premium.favoritePeople")
    }
    func tap() {
        if haptics { hapticFeedbackTrigger += 1 }
        if sounds { audioPlayer.playSound() }
    }

    var displayName: String {
        let trimmed = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "You" : trimmed
    }

    var defaultSplitPeople: [String] {
        [displayName]
    }

    @discardableResult
    func addFavorite(_ rawName: String) -> Bool {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty,
              name.caseInsensitiveCompare(displayName) != .orderedSame,
              !favoritePeople.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }),
              favoritePeople.count < 12 else { return false }

        favoritePeople = Self.uniqueFavoriteNames(favoritePeople + [name], excluding: displayName)
        persist()
        return true
    }

    func removeFavorite(_ name: String) {
        favoritePeople.removeAll { $0.caseInsensitiveCompare(name) == .orderedSame }
        persist()
    }

    private static func uniqueFavoriteNames(_ names: [String], excluding displayName: String) -> [String] {
        var result: [String] = []
        for rawName in names {
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty,
                  name.caseInsensitiveCompare(displayName) != .orderedSame,
                  !result.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }),
                  result.count < 12 else { continue }
            result.append(name)
        }
        return result
    }
}
