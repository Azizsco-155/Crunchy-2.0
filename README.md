# Crunchy 2.0

Application iPhone de découverte et de suivi d’animés, conçue pour être développée directement sur iPhone avec [Appwright](https://github.com/blackpaw-studio/appwright).

> Ce dépôt contient un point de départ SwiftUI indépendant. Appwright compile du Swift sur l’iPhone et permet de créer des projets SwiftUI. Le contenu de `Sources/` constitue le code initial à reprendre dans un projet Appwright; ce dépôt n’est pas le code source d’Appwright lui-même.

## Démarrage avec Appwright

1. Installer Appwright avec SideStore ou AltStore Classic selon les instructions de son [README officiel](https://github.com/blackpaw-studio/appwright#install).
2. Dans Appwright, créer un projet SwiftUI et nommer-le **Crunchy 2.0**.
3. Ajouter les quatre fichiers Swift du dossier `Sources/` au même projet Appwright : `CrunchyApp.swift`, `ContentView.swift`, `AnimeCatalog.swift` et `AnimeDetailView.swift`. Garder un seul point d’entrée `@main` si Appwright a généré un fichier équivalent.
4. Construire et lancer l’application dans Appwright. L’app doit avoir accès à Internet pour charger le catalogue. Ajuster ensuite la version minimale d’iOS et les réglages Swift selon l’appareil.

Appwright nécessite iOS 17 ou plus récent sur l’iPhone. La compilation et l’installation des apps sont faites sur l’appareil avec un certificat de signature configuré dans Appwright.

## État actuel

L’application récupère un vrai catalogue via l’API REST publique Jikan v4 : recherche de titres, filtres de genre, affiches, année et nombre d’épisodes. La fiche affiche le synopsis en français via traduction automatique à la demande et propose des liens sortants vers des fournisseurs connus, lorsqu’ils sont répertoriés par Jikan. Si la recherche est vide, elle affiche les titres classés par popularité. Le bouton de suivi est encore temporaire et conservé uniquement en mémoire.

### API et attribution

- Base URL : `https://api.jikan.moe/v4/anime` (requêtes GET sans clé API).
- Jikan est une API non officielle et en lecture seule qui fournit des données extraites de MyAnimeList; elle n’est pas affiliée à MyAnimeList.
- La documentation Jikan annonce un plafond de 3 requêtes par seconde et 60 par minute. Le champ de recherche est temporisé pour éviter d’envoyer une requête à chaque frappe; l’app affiche un message en cas de limitation ou d’indisponibilité.
- Consultez les [conditions de Jikan](https://jikan.moe/terms) et les conditions applicables aux données et aux images avant toute distribution. Les résultats et visuels proviennent du service tiers, pas de ce dépôt.
- Les synopsis en anglais sont envoyés à l’API de traduction MyMemory pour produire la version française, puis mis en cache localement. La documentation MyMemory indique un plafond anonyme de 5 000 caractères/jour et un maximum de 500 octets par segment; les synopsis sont découpés avant traduction. La traduction automatique peut être imparfaite.
- Les liens de visionnage proviennent de l’endpoint Jikan `anime/{id}/streaming` et seuls certains domaines connus sont affichés. Ils s’ouvrent dans le service externe : aucune vidéo n’est intégrée ni relayée. La liste Jikan ne garantit pas la disponibilité des titres en Côte d’Ivoire; chaque fournisseur décide de son catalogue et de ses restrictions régionales.
- Les données synopsis sont transmises à MyMemory. Ne pas envoyer de données personnelles à ce service; consultez ses [conditions](https://mymemory.translated.net/terms-and-conditions).

## Prochaines étapes

- Définir l’identité visuelle et les besoins exacts de l’app.
- Évaluer la fiabilité de Jikan et les droits d’utilisation des données/images avant publication.
- Ajouter pagination, fiche détaillée, favoris persistants et état de visionnage.
- Ajouter tests et accessibilité avant toute distribution.

## Structure

- `Sources/CrunchyApp.swift` — point d’entrée SwiftUI.
- `Sources/ContentView.swift` — interface, recherche réseau et affichage du catalogue.
- `Sources/AnimeCatalog.swift` — modèles JSON, client Jikan, traduction MyMemory et filtre de liens officiels.
- `Sources/AnimeDetailView.swift` — fiche, synopsis français et liens sortants de visionnage.
- `Docs/ROADMAP.md` — périmètre initial et étapes suggérées.

## Confidentialité

Ne stockez pas de clés API, certificats, mots de passe ou données privées dans le dépôt. Utilisez les réglages sécurisés de l’appareil et des services choisis.
