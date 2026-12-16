# Crunchy 2.0

Application iPhone de découverte et de suivi d’animés, conçue pour être développée directement sur iPhone avec [Appwright](https://github.com/blackpaw-studio/appwright).

> Ce dépôt contient un point de départ SwiftUI indépendant. Appwright compile du Swift sur l’iPhone et permet de créer des projets SwiftUI. Le contenu de `Sources/` constitue le code initial à reprendre dans un projet Appwright; ce dépôt n’est pas le code source d’Appwright lui-même.

## Démarrage avec Appwright

1. Installer Appwright avec SideStore ou AltStore Classic selon les instructions de son [README officiel](https://github.com/blackpaw-studio/appwright#install).
2. Dans Appwright, créer un projet SwiftUI et nommer-le **Crunchy 2.0**.
3. Ajouter les trois fichiers Swift du dossier `Sources/` au même projet Appwright : `CrunchyApp.swift`, `ContentView.swift` et `AnimeCatalog.swift`. Garder un seul point d’entrée `@main` si Appwright a généré un fichier équivalent.
4. Construire et lancer l’application dans Appwright. L’app doit avoir accès à Internet pour charger le catalogue. Ajuster ensuite la version minimale d’iOS et les réglages Swift selon l’appareil.

Appwright nécessite iOS 17 ou plus récent sur l’iPhone. La compilation et l’installation des apps sont faites sur l’appareil avec un certificat de signature configuré dans Appwright.

## État actuel

L’application récupère un vrai catalogue via l’API REST publique Jikan v4 : recherche de titres, filtres de genre, affiches, année et nombre d’épisodes. Si la recherche est vide, elle affiche les titres classés par popularité. Le bouton de suivi est encore temporaire et conservé uniquement en mémoire.

### API et attribution

- Base URL : `https://api.jikan.moe/v4/anime` (requêtes GET sans clé API).
- Jikan est une API non officielle et en lecture seule qui fournit des données extraites de MyAnimeList; elle n’est pas affiliée à MyAnimeList.
- La documentation Jikan annonce un plafond de 3 requêtes par seconde et 60 par minute. Le champ de recherche est temporisé pour éviter d’envoyer une requête à chaque frappe; l’app affiche un message en cas de limitation ou d’indisponibilité.
- Consultez les [conditions de Jikan](https://jikan.moe/terms) et les conditions applicables aux données et aux images avant toute distribution. Les résultats et visuels proviennent du service tiers, pas de ce dépôt.
- Ce projet n’intègre pas de vidéo ou de flux de diffusion.

## Prochaines étapes

- Définir l’identité visuelle et les besoins exacts de l’app.
- Évaluer la fiabilité de Jikan et les droits d’utilisation des données/images avant publication.
- Ajouter pagination, fiche détaillée, favoris persistants et état de visionnage.
- Ajouter tests et accessibilité avant toute distribution.

## Structure

- `Sources/CrunchyApp.swift` — point d’entrée SwiftUI.
- `Sources/ContentView.swift` — interface, recherche réseau et affichage du catalogue.
- `Sources/AnimeCatalog.swift` — modèles JSON, filtres et client REST Jikan v4.
- `Docs/ROADMAP.md` — périmètre initial et étapes suggérées.

## Confidentialité

Ne stockez pas de clés API, certificats, mots de passe ou données privées dans le dépôt. Utilisez les réglages sécurisés de l’appareil et des services choisis.
