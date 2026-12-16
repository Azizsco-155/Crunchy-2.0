# Feuille de route — Crunchy 2.0

## Prototype

- [x] Écran d’accueil SwiftUI
- [x] Recherche et filtre par genre
- [x] Suivi temporaire en mémoire
- [x] Recherche réelle et catalogue populaire via Jikan v4
- [x] Filtres de genre, affiches et gestion des erreurs réseau
- [x] Mention des sources, traduction du synopsis à la demande et liens externes filtrés

## À concevoir

1. Vérifier les catalogues et la disponibilité régionale réelle des liens pour la Côte d’Ivoire.
2. Définir une identité visuelle originale et les langues prises en charge.
3. Valider les conditions d’utilisation des données/images Jikan/MyAnimeList et de la traduction MyMemory avant publication.
4. Ajouter pagination et fiche détaillée, puis persister favoris et progression avec les mécanismes iOS adaptés.
5. Ajouter une stratégie de cache respectueuse du service et tester navigation, VoiceOver, Dynamic Type, états vides et réseau.

## Hors périmètre du squelette

Pas de lecteur vidéo intégré, de proxy de flux, de comptes utilisateur ou de backend. Les fournisseurs de streaming sont ouverts via liens externes uniquement; le catalogue et les disponibilités en Côte d’Ivoire doivent être confirmés chez les plateformes elles-mêmes.
