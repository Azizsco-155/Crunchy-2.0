import SwiftUI
import UIKit

struct AnimeDetailView: View {
    let anime: Anime

    @Environment(LibraryStore.self) private var library
    @Environment(\.openURL) private var openURL

    @State private var detail: Anime
    @State private var frenchSynopsis: String?
    @State private var synopsisError: String?
    @State private var isLoadingSynopsis = false
    @State private var showsWatchOptions = false
    @State private var didCopyTitle = false

    init(anime: Anime) {
        self.anime = anime
        _detail = State(initialValue: anime)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                banner
                titleBlock
                actions
                metadata
                genres
                synopsisBlock
                watchBlock
                episodesBlock
                copyTitleButton
            }
            .padding(.bottom, 32)
        }
        .background(Color(.systemBackground))
        .navigationTitle(detail.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    library.toggleFavorite(detail)
                } label: {
                    Image(systemName: library.isFavorite(detail.id) ? "heart.fill" : "heart")
                        .foregroundStyle(library.isFavorite(detail.id) ? .orange : .primary)
                }
                .accessibilityLabel(library.isFavorite(detail.id) ? "Retirer de Ma liste" : "Ajouter à Ma liste")
            }
        }
        .sheet(isPresented: $showsWatchOptions) {
            WatchOptionsSheet(anime: detail)
        }
        .task(id: anime.id) {
            library.registerVisit(detail)
            await loadDetail()
            await loadSynopsis()
        }
    }

    // MARK: - Bannière

    private var banner: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .overlay {
                    AsyncImage(url: detail.bannerURL ?? detail.coverURL) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            LinearGradient(
                                colors: [Color.orange.opacity(0.8), Color.pink.opacity(0.55)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        }
                    }
                }
                .frame(height: 200)
                .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.85)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(detail.title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if let secondary = detail.secondaryTitle {
                    Text(secondary)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                }
            }
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 16)
    }

    // MARK: - Titre et note

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(detail.title)
                    .font(.title3.bold())
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let score = detail.scoreValue {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                        Text(String(format: "%.1f", score))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.15), in: Capsule())
                }
            }

            if let next = detail.nextEpisodeLabel {
                Label(next, systemImage: "clock.badge")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Actions

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                showsWatchOptions = true
            } label: {
                Label("Regarder", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button {
                library.toggleFavorite(detail)
            } label: {
                Label(
                    library.isFavorite(detail.id) ? "Dans ma liste" : "Ma liste",
                    systemImage: library.isFavorite(detail.id) ? "heart.fill" : "heart"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            if let trailer = detail.trailerURL {
                ShareLink(item: trailer) {
                    Image(systemName: "square.and.arrow.up")
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityLabel("Partager le lien de la bande-annonce")
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Métadonnées

    private var metadata: some View {
        VStack(spacing: 0) {
            metaRow("Format", value: detail.formatLabel, symbol: "tv")
            Divider()
            metaRow("Épisodes", value: detail.episodeLabel, symbol: "rectangle.stack")
            Divider()
            metaRow("Durée", value: detail.durationLabel, symbol: "clock")
            Divider()
            metaRow("Statut", value: detail.statusLabel, symbol: "dot.radiowaves.left.and.right")
            if let season = detail.seasonLabel {
                Divider()
                metaRow("Saison", value: season, symbol: "calendar")
            }
            Divider()
            metaRow("Studio", value: detail.studioLabel, symbol: "building.2")
        }
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }

    private func metaRow(_ title: String, value: String, symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(.orange)
                .frame(width: 22)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Genres

    @ViewBuilder
    private var genres: some View {
        if !detail.genres.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(detail.genres, id: \.self) { genre in
                        Text(genre)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.orange.opacity(0.14), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Synopsis

    private var synopsisBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Synopsis")
                .font(.title3.bold())

            if isLoadingSynopsis {
                ProgressView("Traduction du synopsis…")
                    .tint(.orange)
            } else if let frenchSynopsis, !frenchSynopsis.isEmpty {
                Text(frenchSynopsis)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Traduction automatique · source : AniList")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let summary = detail.summary {
                Text(summary)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                if let synopsisError {
                    Text(synopsisError)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Aucun synopsis n’est disponible pour cet animé.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Où regarder

    private var watchBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Où regarder")
                .font(.title3.bold())

            let sites = OfficialPlatform.streamingSites(for: detail)
            let links = detail.externalLinks.filter { OfficialPlatform.isStreaming($0) }

            if sites.isEmpty && links.isEmpty {
                Text("Aucune plateforme de streaming n’est répertoriée par AniList pour ce titre.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(sites) { site in
                    Button {
                        openURL(site.firstURL)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "play.tv")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(site.site)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(site.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(links) { link in
                    Button {
                        if let url = link.url { openURL(url) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "safari")
                                .foregroundStyle(.orange)
                            Text(link.site)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            if let trailer = detail.trailerURL {
                Button {
                    openURL(trailer)
                } label: {
                    Label("Voir la bande-annonce", systemImage: "film")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Épisodes

    @ViewBuilder
    private var episodesBlock: some View {
        let rows = episodeRows
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Épisodes")
                    .font(.title3.bold())

                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        Button {
                            if let url = row.url { openURL(url) }
                        } label: {
                            episodeRow(row)
                        }
                        .buttonStyle(.plain)
                        .disabled(row.url == nil)

                        if row.id != rows.last?.id {
                            Divider()
                        }
                    }
                }
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 16)
        }
    }

    private func episodeRow(_ row: EpisodeRow) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.orange.opacity(0.16))
                if let thumbnail = row.thumbnail {
                    AsyncImage(url: thumbnail) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            Image(systemName: "play.rectangle")
                                .foregroundStyle(.orange)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    Image(systemName: "play.rectangle")
                        .foregroundStyle(.orange)
                }
            }
            .frame(width: 92, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 3) {
                Text(row.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let site = row.site {
                    Text(site)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            Image(systemName: row.url == nil ? "lock" : "play.circle.fill")
                .font(.title3)
                .foregroundStyle(row.url == nil ? Color.secondary : Color.orange)
        }
        .padding(10)
        .contentShape(Rectangle())
        .accessibilityLabel(row.title)
    }

    // MARK: - Copier le titre

    private var copyTitleButton: some View {
        Button {
            UIPasteboard.general.string = detail.title
            didCopyTitle = true
        } label: {
            Label(
                didCopyTitle ? "Titre copié" : "Copier le titre",
                systemImage: didCopyTitle ? "checkmark.circle.fill" : "doc.on.doc"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.orange)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }

    // MARK: - Données

    private var episodeRows: [EpisodeRow] {
        if !detail.streamingEpisodes.isEmpty {
            return detail.streamingEpisodes.enumerated().map { index, episode in
                EpisodeRow(
                    id: episode.id,
                    number: index + 1,
                    title: episode.title,
                    thumbnail: episode.thumbnailURL,
                    url: episode.url,
                    site: episode.site
                )
            }
        }
        guard let count = detail.episodes, count > 0 else { return [] }
        return (1...min(count, 60)).map { number in
            EpisodeRow(
                id: "episode-\(number)",
                number: number,
                title: "Épisode \(number)",
                thumbnail: nil,
                url: nil,
                site: nil
            )
        }
    }

    private func loadDetail() async {
        guard let refreshed = try? await AniListService.shared.detail(id: anime.id) else { return }
        detail = refreshed
    }

    private func loadSynopsis() async {
        guard let source = detail.summary, !source.isEmpty else {
            synopsisError = "Aucun synopsis n’est disponible pour cet animé."
            return
        }
        isLoadingSynopsis = true
        defer { isLoadingSynopsis = false }
        do {
            frenchSynopsis = try await FrenchSynopsisTranslator.translate(
                source,
                cacheKey: "synopsis-fr-anilist-\(anime.id)"
            )
        } catch is CancellationError {
            return
        } catch {
            synopsisError = "La traduction automatique est indisponible : le synopsis est affiché en anglais."
        }
    }
}

private struct EpisodeRow: Identifiable {
    let id: String
    let number: Int
    let title: String
    let thumbnail: URL?
    let url: URL?
    let site: String?
}

/// Feuille « Regarder » : toutes les sources connues pour un animé.
struct WatchOptionsSheet: View {
    let anime: Anime

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var didCopyTitle = false

    private var sites: [StreamingSite] {
        OfficialPlatform.streamingSites(for: anime)
    }

    private var officialLinks: [AnimeLink] {
        anime.externalLinks.filter { OfficialPlatform.isStreaming($0) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sites) { site in
                        Button {
                            openURL(site.firstURL)
                        } label: {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(site.site)
                                    Text(site.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: "play.tv")
                            }
                        }
                    }

                    ForEach(officialLinks) { link in
                        Button {
                            if let url = link.url { openURL(url) }
                        } label: {
                            Label(link.site, systemImage: "safari")
                        }
                    }

                    if sites.isEmpty && officialLinks.isEmpty {
                        Text("Aucune plateforme de streaming n’est répertoriée par AniList pour ce titre.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Plateformes officielles")
                } footer: {
                    Text("La disponibilité du titre et un éventuel abonnement dépendent de chaque plateforme.")
                }

                Section {
                    Button {
                        UIPasteboard.general.string = anime.title
                        didCopyTitle = true
                    } label: {
                        Label(
                            didCopyTitle ? "Titre copié" : "Copier le titre",
                            systemImage: didCopyTitle ? "checkmark.circle.fill" : "doc.on.doc"
                        )
                    }
                }
            }
            .navigationTitle("Regarder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}
