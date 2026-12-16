import SwiftUI

struct SettingsView: View {
    @Environment(LibraryStore.self) private var library

    @AppStorage("crunchy.autoplay") private var autoplay = true
    @AppStorage("crunchy.keepScreenAwake") private var keepScreenAwake = true

    @State private var showsClearListConfirmation = false
    @State private var showsClearHistoryConfirmation = false

    var body: some View {
        Form {
            Section {
                Toggle("Lecture automatique", isOn: $autoplay)
                Toggle("Écran allumé pendant la lecture", isOn: $keepScreenAwake)
            } header: {
                Text("Lecteur")
            } footer: {
                Text("Ces réglages s'appliquent au lecteur intégré de l'application.")
            }

            Section {
                LabeledContent("Catalogue", value: "AniList")
                LabeledContent("Version", value: "2.0")
            } header: {
                Text("À propos")
            } footer: {
                Text("Les fiches, genres, notes et plateformes de streaming proviennent de l'API GraphQL d'AniList. L'application ne contient aucun compte et ne demande aucune connexion.")
            }

            Section {
                Button("Vider Ma liste", role: .destructive) {
                    showsClearListConfirmation = true
                }
                Button("Effacer l'historique", role: .destructive) {
                    showsClearHistoryConfirmation = true
                }
            } header: {
                Text("Données")
            } footer: {
                Text("Ma liste et l'historique sont enregistrés uniquement sur cet appareil.")
            }

            Section {
                Text("L'application ne relaie aucun flux vidéo : les lecteurs communautaires proposés sur chaque fiche s'ouvrent dans le navigateur, et leur contenu reste sous la responsabilité de leurs éditeurs.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Lecteurs communautaires")
            }
        }
        .navigationTitle("Réglages")
        .confirmationDialog("Vider Ma liste ?", isPresented: $showsClearListConfirmation) {
            Button("Vider", role: .destructive) { library.clearFavorites() }
            Button("Annuler", role: .cancel) {}
        }
        .confirmationDialog("Effacer l'historique ?", isPresented: $showsClearHistoryConfirmation) {
            Button("Effacer", role: .destructive) { library.clearHistory() }
            Button("Annuler", role: .cancel) {}
        }
    }
}
