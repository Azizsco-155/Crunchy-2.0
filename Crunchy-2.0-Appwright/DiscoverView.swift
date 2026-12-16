import SwiftUI

struct DiscoverView: View {
    @Environment(BrowseState.self) private var browse

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    var body: some View {
        @Bindable var browse = browse

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                genreFilters
                formatFilters
                results
            }
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
        .navigationTitle("Explorer")
        .searchable(text: $browse.searchText, prompt: "Rechercher un animé")
        .onChange(of: browse.searchText) { _, _ in browse.requestSearch() }
        .onChange(of: browse.genre) { _, _ in browse.requestSearch() }
        .onChange(of: browse.format) { _, _ in browse.requestSearch() }
        .task { browse.requestSearch() }
    }

    private var genreFilters: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Genres")
                .font(.headline)
                .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "Tous", isSelected: browse.genre == nil) {
                        browse.genre = nil
                    }
                    ForEach(AniListGenre.allCases) { genre in
                        FilterChip(title: genre.title, isSelected: browse.genre == genre) {
                            browse.genre = browse.genre == genre ? nil : genre
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
        }
    }

    private var formatFilters: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Format")
                    .font(.headline)
                Spacer()
                if browse.hasFilters {
                    Button("Réinitialiser") {
                        browse.clearFilters()
                    }
                    .font(.subheadline)
                }
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "Tous", isSelected: browse.format == nil) {
                        browse.format = nil
                    }
                    ForEach(AniListFormat.allCases) { format in
                        FilterChip(title: format.title, isSelected: browse.format == format) {
                            browse.format = browse.format == format ? nil : format
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
        }
    }

    @ViewBuilder
    private var results: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(browse.total > 0 ? "\(browse.total) résultats" : "Résultats")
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
                    description: Text("Essayez un autre titre, un autre genre ou un autre format.")
                )
            } else {
                LazyVGrid(columns: columns, spacing: 18) {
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
}
