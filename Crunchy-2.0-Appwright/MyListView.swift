import SwiftUI

struct MyListView: View {
    @Environment(LibraryStore.self) private var library

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                favorites
                history
            }
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
        .navigationTitle("Ma liste")
    }

    @ViewBuilder
    private var favorites: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Suivis")
                .font(.title3.bold())
                .padding(.horizontal, 16)

            if library.favorites.isEmpty {
                ContentUnavailableView(
                    "Ma liste est vide",
                    systemImage: "heart",
                    description: Text("Touchez le cœur sur une fiche pour suivre un animé ici.")
                )
                .padding(.horizontal, 16)
            } else {
                LazyVGrid(columns: columns, spacing: 18) {
                    ForEach(library.favorites) { item in
                        NavigationLink(value: item) {
                            PosterTile(anime: item)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Retirer de Ma liste", systemImage: "heart.slash", role: .destructive) {
                                library.removeFavorite(item)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var history: some View {
        if !library.history.isEmpty {
            AnimeRowSection(title: "Vus récemment", anime: library.history)
        }
    }
}
