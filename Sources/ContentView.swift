import SwiftUI

private struct Anime: Identifiable {
    let id: Int
    let title: String
    let genre: String
    let year: Int
    let episodes: Int
}

struct ContentView: View {
    @State private var searchText = ""
    @State private var selectedGenre = "Tout"
    @State private var followedIDs: Set<Int> = []

    private let genres = ["Tout", "Aventure", "Fantaisie", "Drame", "Science-fiction"]
    private let animeList = [
        Anime(id: 1, title: "Les étoiles de Minuit", genre: "Aventure", year: 2025, episodes: 12),
        Anime(id: 2, title: "Jardin des esprits", genre: "Fantaisie", year: 2024, episodes: 24),
        Anime(id: 3, title: "Demain, ailleurs", genre: "Science-fiction", year: 2025, episodes: 10),
        Anime(id: 4, title: "La dernière saison", genre: "Drame", year: 2023, episodes: 12),
    ]

    private var filteredAnime: [Anime] {
        animeList.filter { anime in
            (selectedGenre == "Tout" || anime.genre == selectedGenre) &&
            (searchText.isEmpty || anime.title.localizedCaseInsensitiveContains(searchText))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("CRUNCHY 2.0")
                            .font(.caption.weight(.bold))
                            .tracking(2)
                            .foregroundStyle(.orange)
                        Text("Votre prochaine\nhistoire commence ici.")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    TextField("Rechercher un animé", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .accessibilityLabel("Rechercher un animé")

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(genres, id: \.self) { genre in
                                Button {
                                    selectedGenre = genre
                                } label: {
                                    Text(genre)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(selectedGenre == genre ? Color.orange : Color(.secondarySystemBackground))
                                        .foregroundStyle(selectedGenre == genre ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("À découvrir")
                        .font(.title2.bold())

                    ForEach(filteredAnime) { anime in
                        HStack(spacing: 14) {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(LinearGradient(colors: [.orange.opacity(0.85), .pink.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 76, height: 92)
                                .overlay {
                                    Image(systemName: "sparkles")
                                        .font(.title2)
                                        .foregroundStyle(.white)
                                }
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 5) {
                                Text(anime.title).font(.headline)
                                Text("\(anime.genre) · \(anime.year)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("\(anime.episodes) épisodes")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            Button {
                                if followedIDs.contains(anime.id) {
                                    followedIDs.remove(anime.id)
                                } else {
                                    followedIDs.insert(anime.id)
                                }
                            } label: {
                                Image(systemName: followedIDs.contains(anime.id) ? "checkmark" : "plus")
                                    .font(.headline)
                                    .foregroundStyle(followedIDs.contains(anime.id) ? .white : .orange)
                                    .frame(width: 38, height: 38)
                                    .background(followedIDs.contains(anime.id) ? Color.orange : Color.orange.opacity(0.12))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(followedIDs.contains(anime.id) ? "Retirer des suivis" : "Ajouter aux suivis")
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    }

                    if filteredAnime.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.orange)
    }
}
