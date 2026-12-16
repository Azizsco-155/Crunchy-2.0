import SwiftUI

/// Onglet « Lecteur » : les seules vidéos que l'application diffuse en propre
/// sont des œuvres libres de droits (Blender Foundation).
struct PlayerLibraryView: View {
    @State private var selectedMovie: OpenMovie?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                header

                ForEach(OpenMovie.library) { movie in
                    Button {
                        selectedMovie = movie
                    } label: {
                        card(movie)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }

                Text("L'application diffuse en propre uniquement des œuvres libres de droits. Les autres titres s'ouvrent via les plateformes listées sur chaque fiche.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            }
            .padding(.vertical, 12)
        }
        .background(Color(.systemBackground))
        .navigationTitle("Lecteur")
        .fullScreenCover(item: $selectedMovie) { movie in
            PlayerView(source: PlayerSource(movie: movie))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Lecteur intégré")
                .font(.title2.bold())
            Text("Œuvres libres de droits · Blender Foundation")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
    }

    private func card(_ movie: OpenMovie) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(LinearGradient(colors: movie.tone.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
            }
            .frame(width: 116, height: 70)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("\(movie.year) · \(movie.durationLabel)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(movie.license)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.16), in: Capsule())
                    .foregroundStyle(.orange)
            }

            Spacer(minLength: 0)

            Image(systemName: "play.circle")
                .font(.title2)
                .foregroundStyle(.orange)
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityLabel("Lire \(movie.title)")
    }
}
