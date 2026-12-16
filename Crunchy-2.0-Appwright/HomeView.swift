import SwiftUI

struct HomeView: View {
    @Binding var selectedTab: AppTab

    @Environment(BrowseState.self) private var browse

    @State private var sections: HomeSections?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var watchItem: Anime?

    private var isSearching: Bool {
        !browse.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 26) {
                searchEntry

                if isSearching {
                    searchResults
                } else {
                    heroSection
                    rows
                }
            }
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("CRUNCHY")
                    .font(.headline.weight(.black))
                    .tracking(2)
                    .foregroundStyle(.orange)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    selectedTab = .discover
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .accessibilityLabel("Rechercher")
            }
        }
        .refreshable { await loadHome() }
        .task {
            if sections == nil {
                await loadHome()
            }
        }
        .sheet(item: $watchItem) { anime in
            WatchOptionsSheet(anime: anime)
        }
    }

    // MARK: - Entrée de recherche

    private var searchEntry: some View {
        Button {
            selectedTab = .discover
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                Text("Rechercher un animé")
                Spacer()
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .accessibilityLabel("Rechercher un animé")
    }

    // MARK: - Héros

    @ViewBuilder
    private var heroSection: some View {
        if isLoading && sections == nil {
            ProgressView("Chargement du catalogue…")
                .tint(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 80)
        } else if let errorMessage, sections == nil {
            ContentUnavailableView {
                Label("Catalogue indisponible", systemImage: "wifi.exclamationmark")
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Réessayer") {
                    Task { await loadHome() }
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            .padding(.horizontal, 16)
        } else if let sections, !sections.hero.isEmpty {
            HeroCarousel(anime: sections.hero) { anime in
                watchItem = anime
            }
        }
    }

    // MARK: - Rangées

    @ViewBuilder
    private var rows: some View {
        if let sections {
            AnimeRowSection(title: "Tendances", anime: sections.trending, subtitle: "Les plus regardés du moment")
            AnimeRowSection(title: "Populaires", anime: sections.popular)
            AnimeRowSection(title: "Saison en cours", anime: sections.seasonal)
            AnimeRowSection(title: "En diffusion", anime: sections.airing)
            AnimeRowSection(title: "Les mieux notés", anime: sections.topRated)
            AnimeRowSection(title: "Films", anime: sections.movies)
        }
    }

    // MARK: - Résultats

    @ViewBuilder
    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Résultats pour « \(browse.searchText) »")
                    .font(.title3.bold())
                Spacer()
                if browse.isLoading {
                    ProgressView()
                        .tint(.orange)
                }
            }
            .padding(.horizontal, 16)

            if let errorMessage = browse.errorMessage {
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            } else if browse.results.isEmpty && !browse.isLoading {
                ContentUnavailableView(
                    "Aucun résultat",
                    systemImage: "magnifyingglass",
                    description: Text("Essayez un autre titre.")
                )
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 104), spacing: 12)],
                    spacing: 18
                ) {
                    ForEach(browse.results) { item in
                        NavigationLink(value: item) {
                            PosterTile(anime: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - Chargement

    private func loadHome() async {
        isLoading = true
        errorMessage = nil
        do {
            sections = try await AniListService.shared.fetchHome()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Impossible de charger le catalogue AniList."
        }
        isLoading = false
    }
}
