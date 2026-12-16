import Foundation

struct Anime: Decodable, Identifiable {
    let malID: Int
    let title: String
    let titleEnglish: String?
    let synopsis: String?
    let episodes: Int?
    let year: Int?
    let genres: [AnimeGenre]
    let images: AnimeImages

    var id: Int { malID }
    var displayTitle: String {
        if let titleEnglish, !titleEnglish.isEmpty { return titleEnglish }
        return title
    }
    var genreSummary: String {
        let names = genres.prefix(2).map(\.name)
        return names.isEmpty ? "Genre non précisé" : names.joined(separator: " · ")
    }
    var posterURL: URL? {
        URL(string: images.jpg.largeImageURL ?? images.webp.imageURL ?? images.jpg.imageURL ?? "")
    }

    enum CodingKeys: String, CodingKey {
        case malID = "mal_id"
        case title
        case titleEnglish = "title_english"
        case synopsis
        case episodes
        case year
        case genres
        case images
    }
}

struct AnimeGenre: Decodable {
    let name: String
}

struct AnimeImages: Decodable {
    let jpg: AnimeImageVariant
    let webp: AnimeImageVariant
}

struct AnimeImageVariant: Decodable {
    let imageURL: String?
    let largeImageURL: String?

    enum CodingKeys: String, CodingKey {
        case imageURL = "image_url"
        case largeImageURL = "large_image_url"
    }
}

private struct AnimeSearchResponse: Decodable {
    let data: [Anime]
}

struct AnimeGenreFilter: Identifiable {
    let title: String
    let apiID: Int?
    var id: String { title }

    static let all: [AnimeGenreFilter] = [
        AnimeGenreFilter(title: "Tout", apiID: nil),
        AnimeGenreFilter(title: "Aventure", apiID: 2),
        AnimeGenreFilter(title: "Fantaisie", apiID: 10),
        AnimeGenreFilter(title: "Drame", apiID: 8),
        AnimeGenreFilter(title: "Science-fiction", apiID: 24)
    ]
}

enum AnimeCatalogError: LocalizedError {
    case invalidResponse
    case rateLimited
    case serviceUnavailable
    case requestFailed

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "La réponse du catalogue est invalide. Réessayez dans un instant."
        case .rateLimited:
            return "Le catalogue reçoit trop de demandes. Patientez quelques secondes avant de réessayer."
        case .serviceUnavailable:
            return "Le catalogue est temporairement indisponible. Réessayez plus tard."
        case .requestFailed:
            return "Impossible de joindre le catalogue. Vérifiez votre connexion Internet."
        }
    }
}

struct AnimeCatalogService {
    private let baseURL = URL(string: "https://api.jikan.moe/v4/anime")!

    func fetchAnime(query: String, genreID: Int?) async throws -> [Anime] {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "limit", value: "20"),
            URLQueryItem(name: "order_by", value: "popularity"),
            URLQueryItem(name: "sort", value: "asc"),
            URLQueryItem(name: "sfw", value: "true")
        ]
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedQuery.isEmpty {
            items.append(URLQueryItem(name: "q", value: trimmedQuery))
        }
        if let genreID {
            items.append(URLQueryItem(name: "genres", value: String(genreID)))
        }
        components.queryItems = items

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AnimeCatalogError.requestFailed
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AnimeCatalogError.invalidResponse
        }
        switch httpResponse.statusCode {
        case 200:
            break
        case 429:
            throw AnimeCatalogError.rateLimited
        case 500...599:
            throw AnimeCatalogError.serviceUnavailable
        default:
            throw AnimeCatalogError.invalidResponse
        }

        do {
            return try JSONDecoder().decode(AnimeSearchResponse.self, from: data).data
        } catch {
            throw AnimeCatalogError.invalidResponse
        }
    }
}

struct AnimeStreamingLink: Identifiable {
    let name: String
    let url: URL
    var id: String { url.absoluteString }
}

private struct AnimeStreamingResponse: Decodable {
    let data: [AnimeStreamingLinkRecord]
}

private struct AnimeStreamingLinkRecord: Decodable {
    let name: String
    let url: String
}

struct AnimeStreamingService {
    // Only surface links on recognized provider domains; never embed or proxy their video streams.
    private let allowedDomains = [
        "crunchyroll.com", "netflix.com", "primevideo.com", "amazon.com",
        "disneyplus.com", "youtube.com", "youtu.be", "apple.com",
        "bilibili.tv", "iq.com", "tubitv.com", "pluto.tv", "viu.com",
        "canalplus.com", " ADN.com"
    ]

    func fetchOfficialLinks(animeID: Int) async throws -> [AnimeStreamingLink] {
        let url = URL(string: "https://api.jikan.moe/v4/anime/\(animeID)/streaming")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
            throw AnimeCatalogError.serviceUnavailable
        }
        let records = try JSONDecoder().decode(AnimeStreamingResponse.self, from: data).data
        return records.compactMap { record in
            guard let url = URL(string: record.url), url.scheme == "https",
                  let host = url.host?.lowercased(),
                  allowedDomains.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else {
                return nil
            }
            return AnimeStreamingLink(name: record.name, url: url)
        }
    }
}

private struct MyMemoryTranslationResponse: Decodable {
    struct Translation: Decodable {
        let translatedText: String
    }
    let responseStatus: Int
    let responseData: Translation

    enum CodingKeys: String, CodingKey {
        case responseStatus
        case responseData
    }
}

enum FrenchSynopsisTranslator {
    static func translate(_ text: String, cacheKey: String) async throws -> String {
        if let cached = UserDefaults.standard.string(forKey: cacheKey), !cached.isEmpty {
            return cached
        }

        let chunks = split(text, maximumUTF8Bytes: 420)
        var translatedChunks: [String] = []
        for chunk in chunks {
            try Task.checkCancellation()
            translatedChunks.append(try await translateChunk(chunk))
        }
        let result = translatedChunks.joined(separator: " ")
        UserDefaults.standard.set(result, forKey: cacheKey)
        return result
    }

    private static func translateChunk(_ text: String) async throws -> String {
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "langpair", value: "en|fr")
        ]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
            throw AnimeCatalogError.serviceUnavailable
        }
        let decoded = try JSONDecoder().decode(MyMemoryTranslationResponse.self, from: data)
        guard decoded.responseStatus == 200, !decoded.responseData.translatedText.isEmpty else {
            throw AnimeCatalogError.serviceUnavailable
        }
        return decoded.responseData.translatedText
    }

    private static func split(_ text: String, maximumUTF8Bytes: Int) -> [String] {
        var chunks: [String] = []
        var current = ""
        for word in text.split(whereSeparator: \.isWhitespace) {
            let value = String(word)
            let candidate = current.isEmpty ? value : current + " " + value
            if candidate.utf8.count > maximumUTF8Bytes && !current.isEmpty {
                chunks.append(current)
                current = value
            } else {
                current = candidate
            }
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }
}
