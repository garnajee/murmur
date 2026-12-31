# Contraintes du projet

- L’enregistrement, la transcription, le nettoyage, l’historique, le presse-papiers et l’insertion doivent fonctionner entièrement en local sur l’appareil. Aucun audio ni texte ne doit être envoyé à un serveur, une API distante ou un service de télémétrie.
- Le réseau sert uniquement au catalogue et aux téléchargements officiels Hugging Face, aux vérifications/téléchargements de versions officielles GitHub activés dans l’application et aux liens externes volontaires. La dictée et les statistiques doivent fonctionner en mode avion après installation des modèles ; leurs données ne sont jamais transmises.
- La transcription conserve la langue parlée ; le nettoyage ne traduit ni ne reformule. Le français doit être sélectionnable explicitement pour les dictées courtes.
- L’utilisateur doit pouvoir arrêter le micro immédiatement. Aucun exemple ou texte de démonstration ne doit remplacer une vraie transcription.
- Sans insertion automatique, copier le résultat dans le presse-papiers et confirmer la copie. Avec insertion automatique, insérer dans le champ actif sans notification de copie.
- Respecter l’option de retour haptique au démarrage, à l’arrêt et à la livraison du texte.
- Mesurer séparément la latence d’arrêt du micro et la durée d’inférence locale sur appareil ; ne pas promettre une vitesse non mesurée.
