import Foundation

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

/// Traduit automatiquement les synopsis AniList (anglais) en français.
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
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw TranslationError.unavailable
        }

        let decoded = try JSONDecoder().decode(MyMemoryTranslationResponse.self, from: data)
        guard decoded.responseStatus == 200, !decoded.responseData.translatedText.isEmpty else {
            throw TranslationError.unavailable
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

    enum TranslationError: LocalizedError {
        case unavailable

        var errorDescription: String? {
            "La traduction automatique est indisponible pour le moment."
        }
    }
}
