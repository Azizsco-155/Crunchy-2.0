import Foundation
import SwiftUI

/// Une œuvre libre de droits (open movie) que le lecteur intégré peut diffuser.
struct OpenMovie: Identifiable, Hashable {
    enum Tone: String, Hashable {
        case meadow
        case ember
        case steel
    }

    let id: String
    let title: String
    let year: Int
    let creator: String
    let license: String
    let details: String
    let streamURL: URL
    let durationSeconds: Int
    let tone: Tone

    var sourceHost: String {
        streamURL.host ?? "source inconnue"
    }

    var durationLabel: String {
        let minutes = max(1, Int((Double(durationSeconds) / 60.0).rounded()))
        if durationSeconds < 120 {
            return "\(durationSeconds) s"
        }
        return "≈ \(minutes) min"
    }

    /// Seuls ces hôtes sont autorisés pour le lecteur intégré.
    static let allowedHosts = ["archive.org", "download.blender.org"]

    static func isAllowedStream(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased() else {
            return false
        }
        return allowedHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static let library: [OpenMovie] = [
        OpenMovie(
            id: "big-buck-bunny",
            title: "Big Buck Bunny",
            year: 2008,
            creator: "Blender Foundation",
            license: "CC BY 3.0",
            details: "Un lapin bien tranquille décide de se venger de trois rongeurs turbulents. Le premier open movie de la Blender Institute, pionnier du cinéma d'animation libre.",
            streamURL: URL(string: "https://archive.org/download/BigBuckBunny_124/Content/big_buck_bunny_720p_surround.mp4")!,
            durationSeconds: 596,
            tone: .meadow
        ),
        OpenMovie(
            id: "sintel-trailer",
            title: "Sintel — bande-annonce",
            year: 2010,
            creator: "Blender Foundation",
            license: "CC BY 3.0",
            details: "La bande-annonce 720p de Sintel, l'histoire d'une jeune femme solitaire à la recherche de son dragon. Un court aperçu parfait pour tester la lecture et le mode plein écran.",
            streamURL: URL(string: "https://download.blender.org/durian/trailer/sintel_trailer-720p.mp4")!,
            durationSeconds: 52,
            tone: .ember
        ),
        OpenMovie(
            id: "tears-of-steel",
            title: "Tears of Steel",
            year: 2012,
            creator: "Blender Foundation",
            license: "CC BY 3.0",
            details: "Amsterdam, un futur proche : un groupe de scientifiques tente de sauver le monde d'une invasion de robots. Premier film open source tourné en prise de vues réelles et effets numériques.",
            streamURL: URL(string: "https://download.blender.org/demo/movies/ToS/tears_of_steel_720p.mov")!,
            durationSeconds: 734,
            tone: .steel
        )
    ]
}

/// Description d'une source vidéo lisible dans le lecteur intégré.
struct PlayerSource: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let details: String
    let url: URL
    let badge: String
    let tone: OpenMovie.Tone

    init(movie: OpenMovie) {
        self.id = movie.id
        self.title = movie.title
        self.subtitle = "\(movie.year) · \(movie.creator)"
        self.details = movie.details
        self.url = movie.streamURL
        self.badge = movie.license
        self.tone = movie.tone
    }
}

extension OpenMovie.Tone {
    var gradientColors: [Color] {
        switch self {
        case .meadow:
            return [Color.green.opacity(0.9), Color.teal.opacity(0.8)]
        case .ember:
            return [Color.orange.opacity(0.95), Color.pink.opacity(0.75)]
        case .steel:
            return [Color.blue.opacity(0.9), Color.indigo.opacity(0.85)]
        }
    }
}
