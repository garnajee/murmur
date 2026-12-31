# Murmur 0.4.0

- Nouveau nom : Murmur ; identité Android et certificat conservés pour une mise à jour sans perte de données.
- Catalogue TinyASR officiel par langue, langue de l’appareil recommandée en premier ; alternatives Whisper disponibles.
- Premier démarrage guidé : autorisations Android puis téléchargement vérifié du modèle et de ses compléments.
- Auto-detect TinyASR corrigé avec TinyLID, intégralement sur l’appareil et parmi les langues du pack installé.
- Interface française sur les appareils configurés en français, anglaise sur les autres.
- Compteurs locaux de mots et de mots/minute, réinitialisables, sans transmission réseau.
- Bulle flottante retirable par glissement vers la croix en bas de l’écran, pour le champ courant.
- Mises à jour depuis les releases GitHub officielles : téléchargement interne, vérification SHA-256 et certificat, installation confirmée par Android et nettoyage de l’APK après mise à jour.
- Workflow de publication APK sur changement de version uniquement ; pas de build pour une modification de README.

Validation : 47 tests Flutter, 34 tests JVM Android, analyse statique et lint.
Le moteur et TinyLID ont été testés sur un échantillon vocal français local.
Les parcours d’installation Android et de glissement restent à vérifier sur
un téléphone physique ; aucun appareil n’était connecté lors de cette validation.

Les mises à jour dans l’application nécessitent un dépôt et des releases publics.
La signature des futures builds GitHub Actions nécessite les secrets de signature
documentés dans `docs/MURMUR_RELEASES.md`.
