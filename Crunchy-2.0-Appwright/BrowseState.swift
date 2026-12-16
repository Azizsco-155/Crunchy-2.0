import Foundation
import Observation

/// État partagé de la recherche et des filtres (accueil + onglet Explorer).
@Observable
final class BrowseState {
    var searchText: String = ""
    var genre: AniListGenre?
    var format: AniListFormat?
    private(set) var results: [Anime] = []
    private(set) var total: Int = 0
    private(set) var hasNextPage: Bool = false
    private(set) var isLoading: Bool = false
    private(set) var errorMessage: String?

    private var searchTask: Task<Void, Never>?

    func requestSearch() {
        searchTask?.cancel()
        searchTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 380_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            await self?.performSearch()
        }
    }

    func performSearch() async {
        isLoading = true
        errorMessage = nil
        do {
            let result = try await AniListService.shared.search(
                text: searchText,
                genre: genre,
                format: format
            )
            guard !Task.isCancelled else { return }
            results = result.anime
            total = result.total
            hasNextPage = result.hasNextPage
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            total = 0
            hasNextPage = false
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Une erreur est survenue pendant la recherche."
        }
        isLoading = false
    }

    func clearFilters() {
        genre = nil
        format = nil
    }

    var hasFilters: Bool {
        genre != nil || format != nil
    }
}
