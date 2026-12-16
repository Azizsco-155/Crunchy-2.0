import SwiftUI

/// Vignette verticale d'un animé (affiche, note, bouton « Ma liste »).
struct PosterTile: View {
    let anime: Anime

    @Environment(LibraryStore.self) private var library

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                poster

                if let score = anime.scoreValue {
                    Text(String(format: "%.1f", score))
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.72), in: Capsule())
                        .foregroundStyle(.white)
                        .padding(6)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(alignment: .topTrailing) { favoriteButton }

            Text(anime.title)
                .font(.caption)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var poster: some View {
        Color.clear
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                AsyncImage(url: anime.coverURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder(symbol: "photo")
                    case .empty:
                        placeholder(symbol: "sparkles")
                    @unknown default:
                        placeholder(symbol: "photo")
                    }
                }
            }
            .clipped()
            .frame(maxWidth: .infinity)
    }

    private func placeholder(symbol: String) -> some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                LinearGradient(
                    colors: [Color.orange.opacity(0.75), Color.pink.opacity(0.5)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.9))
            }
    }

    private var favoriteButton: some View {
        Button {
            library.toggleFavorite(anime)
        } label: {
            Image(systemName: library.isFavorite(anime.id) ? "heart.fill" : "heart")
                .font(.caption.weight(.bold))
                .foregroundStyle(library.isFavorite(anime.id) ? .orange : .primary)
                .frame(width: 28, height: 28)
                .background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .padding(8)
        .accessibilityLabel(library.isFavorite(anime.id) ? "Retirer de Ma liste" : "Ajouter à Ma liste")
    }
}

/// Rangée horizontale d'affiches.
struct AnimeRowSection: View {
    let title: String
    let anime: [Anime]
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.bold())
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(anime) { item in
                        NavigationLink(value: item) {
                            PosterTile(anime: item)
                                .frame(width: 118)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
            .scrollTargetLayout()
        }
    }
}

/// Bandeau « héros » de l'accueil, façon carousel.
struct HeroCarousel: View {
    let anime: [Anime]
    let onWatch: (Anime) -> Void

    var body: some View {
        TabView {
            ForEach(anime) { item in
                banner(item)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 400)
        .padding(.horizontal, 16)
    }

    private func banner(_ item: Anime) -> some View {
        ZStack(alignment: .bottomLeading) {
            // L'image est confinée à la taille du cadre : sinon `scaledToFill`
            // élargit le ZStack et le texte sort de l'écran.
            Color.clear
                .overlay {
                    AsyncImage(url: item.bannerURL ?? item.coverURL) { phase in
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
                .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.25), .black.opacity(0.9)],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 10) {
                Text(item.title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)

                if let summary = item.summary {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(3)
                }

                HStack(spacing: 10) {
                    Button {
                        onWatch(item)
                    } label: {
                        Label("Regarder", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)

                    NavigationLink(value: item) {
                        Label("Plus d'infos", systemImage: "info.circle")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 2)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

/// Filtre (genre, format) sous forme de pastille.
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(isSelected ? Color.orange : Color(.secondarySystemBackground))
                .foregroundStyle(isSelected ? Color.black : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
