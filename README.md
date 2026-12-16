# Crunchy 2.0

Application iPhone de découverte et de suivi d’animés, conçue pour être développée directement sur iPhone avec [Appwright](https://github.com/blackpaw-studio/appwright).

> Ce dépôt contient un point de départ SwiftUI indépendant. Appwright compile du Swift sur l’iPhone et permet de créer des projets SwiftUI. Le contenu de `Sources/` constitue le code initial à reprendre dans un projet Appwright; ce dépôt n’est pas le code source d’Appwright lui-même.

## Démarrage avec Appwright

1. Installer Appwright avec SideStore ou AltStore Classic selon les instructions de son [README officiel](https://github.com/blackpaw-studio/appwright#install).
2. Dans Appwright, créer un projet SwiftUI et nommer-le **Crunchy 2.0**.
3. Copier le contenu de `Sources/CrunchyApp.swift` dans le point d’entrée de l’app, puis `Sources/ContentView.swift` dans son fichier de vue principal. Si Appwright a généré un point d’entrée `@main`, garder un seul `@main`.
4. Construire et lancer l’application dans Appwright. Ajuster ensuite la version minimale d’iOS et les réglages Swift selon l’appareil.

Appwright nécessite iOS 17 ou plus récent sur l’iPhone. La compilation et l’installation des apps sont faites sur l’appareil avec un certificat de signature configuré dans Appwright.

## État actuel

Le prototype fournit un écran d’accueil SwiftUI avec une recherche locale, des filtres par genre, une liste de titres d’exemple et un bouton de suivi. Les données sont fictives : aucune API ni aucun catalogue commercial n’est inclus.

## Prochaines étapes

- Définir l’identité visuelle et les besoins exacts de l’app.
- Remplacer les données d’exemple par une source autorisée ou une API documentée.
- Ajouter fiche détaillée, favoris persistants et état de visionnage.
- Ajouter tests et accessibilité avant toute distribution.

## Structure

- `Sources/CrunchyApp.swift` — point d’entrée SwiftUI.
- `Sources/ContentView.swift` — première interface et données de démonstration.
- `Docs/ROADMAP.md` — périmètre initial et étapes suggérées.

## Confidentialité

Ne stockez pas de clés API, certificats, mots de passe ou données privées dans le dépôt. Utilisez les réglages sécurisés de l’appareil et des services choisis.
