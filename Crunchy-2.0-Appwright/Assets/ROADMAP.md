# Feuille de route — Crunchy 2.0

## Prototype

- [x] Écran d’accueil SwiftUI
- [x] Recherche et filtre par genre
- [x] Suivi temporaire en mémoire
- [x] Recherche réelle et catalogue populaire via Jikan v4
- [x] Filtres de genre, affiches et gestion des erreurs réseau
- [x] Mention des sources, traduction du synopsis à la demande et liens externes filtrés
- [x] Lecteur AVKit intégré (expérimentation) avec open movies libres de la Blender Foundation

## Lecteur intégré — décisions

- Les sites de streaming non licenciés (franime.fr, adkami.com, anime-sama.tv) ne sont **pas** intégrés : pas de scraping de leurs lecteurs ni de leurs flux.
- Le lecteur (`PlayerView` + `PlaybackModel`) lit uniquement des œuvres libres de droits via `OpenMovie.library` :
  - Big Buck Bunny (archive.org, CC BY 3.0)
  - Sintel — bande-annonce (download.blender.org, CC BY 3.0)
  - Tears of Steel (download.blender.org, CC BY 3.0)
- Domaines réseau approuvés : api.jikan.moe, api.mymemory.translated.net (existants), plus `archive.org` et `download.blender.org` pour le lecteur.
- `OpenMovie.isAllowedStream(_:)` filtre les hôtes autorisés (HTTPS uniquement) avant toute lecture.
- Le lecteur est accessible depuis l’accueil (section « Lecteur intégré ») et depuis la fiche animé (bouton « Tester le lecteur »).
- Gestion des états : chargement, prêt, erreur + bouton Réessayer, audio en catégorie `.playback`.

## À concevoir

1. Vérifier les catalogues et la disponibilité régionale réelle des liens pour la Côte d’Ivoire.
2. Définir une identité visuelle originale et les langues prises en charge.
3. Valider les conditions d’utilisation des données/images Jikan/MyAnimeList et de la traduction MyMemory avant publication.
4. Ajouter pagination et fiche détaillée, puis persister favoris et progression avec les mécanismes iOS adaptés.
5. Ajouter un champ « URL de flux autorisée » pour tester d’autres sources légales.
6. Tester navigation, VoiceOver, Dynamic Type, états vides et réseau.

## Hors périmètre

Pas de scraping ni de proxy des sites non licenciés, pas de comptes utilisateur ni de backend. Les plateformes officielles s’ouvrent via liens externes ; le lecteur intégré est réservé aux œuvres libres de droits.
