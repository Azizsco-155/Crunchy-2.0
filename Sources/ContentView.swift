import SwiftUI

struct ContentView: View {
    @State private var searchText = ""
    @State private var selectedGenre = AnimeGenreFilter.all[0]
    @State private var followedIDs: Set<Int> = []
    @State private var animeList: [Anime] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var refreshID = 0
    @State private var selectedAnime: Anime?

    private let service = AnimeCatalogService()

    private var requestKey: String {
        "\(searchText)|\(selectedGenre.id)|\(refreshID)"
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
                        .autocorrectionDisabled()
                        .accessibilityLabel("Rechercher un animé")

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(AnimeGenreFilter.all) { genre in
                                Button {
                                    selectedGenre = genre
                                } label: {
                                    Text(genre.title)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(selectedGenre.id == genre.id ? Color.orange : Color(.secondarySystemBackground))
                                        .foregroundStyle(selectedGenre.id == genre.id ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack {
                        Text(searchText.isEmpty ? "Populaires" : "Résultats")
                            .font(.title2.bold())
                        Spacer()
                        if isLoading {
                            ProgressView()
                                .tint(.orange)
                                .accessibilityLabel("Chargement du catalogue")
                        }
                    }

                    if let errorMessage {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(errorMessage)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button("Réessayer") { refreshID += 1 }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else if !isLoading && animeList.isEmpty {
                        ContentUnavailableView(
                            "Aucun résultat",
                            systemImage: "magnifyingglass",
                            description: Text("Essayez un autre titre ou un autre genre.")
                        )
                    }

                    ForEach(animeList) { anime in
                        animeRow(anime)
                    }

                    Text("Catalogue fourni par Jikan · Données MyAnimeList")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.orange)
        .sheet(item: $selectedAnime) { anime in
            AnimeDetailView(anime: anime)
        }
        .task(id: requestKey) {
            do {
                try await Task.sleep(nanoseconds: 1_100_000_000)
            } catch {
                return
            }
            await loadCatalog()
        }
    }

    @ViewBuilder
    private func animeRow(_ anime: Anime) -> some View {
        HStack(spacing: 14) {
            AsyncImage(url: anime.posterURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(LinearGradient(colors: [.orange.opacity(0.85), .pink.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay {
                            Image(systemName: phase.error == nil ? "sparkles" : "photo")
                                .font(.title2)
                                .foregroundStyle(.white)
                        }
                }
            }
            .frame(width: 76, height: 98)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityLabel("Affiche de \(anime.displayTitle)")

            VStack(alignment: .leading, spacing: 5) {
                Text(anime.displayTitle)
                    .font(.headline)
                    .lineLimit(2)
                Text(anime.genreSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    if let year = anime.year {
                        Text(String(year))
                    }
                    if let episodes = anime.episodes {
                        if anime.year != nil { Text("·") }
                        Text("\(episodes) épisodes")
                    }
                }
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
        .contentShape(Rectangle())
        .onTapGesture { selectedAnime = anime }
    }

    @MainActor
    private func loadCatalog() async {
        isLoading = true
        errorMessage = nil
        do {
            animeList = try await service.fetchAnime(query: searchText, genreID: selectedGenre.apiID)
        } catch {
            if Task.isCancelled { return }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Une erreur est survenue. Réessayez."
            animeList = []
        }
        isLoading = false
    }
}
