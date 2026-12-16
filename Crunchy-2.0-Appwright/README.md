# Crunchy 2.0 — Appwright

Application SwiftUI pour iPhone, préparée comme projet Appwright. La source complète se trouve dans ce dossier.

## Ouvrir dans Appwright

1. Sur l’iPhone, créez/importez le projet avec Appwright.
2. Importez les fichiers Swift du dossier et le `project.json` comme configuration Appwright.
3. Vérifiez le `bundleID` pour votre propre signature avant de distribuer l’app.
4. Configurez votre certificat de signature dans Appwright, puis construisez et testez sur l’appareil.

Appwright compile sur iPhone. Le dépôt contient le code et la configuration du projet, mais pas votre certificat, votre clé privée, ni un jeton GitHub.

## Données, traduction et liens externes

- Le catalogue et les synopsis viennent de l’API publique AniList GraphQL.
- Les descriptions sont traduites en français par MyMemory et mises en cache localement. Les textes de synopsis sont envoyés à ce service; son quota anonyme est limité. Consultez ses conditions avant une distribution publique.
- Les liens de streaming utilisent des URL de fournisseurs reconnus et sont ouverts dans leurs sites/applications officiels. Ils sont filtrés par domaine. La disponibilité des titres et des services en Côte d’Ivoire n’est pas garantie par AniList.
- Le lecteur intégré de démonstration ne lit que trois œuvres Blender open movie hébergées par archive.org / blender.org, présentées dans le code comme sous licence CC BY 3.0. Il n’est pas branché aux épisodes d’anime.
- Aucun flux vidéo de site tiers non licencié n’est intégré ou relayé.

## Contenu du dossier

Les vues incluent accueil, découverte, liste personnelle, fiche détaillée, paramètres et lecteur de démonstration. `Assets/ROADMAP.md` décrit les étapes envisagées.
