import Foundation
import Observation

/// Liste de suivi et historique, persistés dans UserDefaults.
@Observable
final class LibraryStore {
    private(set) var favorites: [Anime] = []
    private(set) var history: [Anime] = []

    private let defaults: UserDefaults
    private let favoritesKey = "crunchy.favorites.v2"
    private let historyKey = "crunchy.history.v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func isFavorite(_ id: Int) -> Bool {
        favorites.contains { $0.id == id }
    }

    func toggleFavorite(_ anime: Anime) {
        if let index = favorites.firstIndex(where: { $0.id == anime.id }) {
            favorites.remove(at: index)
        } else {
            favorites.insert(anime, at: 0)
        }
        saveFavorites()
    }

    func removeFavorite(_ anime: Anime) {
        favorites.removeAll { $0.id == anime.id }
        saveFavorites()
    }

    func clearFavorites() {
        favorites = []
        saveFavorites()
    }

    func registerVisit(_ anime: Anime) {
        history.removeAll { $0.id == anime.id }
        history.insert(anime, at: 0)
        if history.count > 30 {
            history = Array(history.prefix(30))
        }
        saveHistory()
    }

    func clearHistory() {
        history = []
        saveHistory()
    }

    private func load() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: favoritesKey),
           let decoded = try? decoder.decode([Anime].self, from: data) {
            favorites = decoded
        }
        if let data = defaults.data(forKey: historyKey),
           let decoded = try? decoder.decode([Anime].self, from: data) {
            history = decoded
        }
    }

    private func saveFavorites() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        defaults.set(data, forKey: favoritesKey)
    }

    private func saveHistory() {
        guard let data = try? JSONEncoder().encode(history) else { return }
        defaults.set(data, forKey: historyKey)
    }
}
