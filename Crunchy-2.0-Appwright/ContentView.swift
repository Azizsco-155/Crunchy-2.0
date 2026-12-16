import SwiftUI

enum AppTab: Hashable {
    case home
    case discover
    case list
    case player
    case settings
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .home
    @State private var browse = BrowseState()
    @State private var library = LibraryStore()

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Accueil", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack {
                    HomeView(selectedTab: $selectedTab)
                        .animeDestination()
                }
            }

            Tab("Explorer", systemImage: "square.grid.2x2.fill", value: AppTab.discover) {
                NavigationStack {
                    DiscoverView()
                        .animeDestination()
                }
            }

            Tab("Ma liste", systemImage: "heart.fill", value: AppTab.list) {
                NavigationStack {
                    MyListView()
                        .animeDestination()
                }
            }

            Tab("Lecteur", systemImage: "play.rectangle.fill", value: AppTab.player) {
                NavigationStack {
                    PlayerLibraryView()
                        .animeDestination()
                }
            }

            Tab("Réglages", systemImage: "gearshape.fill", value: AppTab.settings) {
                NavigationStack {
                    SettingsView()
                        .animeDestination()
                }
            }
        }
        .tint(.orange)
        .preferredColorScheme(.dark)
        .environment(browse)
        .environment(library)
    }
}

extension View {
    /// Destination partagée par tous les onglets pour la fiche d'un animé.
    func animeDestination() -> some View {
        navigationDestination(for: Anime.self) { anime in
            AnimeDetailView(anime: anime)
        }
    }
}
