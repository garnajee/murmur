import 'package:flutter/material.dart';

bool get deviceFrench =>
    WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'fr';

String tr(String text, {bool? french}) {
  if (!(french ?? deviceFrench)) return text;
  if (_fr.containsKey(text)) return _fr[text]!;
  final words = RegExp(r'^(\d+) words$').firstMatch(text);
  if (words != null) return '${words[1]} mots';
  final wpm = RegExp(r'^([\d.]+) words/min$').firstMatch(text);
  if (wpm != null) return '${wpm[1]} mots/min';
  if (text.startsWith('Update available: ')) {
    return text.replaceFirst('Update available: ', 'Mise à jour disponible : ');
  }
  if (text.startsWith('Download · ')) {
    return text.replaceFirst('Download · ', 'Télécharger · ');
  }
  return text;
}

/// Localizes interface labels. Transcript widgets explicitly disable translation.
class MurmurText extends StatelessWidget {
  const MurmurText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.translate = true,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final bool translate;
  @override
  Widget build(BuildContext context) => Text(
        translate
            ? tr(
                data,
                french: Localizations.localeOf(context).languageCode == 'fr',
              )
            : data,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
      );
}

const _fr = <String, String>{
  'Auto prefers an installed TinyASR pack, then Whisper.':
      'Auto privilégie un pack TinyASR installé, puis Whisper.',
  'Download TinyASR + VAD / Auto-detect':
      'Télécharger TinyASR + VAD / détection automatique',
  'TinyASR first, then Whisper. Gemma is optional.':
      'TinyASR en priorité, puis Whisper. Gemma est facultatif.',
  'Import official TinyASR packs or files compatible with an installed runtime.':
      'Importez des packs TinyASR officiels ou des fichiers compatibles avec un moteur installé.',
  'Three permissions.\nOne seamless flow.':
      'Trois autorisations.\nUne dictée fluide.',
  '100% offline': '100 % hors ligne',
  'A deterministic guard rejects any model output that changes non-filler wording.':
      'Un filtre strict rejette les modifications des mots porteurs de sens.',
  'Accessibility': 'Accessibilité',
  'Analytics': 'Statistiques transmises',
  'Bring a compatible local model file.':
      'Importez un fichier de modèle local compatible.',
  'Capture speech as local 16 kHz PCM audio.':
      'Enregistrement local de la voix en PCM à 16 kHz.',
  'Choose file': 'Choisir un fichier',
  'Complete setup to begin': 'Terminez la configuration pour commencer',
  'Compatibility is checked by format and file integrity. A custom model must still match the selected runtime and architecture.':
      'Le format et l’intégrité sont vérifiés. Un modèle personnalisé doit correspondre au moteur et à son architecture.',
  'Copy cleaned transcript': 'Copier le texte nettoyé',
  'Delete model': 'Supprimer le modèle',
  'Delete model?': 'Supprimer le modèle ?',
  'Detect editable fields and insert finished text.':
      'Détecter les champs modifiables et insérer le texte.',
  'Dictate into any Android text field. Speech is transcribed and cleaned entirely on your device.':
      'Dictez dans les champs de texte Android. La transcription et le nettoyage se font entièrement sur votre appareil.',
  'Disabled': 'Désactivé',
  'Done': 'Terminé',
  'Download & verify': 'Télécharger et vérifier',
  'Each permission is used only for voice typing and can be disabled in Android settings.':
      'Chaque autorisation sert à la dictée et peut être révoquée dans les réglages Android.',
  'Fillers removed': 'Hésitations retirées',
  'Fine-tune your private voice workflow': 'Personnalisez votre dictée privée',
  'Insert': 'Insérer',
  'It appears automatically beside any editable field.':
      'Elle apparaît automatiquement près des champs de texte.',
  'Licenses': 'Licences',
  'Models only': 'Modèles uniquement',
  'Network usage': 'Utilisation du réseau',
  'No change needed': 'Aucune modification nécessaire',
  'No custom models': 'Aucun modèle personnalisé',
  'No telemetry': 'Aucune télémétrie',
  'None': 'Aucune',
  'Not installed': 'Non installé',
  'Only allowed hesitation sounds may disappear':
      'Seules les hésitations autorisées peuvent être retirées',
  'Permissions and both local models are required.':
      'Les autorisations et le modèle vocal local sont nécessaires.',
  'Privacy & project': 'Confidentialité et projet',
  'Processing locally…': 'Traitement en local…',
  'Ready when you are': 'Prêt à vous écouter',
  'Refresh models': 'Actualiser les modèles',
  'Show the 64dp voice bubble near your keyboard.':
      'Afficher la bulle vocale près du clavier.',
  'Something went wrong': 'Une erreur est survenue',
  'Source code': 'Code source',
  'Speech': 'Voix',
  'Start recording': 'Démarrer le micro',
  'Strict clean': 'Nettoyage strict',
  'Tap the bubble and start speaking':
      'Appuyez sur la bulle et commencez à parler',
  'Tap to record a short sample': 'Appuyez pour enregistrer une courte phrase',
  'The strictly cleaned transcript appears here.':
      'Le texte nettoyé apparaît ici.',
  'Transcript comparison': 'Comparaison des transcriptions',
  'Unverified': 'Non vérifié',
  'Verified': 'Vérifié',
  'Verify again': 'Vérifier à nouveau',
  'Verify file': 'Vérifier le fichier',
  'Voice typing': 'Dictée vocale',
  'Your playground tests will appear here.':
      'Vos tests vocaux apparaîtront ici.',
  'Your unedited Whisper transcript appears here.':
      'La transcription brute du modèle apparaît ici.',
  'Whisper → Gemma → safety check': 'Modèle vocal → Gemma → vérification',
  'Whisper → instant strict cleaner': 'Modèle vocal → filtre strict instantané',
  'Home': 'Accueil',
  'Playground': 'Test vocal',
  'Models': 'Modèles',
  'Settings': 'Réglages',
  'Continue': 'Continuer',
  'Set up later': 'Configurer plus tard',
  'Start using Murmur': 'Commencer avec Murmur',
  'Private voice typing, on device': 'Dictée privée, sur votre appareil',
  'Ready': 'Prêt',
  'Setup needed': 'Configuration nécessaire',
  'System check': 'Vérification du système',
  'Everything Murmur needs to work globally': 'Les accès nécessaires à Murmur',
  'Text field access': 'Accès aux champs de texte',
  'Enabled': 'Activé',
  'Action needed': 'Action nécessaire',
  'Floating bubble': 'Bulle flottante',
  'Offline models': 'Modèles hors ligne',
  'Speech model ready': 'Modèle vocal prêt',
  'Download needed': 'Téléchargement nécessaire',
  'Recent tests': 'Tests récents',
  'Stored only on this device': 'Stocké uniquement sur cet appareil',
  'Open playground': 'Ouvrir le test vocal',
  'How it works': 'Fonctionnement',
  'Private by architecture': 'La confidentialité par conception',
  'Audio and transcripts stay on this device. There are no cloud APIs, accounts, or analytics.':
      'L’audio et les transcriptions restent sur cet appareil. Aucun service de transcription distant ni statistiques transmises.',
  'Finish setup': 'Terminer la configuration',
  'Stop recording': 'Arrêter le micro',
  'Try example': 'Essayer un exemple',
  'Hear exactly what Murmur changes':
      'Comparez la transcription et le texte nettoyé',
  'Cleaned transcript copied': 'Texte nettoyé copié',
  'Private, local, and under your control':
      'Privé, local et sous votre contrôle',
  'Stored in private app storage':
      'Stocké dans l’espace privé de l’application',
  'Files are available only to Murmur and are never uploaded.':
      'Les fichiers sont accessibles uniquement à Murmur et ne sont jamais envoyés.',
  'Local models': 'Modèles locaux',
  'Custom models': 'Modèles personnalisés',
  'Import': 'Importer',
  'Download': 'Télécharger',
  'Verify': 'Vérifier',
  'Delete': 'Supprimer',
  'TinyASR · Recommended': 'TinyASR · Recommandé',
  'Choose a language pack to download before recording.':
      'Choisissez le pack de langue à télécharger avant de dicter.',
  '★ Device language. TinyLID detects only languages in the active pack.':
      '★ Langue de l’appareil. TinyLID détecte uniquement les langues du pack actif.',
  'Use this pack with auto-detect': 'Utiliser ce pack en détection automatique',
  'TinyASR companions': 'Compléments TinyASR',
  'TinyLID identifies the spoken language in the selected pack.':
      'TinyLID identifie la langue parlée parmi celles du pack choisi.',
  'Silero VAD detects speech and filters silence before language detection.':
      'Silero VAD détecte la parole et écarte les silences avant la détection de langue.',
  'Shared by all TinyASR packs. Download once.':
      'Communs à tous les packs TinyASR. Un seul téléchargement est nécessaire.',
  'Download missing companions': 'Télécharger les compléments manquants',
  'Downloaded language packs': 'Packs de langue téléchargés',
  'Delete this language pack?': 'Supprimer ce pack de langue ?',
  'Choose a language pack in Models': 'Choisir un pack de langue dans Modèles',
  'Fast, compact and local. Choose your language.':
      'Rapide, compact et local. Choisissez votre langue.',
  '★ Device language · Auto-detect works within the downloaded pack.':
      '★ Langue de l’appareil · Détection automatique parmi les langues du pack téléchargé.',
  'Use this model': 'Utiliser ce modèle',
  'Refresh from Hugging Face': 'Actualiser depuis Hugging Face',
  'Speech model': 'Modèle vocal',
  'Auto · prefer fast': 'Auto · priorité à TinyASR',
  'Fast · Whisper Small': 'Rapide · Whisper Small',
  'Accurate · Whisper Turbo': 'Précis · Whisper Turbo',
  'Checking local models…': 'Vérification des modèles locaux…',
  'Download or verify the selected speech model before recording.':
      'Téléchargez ou vérifiez le modèle sélectionné avant d’enregistrer.',
  'TinyASR local · Auto-detect. Choose more languages in Models.':
      'TinyASR local · Détection automatique. Autres langues dans Modèles.',
  'Uses Small locally. Faster, but less accurate for difficult speech.':
      'Utilise Small en local. Rapide, avec une précision variable sur les passages difficiles.',
  'Uses Turbo locally. More accurate, but slower.':
      'Utilise Turbo en local. Plus précis, mais plus lent.',
  'Download Turbo (1.62 GB)': 'Télécharger Turbo (1,62 Go)',
  'Download fast model (488 MB)': 'Télécharger Small (488 Mo)',
  'Download your\noffline intelligence.':
      'Téléchargez votre\nmodèle hors ligne.',
  'We recommend TinyASR for fast, accurate local dictation. Your device language appears first. Whisper is also available in Models.':
      'Nous recommandons TinyASR pour sa rapidité et sa précision en dictée locale. La langue de votre appareil apparaît en premier. Whisper reste disponible dans Modèles.',
  'Models stay in private app storage and never receive network access.':
      'La reconnaissance fonctionne en local. Les téléchargements utilisent seulement Hugging Face.',
  'Complete permissions and model downloads, or choose Set up later.':
      'Activez les autorisations et téléchargez le modèle, ou choisissez Configurer plus tard.',
  'Local statistics': 'Statistiques locales',
  'Average over recording duration. Audio and counters never leave this device.':
      'Débit moyen calculé sur la durée d’enregistrement. L’audio et les compteurs restent sur cet appareil.',
  'Reset statistics': 'Réinitialiser les statistiques',
  'Reset statistics?': 'Réinitialiser les statistiques ?',
  'Reset': 'Réinitialiser',
  'Cancel': 'Annuler',
  'Murmur updates': 'Mises à jour de Murmur',
  'Install update': 'Installer la mise à jour',
  'Download update': 'Télécharger la mise à jour',
  'Automatically download updates':
      'Télécharger automatiquement les mises à jour',
  'Official GitHub releases only. Android asks you to confirm installation.':
      'Versions officielles GitHub uniquement. Android vous demande de confirmer l’installation.',
  'Check for updates': 'Rechercher une mise à jour',
  'GitHub could not be reached. Check your connection or DNS.':
      'GitHub est introuvable. Vérifiez votre connexion ou votre DNS.',
  'GitHub took too long to respond. Please retry.':
      'GitHub met trop de temps à répondre. Réessayez.',
  'Secure GitHub connection failed. Check your device date or network.':
      'La connexion sécurisée à GitHub a échoué. Vérifiez la date du téléphone ou le réseau.',
  'Cannot connect to GitHub. Check your Internet connection.':
      'Connexion à GitHub impossible. Vérifiez votre connexion Internet.',
  'GitHub refused the request. Retry later or try another network.':
      'GitHub a refusé la demande. Réessayez plus tard ou depuis un autre réseau.',
  'GitHub is temporarily unavailable. Please retry later.':
      'GitHub est temporairement indisponible. Réessayez plus tard.',
  'The official release files are unavailable or incomplete. Please retry later.':
      'Les fichiers de la version officielle sont indisponibles ou incomplets. Réessayez plus tard.',
  'The update could not be verified. Installation was refused.':
      'La mise à jour n’a pas pu être vérifiée. L’installation a été refusée.',
  'The update could not be completed. Retry or open the official releases.':
      'La mise à jour n’a pas pu aboutir. Réessayez ou ouvrez les versions officielles.',
  'Showing the last successful update check. Retry to refresh.':
      'Affichage de la dernière vérification réussie. Réessayez pour actualiser.',
  'Open official releases': 'Ouvrir les versions officielles',
  'Android access': 'Accès Android',
  'Managed by system settings': 'Gérés dans les réglages du système',
  'Microphone': 'Microphone',
  'Accessibility service': 'Service d’accessibilité',
  'Display over apps': 'Afficher par-dessus les applications',
  'Insert automatically': 'Insérer automatiquement',
  'Place cleaned text into the active field':
      'Insérer le texte nettoyé dans le champ actif',
  'Show beside editable text fields': 'Afficher près des champs de texte',
  'Haptic feedback': 'Vibrations',
  'Confirm start, stop, and insertion':
      'Confirmer le démarrage, l’arrêt et l’insertion',
  'Speech language': 'Langue parlée',
  'Auto-detect': 'Détection automatique',
  'French': 'Français',
  'English': 'Anglais',
  'German': 'Allemand',
  'Spanish': 'Espagnol',
  'Italian': 'Italien',
  'Cleaner backend': 'Moteur de nettoyage',
  'Auto is the fastest strict mode':
      'Auto utilise le filtre strict le plus rapide',
  'Cleaning policy': 'Règles de nettoyage',
  'Strict system prompt': 'Instructions de nettoyage strictes',
  'About': 'À propos',
  'Open source': 'Code source',
  'View on GitHub': 'Voir sur GitHub',
  'About Murmur': 'À propos de Murmur',
  'No transcriptions yet': 'Aucune transcription',
  'Your recent tests will appear here.': 'Vos tests récents apparaîtront ici.',
  'RAW': 'BRUT',
  'CLEAN': 'NETTOYÉ',
  'Listening': 'À l’écoute',
  'Processing': 'Traitement',
  'Listening…': 'À l’écoute…',
  'Processing…': 'Traitement…',
  'Tap to start': 'Appuyez pour commencer',
  'Tap to stop': 'Appuyez pour arrêter',
  'Your voice, without\nthe filler.': 'Votre voix, sans\nles hésitations.',
  'Grant Android access': 'Autorisez les accès Android',
  'Permissions': 'Autorisations',
};
