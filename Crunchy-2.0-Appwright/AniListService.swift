import Foundation

// MARK: - Client GraphQL

enum AniListError: LocalizedError {
    case invalidResponse
    case rateLimited
    case serviceUnavailable
    case requestFailed
    case decodingFailed
    case notFound

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "La réponse d’AniList est invalide. Réessayez dans un instant."
        case .rateLimited:
            return "AniList reçoit trop de requêtes en ce moment. Patientez quelques secondes puis réessayez."
        case .serviceUnavailable:
            return "AniList est temporairement indisponible. Réessayez plus tard."
        case .requestFailed:
            return "Impossible de joindre AniList. Vérifiez votre connexion Internet."
        case .decodingFailed:
            return "Impossible de lire les données d’AniList."
        case .notFound:
            return "Cet animé n’est plus référencé par AniList."
        }
    }
}

/// Client HTTP minimal pour l'API GraphQL d'AniList.
struct AniListClient {
    static let shared = AniListClient()

    private let endpoint = URL(string: "https://graphql.anilist.co")!

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    func execute(_ query: String, variables: [String: Any] = [:]) async throws -> Data {
        var payload: [String: Any] = ["query": query]
        if !variables.isEmpty { payload["variables"] = variables }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Crunchy/2.0 (iOS; SwiftUI)", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AniListError.requestFailed
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AniListError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            break
        case 429:
            throw AniListError.rateLimited
        case 500...599:
            throw AniListError.serviceUnavailable
        default:
            throw AniListError.invalidResponse
        }

        // AniList répond parfois en 200 avec un tableau « errors ».
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let errors = json["errors"] as? [[String: Any]],
           !errors.isEmpty {
            throw AniListError.invalidResponse
        }

        return data
    }
}

// MARK: - DTO de décodage

private struct GraphQLEnvelope<Payload: Decodable>: Decodable {
    let data: Payload
}

struct MediaDTO: Decodable {
    struct Titles: Decodable {
        let romaji: String?
        let english: String?
        let native: String?
    }

    struct Cover: Decodable {
        let extraLarge: String?
        let large: String?
        let color: String?
    }

    struct StudioNode: Decodable {
        let name: String
    }

    struct StudioConnection: Decodable {
        let nodes: [StudioNode]
    }

    struct Trailer: Decodable {
        let id: String?
        let site: String?

        /// AniList n'expose plus d'URL directe : on la reconstruit depuis l'identifiant YouTube/Dailymotion.
        var resolvedURL: URL? {
            guard let id, !id.isEmpty else { return nil }
            switch (site ?? "youtube").lowercased() {
            case "youtube":
                return URL(string: "https://www.youtube.com/watch?v=\(id)")
            case "dailymotion":
                return URL(string: "https://www.dailymotion.com/video/\(id)")
            default:
                return nil
            }
        }
    }

    struct Link: Decodable {
        let site: String
        let url: String
        let type: String?
        let icon: String?
        let color: String?
    }

    struct Episode: Decodable {
        let title: String?
        let site: String?
        let url: String
        let thumbnail: String?
    }

    struct NextAiring: Decodable {
        let episode: Int?
        let timeUntilAiring: Int?
    }

    let id: Int
    let idMal: Int?
    let title: Titles
    let description: String?
    let coverImage: Cover?
    let bannerImage: String?
    let episodes: Int?
    let duration: Int?
    let genres: [String]?
    let averageScore: Int?
    let popularity: Int?
    let format: String?
    let status: String?
    let season: String?
    let seasonYear: Int?
    let studios: StudioConnection?
    let trailer: Trailer?
    let externalLinks: [Link]?
    let streamingEpisodes: [Episode]?
    let nextAiringEpisode: NextAiring?

    func makeAnime() -> Anime {
        let resolvedTitle = [title.english, title.romaji, title.native]
            .compactMap { $0 }
            .first { !$0.isEmpty } ?? "Sans titre"

        return Anime(
            id: id,
            idMal: idMal,
            title: resolvedTitle,
            romaji: title.romaji ?? resolvedTitle,
            english: title.english,
            native: title.native,
            summary: description.map(TextSanitizer.plainText),
            coverURL: TextSanitizer.url(coverImage?.extraLarge ?? coverImage?.large),
            bannerURL: TextSanitizer.url(bannerImage),
            episodes: episodes,
            duration: duration,
            genres: genres ?? [],
            averageScore: averageScore,
            popularity: popularity,
            format: format,
            status: status,
            season: season,
            seasonYear: seasonYear,
            studios: (studios?.nodes ?? []).map(\.name),
            trailerURL: trailer?.resolvedURL,
            externalLinks: (externalLinks ?? []).map {
                AnimeLink(site: $0.site, urlString: $0.url, type: $0.type, iconURL: TextSanitizer.url($0.icon))
            },
            streamingEpisodes: (streamingEpisodes ?? []).compactMap { episode in
                guard let site = episode.site, !site.isEmpty else { return nil }
                return AnimeStreamingEpisode(
                    title: episode.title ?? "Épisode",
                    site: site,
                    urlString: episode.url,
                    thumbnailURL: TextSanitizer.url(episode.thumbnail)
                )
            },
            nextEpisode: nextAiringEpisode?.episode,
            nextEpisodeTime: nextAiringEpisode?.timeUntilAiring
        )
    }
}

private struct SearchPageDTO: Decodable {
    struct PageInfo: Decodable {
        let total: Int
        let hasNextPage: Bool
    }

    let pageInfo: PageInfo
    let media: [MediaDTO]
}

private struct SearchDTO: Decodable {
    let page: SearchPageDTO
}

private struct DetailDTO: Decodable {
    let media: MediaDTO?
}

private struct HomeDTO: Decodable {
    struct PageDTO: Decodable {
        let media: [MediaDTO]
    }

    let trending: PageDTO
    let popular: PageDTO
    let seasonal: PageDTO
    let topRated: PageDTO
    let airing: PageDTO
    let movies: PageDTO
}

// MARK: - Service

struct HomeSections {
    var trending: [Anime] = []
    var popular: [Anime] = []
    var seasonal: [Anime] = []
    var topRated: [Anime] = []
    var airing: [Anime] = []
    var movies: [Anime] = []

    var hero: [Anime] { Array(trending.prefix(5)) }
    var isEmpty: Bool {
        trending.isEmpty && popular.isEmpty && seasonal.isEmpty && topRated.isEmpty && airing.isEmpty && movies.isEmpty
    }
}

struct SearchResult {
    var anime: [Anime] = []
    var total: Int = 0
    var hasNextPage: Bool = false
}

struct AniListService {
    static let shared = AniListService()

    private let client = AniListClient.shared

    private static let mediaFields = """
    id
    idMal
    title { romaji english native }
    description(asHtml: false)
    coverImage { extraLarge large color }
    bannerImage
    episodes
    duration
    genres
    averageScore
    popularity
    format
    status
    season
    seasonYear
    studios(isMain: true) { nodes { name } }
    trailer { id site }
    externalLinks { site url type icon color }
    streamingEpisodes { title url site thumbnail }
    nextAiringEpisode { episode timeUntilAiring }
    """

    /// Une seule requête récupère toutes les rubriques de l'accueil.
    func fetchHome() async throws -> HomeSections {
        let (season, year) = AniListService.currentSeason()
        let fields = AniListService.mediaFields
        let query = """
        query {
          trending: Page(page: 1, perPage: 12) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false) { \(fields) } }
          popular: Page(page: 1, perPage: 12) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false) { \(fields) } }
          seasonal: Page(page: 1, perPage: 12) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false, season: \(season), seasonYear: \(year)) { \(fields) } }
          topRated: Page(page: 1, perPage: 12) { media(type: ANIME, sort: SCORE_DESC, isAdult: false) { \(fields) } }
          airing: Page(page: 1, perPage: 12) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false, status: RELEASING) { \(fields) } }
          movies: Page(page: 1, perPage: 12) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false, format: MOVIE) { \(fields) } }
        }
        """

        let data = try await client.execute(query)
        let envelope = try decode(HomeDTO.self, from: data)
        return HomeSections(
            trending: envelope.trending.media.map { $0.makeAnime() },
            popular: envelope.popular.media.map { $0.makeAnime() },
            seasonal: envelope.seasonal.media.map { $0.makeAnime() },
            topRated: envelope.topRated.media.map { $0.makeAnime() },
            airing: envelope.airing.media.map { $0.makeAnime() },
            movies: envelope.movies.media.map { $0.makeAnime() }
        )
    }

    func search(text: String, genre: AniListGenre?, format: AniListFormat?, page: Int = 1) async throws -> SearchResult {
        let fields = AniListService.mediaFields
        let query = """
        query ($search: String, $genre: [String], $format: MediaFormat, $page: Int, $perPage: Int) {
          page: Page(page: $page, perPage: $perPage) {
            pageInfo { total hasNextPage }
            media(type: ANIME, isAdult: false, search: $search, genre_in: $genre, format: $format, sort: POPULARITY_DESC) { \(fields) }
          }
        }
        """

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let variables: [String: Any] = [
            "search": trimmed.isEmpty ? NSNull() : trimmed,
            "genre": genre.map { [$0.rawValue] } ?? NSNull(),
            "format": format?.rawValue ?? NSNull(),
            "page": page,
            "perPage": 20
        ]

        let data = try await client.execute(query, variables: variables)
        let envelope = try decode(SearchDTO.self, from: data)
        return SearchResult(
            anime: envelope.page.media.map { $0.makeAnime() },
            total: envelope.page.pageInfo.total,
            hasNextPage: envelope.page.pageInfo.hasNextPage
        )
    }

    func detail(id: Int) async throws -> Anime {
        let fields = AniListService.mediaFields
        let query = """
        query ($id: Int) {
          media: Media(id: $id, type: ANIME) { \(fields) }
        }
        """
        let data = try await client.execute(query, variables: ["id": id])
        let envelope = try decode(DetailDTO.self, from: data)
        guard let media = envelope.media else { throw AniListError.notFound }
        return media.makeAnime()
    }

    private func decode<Payload: Decodable>(_ type: Payload.Type, from data: Data) throws -> Payload {
        do {
            return try JSONDecoder().decode(GraphQLEnvelope<Payload>.self, from: data).data
        } catch {
            throw AniListError.decodingFailed
        }
    }

    static func currentSeason(date: Date = Date()) -> (season: String, year: Int) {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.month, .year], from: date)
        let month = components.month ?? 1
        let year = components.year ?? Calendar.current.component(.year, from: date)
        switch month {
        case 12:
            return ("WINTER", year)
        case 1, 2:
            return ("WINTER", year - 1)
        case 3...5:
            return ("SPRING", year)
        case 6...8:
            return ("SUMMER", year)
        default:
            return ("FALL", year)
        }
    }
}

// MARK: - Filtres

enum AniListGenre: String, CaseIterable, Identifiable {
    case action = "Action"
    case adventure = "Adventure"
    case comedy = "Comedy"
    case drama = "Drama"
    case ecchi = "Ecchi"
    case fantasy = "Fantasy"
    case horror = "Horror"
    case mahouShoujo = "Mahou Shoujo"
    case mecha = "Mecha"
    case music = "Music"
    case mystery = "Mystery"
    case psychological = "Psychological"
    case romance = "Romance"
    case sciFi = "Sci-Fi"
    case sliceOfLife = "Slice of Life"
    case sports = "Sports"
    case supernatural = "Supernatural"
    case thriller = "Thriller"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .action: return "Action"
        case .adventure: return "Aventure"
        case .comedy: return "Comédie"
        case .drama: return "Drame"
        case .ecchi: return "Ecchi"
        case .fantasy: return "Fantaisie"
        case .horror: return "Horreur"
        case .mahouShoujo: return "Mahou Shoujo"
        case .mecha: return "Mecha"
        case .music: return "Musique"
        case .mystery: return "Mystère"
        case .psychological: return "Psychologique"
        case .romance: return "Romance"
        case .sciFi: return "Science-fiction"
        case .sliceOfLife: return "Slice of Life"
        case .sports: return "Sport"
        case .supernatural: return "Surnaturel"
        case .thriller: return "Thriller"
        }
    }
}

enum AniListFormat: String, CaseIterable, Identifiable {
    case tv = "TV"
    case tvShort = "TV_SHORT"
    case movie = "MOVIE"
    case ova = "OVA"
    case ona = "ONA"
    case special = "SPECIAL"

    var id: String { rawValue }
    var title: String { CatalogLabels.format(rawValue) }
}

// MARK: - Nettoyage du texte

enum TextSanitizer {
    static func plainText(_ raw: String) -> String {
        var text = raw
        text = text.replacingOccurrences(of: "<br />", with: "\n")
        text = text.replacingOccurrences(of: "<br/>", with: "\n")
        text = text.replacingOccurrences(of: "<br>", with: "\n")
        text = text.replacingOccurrences(of: "</p>", with: "\n\n")
        text = text.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "&quot;", with: "\"")
        text = text.replacingOccurrences(of: "&#039;", with: "'")
        text = text.replacingOccurrences(of: "&apos;", with: "'")
        text = text.replacingOccurrences(of: "&lt;", with: "<")
        text = text.replacingOccurrences(of: "&gt;", with: ">")
        text = text.replacingOccurrences(of: "&nbsp;", with: " ")
        text = text.replacingOccurrences(of: "&amp;", with: "&")
        while text.contains("\n\n\n") {
            text = text.replacingOccurrences(of: "\n\n\n", with: "\n\n")
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func url(_ raw: String?) -> URL? {
        guard let raw, !raw.isEmpty else { return nil }
        return URL(string: raw)
    }
}
