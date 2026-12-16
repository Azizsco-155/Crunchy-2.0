import SwiftUI

struct AnimeDetailView: View {
    let anime: Anime

    @State private var frenchSynopsis: String?
    @State private var synopsisError: String?
    @State private var streamingLinks: [AnimeStreamingLink] = []
    @State private var isLoadingSynopsis = true
    @State private var isLoadingLinks = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 16) {
                        AsyncImage(url: anime.posterURL) { phase in
                            if let image = phase.image {
                                image.resizable().scaledToFill()
                            } else {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.orange.opacity(0.18))
                                    .overlay(Image(systemName: "sparkles").font(.largeTitle).foregroundStyle(.orange))
                            }
                        }
                        .frame(width: 112, height: 158)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        VStack(alignment: .leading, spacing: 8) {
                            Text(anime.displayTitle)
                                .font(.title2.bold())
                            Text(anime.genreSummary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if let year = anime.year {
                                Text(String(year))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            if let episodes = anime.episodes {
                                Label("\(episodes) épisodes", systemImage: "play.rectangle")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Synopsis")
                            .font(.title3.bold())
                        if isLoadingSynopsis {
                            ProgressView("Traduction du synopsis…")
                        } else if let frenchSynopsis, !frenchSynopsis.isEmpty {
                            Text(frenchSynopsis)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Traduction automatique · source : MyAnimeList via Jikan")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text(synopsisError ?? "Synopsis non disponible.")
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Où regarder")
                            .font(.title3.bold())
                        Text("Liens vers les services officiels répertoriés. La disponibilité du titre en Côte d’Ivoire et un éventuel abonnement dépendent de chaque plateforme.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if isLoadingLinks {
                            ProgressView("Recherche des plateformes…")
                        } else if streamingLinks.isEmpty {
                            Text("Aucun lien officiel répertorié pour le moment.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(streamingLinks) { link in
                                Link(destination: link.url) {
                                    HStack {
                                        Image(systemName: "arrow.up.right.square")
                                        Text(link.name)
                                        Spacer()
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                        Text("Aucun lecteur vidéo n’est intégré à l’application.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("Fiche animé")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: anime.id) {
                async let synopsisTask: Void = loadFrenchSynopsis()
                async let linksTask: Void = loadOfficialLinks()
                _ = await (synopsisTask, linksTask)
            }
        }
        .tint(.orange)
    }

    @MainActor
    private func loadFrenchSynopsis() async {
        isLoadingSynopsis = true
        synopsisError = nil
        guard let source = anime.synopsis?.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty else {
            synopsisError = "Aucun synopsis n’est disponible pour cet animé."
            isLoadingSynopsis = false
            return
        }
        do {
            frenchSynopsis = try await FrenchSynopsisTranslator.translate(source, cacheKey: "synopsis-fr-\(anime.id)")
        } catch {
            synopsisError = "La traduction est temporairement indisponible. Réessayez plus tard."
        }
        isLoadingSynopsis = false
    }

    @MainActor
    private func loadOfficialLinks() async {
        isLoadingLinks = true
        do {
            streamingLinks = try await AnimeStreamingService().fetchOfficialLinks(animeID: anime.id)
        } catch {
            streamingLinks = []
        }
        isLoadingLinks = false
    }
}
