import Foundation

/// Liens vers des fournisseurs officiels recensés par AniList.
/// Les URL sont toujours ouvertes dans le service externe; aucun flux n'est relayé.
enum OfficialPlatform {
    private static let knownHosts: Set<String> = [
        "crunchyroll.com", "netflix.com", "primevideo.com", "amazon.com",
        "disneyplus.com", "youtube.com", "youtu.be", "hulu.com", "hidive.com",
        "hidive.co", "funimation.com", "max.com", "hbonow.com", "iq.com",
        "tubitv.com", "pluto.tv", "viki.com", "bilibili.tv", "paramountplus.com",
        "peacocktv.com", "sonypictures.com", "crave.ca", "canalplus.com",
        "animationdigitalnetwork.fr", "adn.tv", "viu.com"
    ]

    static func isStreaming(_ link: AnimeLink) -> Bool {
        guard let url = link.url,
              url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased() else { return false }
        return knownHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// Regroupe les épisodes et conserve uniquement les URL HTTPS de plateformes reconnues.
    static func streamingSites(for anime: Anime) -> [StreamingSite] {
        var order: [String] = []
        var counts: [String: Int] = [:]
        var firstURL: [String: URL] = [:]

        for episode in anime.streamingEpisodes {
            guard let url = episode.url,
                  url.scheme?.lowercased() == "https",
                  let host = url.host?.lowercased(),
                  knownHosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else {
                continue
            }
            if counts[episode.site] == nil {
                order.append(episode.site)
                firstURL[episode.site] = url
            }
            counts[episode.site, default: 0] += 1
        }

        return order.compactMap { site in
            guard let url = firstURL[site] else { return nil }
            return StreamingSite(site: site, episodeCount: counts[site] ?? 0, firstURL: url)
        }
    }
}
