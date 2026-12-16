import Foundation

/// Un animé du catalogue AniList.
struct Anime: Identifiable, Hashable, Codable {
    let id: Int
    let idMal: Int?
    let title: String
    let romaji: String
    let english: String?
    let native: String?
    let summary: String?
    let coverURL: URL?
    let bannerURL: URL?
    let episodes: Int?
    let duration: Int?
    let genres: [String]
    let averageScore: Int?
    let popularity: Int?
    let format: String?
    let status: String?
    let season: String?
    let seasonYear: Int?
    let studios: [String]
    let trailerURL: URL?
    let externalLinks: [AnimeLink]
    let streamingEpisodes: [AnimeStreamingEpisode]
    let nextEpisode: Int?
    let nextEpisodeTime: Int?

    var secondaryTitle: String? {
        for candidate in [native, english, romaji] {
            if let candidate, candidate != title { return candidate }
        }
        return nil
    }

    var scoreValue: Double? {
        guard let averageScore else { return nil }
        return Double(averageScore) / 10.0
    }

    var scoreLabel: String {
        guard let scoreValue else { return "—" }
        return String(format: "%.1f", scoreValue)
    }

    var formatLabel: String { CatalogLabels.format(format) }
    var statusLabel: String { CatalogLabels.status(status) }
    var durationLabel: String { duration.map { "\($0) min" } ?? "—" }

    var episodeLabel: String {
        guard let episodes else { return "—" }
        return episodes == 1 ? "1 épisode" : "\(episodes) épisodes"
    }

    var seasonLabel: String? {
        guard let season else { return nil }
        let name = CatalogLabels.season(season)
        if let seasonYear { return "\(name) \(seasonYear)" }
        return name
    }

    var studioLabel: String { studios.first ?? "—" }

    var nextEpisodeLabel: String? {
        guard let nextEpisode, let nextEpisodeTime else { return nil }
        return "Épisode \(nextEpisode) dans \(Anime.formatCountdown(nextEpisodeTime))"
    }

    static func formatCountdown(_ seconds: Int) -> String {
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if days > 0 { return "\(days) j" }
        if hours > 0 { return "\(hours) h \(minutes) min" }
        return "\(max(1, minutes)) min"
    }
}

/// Un lien externe vers un site lié à l animé (plateforme, site officiel…).
struct AnimeLink: Identifiable, Hashable, Codable {
    let site: String
    let urlString: String
    let type: String?
    let iconURL: URL?

    var id: String { urlString }
    var url: URL? {
        guard let url = URL(string: urlString), url.scheme?.lowercased() == "https" else { return nil }
        return url
    }
}

/// Un épisode proposé en streaming légal par AniList.
struct AnimeStreamingEpisode: Identifiable, Hashable, Codable {
    let title: String
    let site: String
    let urlString: String
    let thumbnailURL: URL?

    var id: String { urlString }
    var url: URL? {
        guard let url = URL(string: urlString), url.scheme?.lowercased() == "https" else { return nil }
        return url
    }
}

/// Regroupement des épisodes de streaming légal par plateforme.
struct StreamingSite: Identifiable, Hashable {
    let site: String
    let episodeCount: Int
    let firstURL: URL

    var id: String { site }
    var subtitle: String {
        episodeCount == 1 ? "1 épisode" : "\(episodeCount) épisodes"
    }
}

/// Libellés français pour les valeurs brutes d'AniList.
enum CatalogLabels {
    static func format(_ value: String?) -> String {
        switch value {
        case "TV": return "Série TV"
        case "TV_SHORT": return "Format court"
        case "MOVIE": return "Film"
        case "SPECIAL": return "Spécial"
        case "OVA": return "OVA"
        case "ONA": return "ONA"
        case "MUSIC": return "Musique"
        default: return value ?? "—"
        }
    }

    static func status(_ value: String?) -> String {
        switch value {
        case "FINISHED": return "Terminé"
        case "RELEASING": return "En cours"
        case "NOT_YET_RELEASED": return "Bientôt"
        case "CANCELLED": return "Annulé"
        case "HIATUS": return "Interrompu"
        default: return value ?? "—"
        }
    }

    static func season(_ value: String) -> String {
        switch value {
        case "WINTER": return "Hiver"
        case "SPRING": return "Printemps"
        case "SUMMER": return "Été"
        case "FALL": return "Automne"
        default: return value
        }
    }
}
