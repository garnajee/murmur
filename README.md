# Murmur

> Offline AI speech-to-text for Android with intelligent filler-word removal and direct text insertion.

Murmur is a Flutter application for private voice typing anywhere on Android. It records 16 kHz PCM audio, transcribes it locally with TinyASR or Whisper, removes only permitted hesitation sounds with a strict local cleaner, and inserts the result into the focused text field.

[Download the official APK / Télécharger l’APK officiel](https://github.com/garnajee/murmur/releases/latest)

## Sommaire

- [Installation Android et autorisations (français)](#android-installation)
  - [Installer l’APK officiel et gérer le blocage Play Protect](#install-apk)
  - [Débloquer les paramètres restreints sur Samsung](#restricted-settings)
  - [Activer le service d’accessibilité, sans configurer de raccourci](#accessibility-service)
  - [Terminer la configuration et télécharger le modèle](#finish-setup)
  - [Installation via ADB : script pour macOS, Linux et Windows](#adb-installation)
  - [Dépannage de l’installation](#installation-troubleshooting)
- [Murmur 0.4](#murmur-04)
- [Features](#features)
- [How it works](#how-it-works)
- [Device requirements](#device-requirements)
- [Models](#models)
- [Build](#build)
- [Architecture](#architecture)
- [Privacy](#privacy)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [License](#license)

<a id="android-installation"></a>

## Installation Android et autorisations

Murmur s’installe depuis GitHub, sans compte ni publication sur le Play Store.
Sa bulle utilise l’accessibilité pour détecter le champ actif et y insérer votre
dictée. Android protège cet accès avec plusieurs confirmations distinctes.
Les libellés varient selon Android et One UI ; les étapes ci-dessous reprennent
le parcours rencontré sur Samsung Galaxy S21 Ultra et S25.

Depuis **0.4.1**, le package officiel est **`dev.murmur.ai`**. Une installation
antérieure à ce changement reste une application séparée : ses modèles,
réglages et transcriptions ne sont pas transférés. Gardez-la tant que vous avez
besoin de récupérer vos textes. Les versions officielles suivantes se mettent
à jour en conservant les données, avec la même signature.

<a id="install-apk"></a>

### Installer l’APK officiel et gérer le blocage Play Protect

1. Sur le téléphone, ouvrez les [releases officielles](https://github.com/garnajee/murmur/releases/latest) et téléchargez **`Murmur.apk`** dans les fichiers de la release.
2. Ouvrez l’APK. Si Android le demande, autorisez **cette source** à installer des applications : votre navigateur ou votre gestionnaire de fichiers.
3. Si Play Protect affiche **« Appli bloquée pour protéger votre appareil »**, vous pouvez essayer la [méthode ADB](#adb-installation). Pour poursuivre directement sur le téléphone, ouvrez **Play Store → photo de profil → Play Protect → ⚙️ → Analyser les applications avec Play Protect**, puis désactivez temporairement cette option.
4. Revenez au fichier **`Murmur.apk`** et relancez son installation.
5. Réactivez Play Protect après l’installation. Une analyse ultérieure peut encore signaler l’application ; cette procédure ne garantit pas la levée définitive du blocage.

La désactivation temporaire réduit la protection du téléphone. Utilisez
uniquement l’APK du dépôt officiel. Une signature valide garantit l’identité
du signataire, sans constituer une approbation par Google.
Voir les [explications de Google sur Play Protect](https://support.google.com/android/answer/2812853?hl=fr).

Vous pouvez ensuite débloquer les paramètres avant d’ouvrir Murmur. Si le menu
de déblocage manque, passez d’abord par la tentative d’activation décrite
ci-dessous. Avoir déjà lancé l’application ne nécessite pas de la réinstaller.

<a id="restricted-settings"></a>

### Débloquer les paramètres restreints sur Samsung

1. Ouvrez **Paramètres → Applications → Murmur**. Autre accès : appui long sur l’icône Murmur, puis **ⓘ Informations sur l’application**.
2. Sur **la fiche de Murmur**, touchez **⋮**, en haut à droite. Il s’agit du menu propre à l’application, pas du menu de la liste de toutes les applications.
3. Choisissez **Autoriser les paramètres restreints** (*Allow restricted settings*).
4. Confirmez avec le code de déverrouillage ou l’empreinte si demandé.

**Si les trois points ou l’option n’apparaissent pas :** ouvrez
**Paramètres → Accessibilité → Applications installées → Murmur — accès aux
champs de texte**, puis essayez d’activer le service. Fermez le message
**« Paramètre restreint »** avec **OK** et rouvrez la fiche
**Paramètres → Applications → Murmur**. Sur certaines versions de One UI,
le menu apparaît après cette première tentative.

Cette autorisation enlève un verrou ; elle n’active pas encore le service.
Voir la [procédure Android pour les paramètres restreints](https://support.google.com/android/answer/12623953?hl=fr).

<a id="accessibility-service"></a>

### Activer le service d’accessibilité, sans configurer de raccourci

1. Ouvrez **Paramètres → Accessibilité → Applications installées** (*Installed apps*).
2. Sélectionnez **Murmur — accès aux champs de texte** (*Murmur text field access*).
3. Activez **l’interrupteur principal du service**, puis confirmez l’avertissement Android. Le service doit ensuite être indiqué **Activé**.
4. Revenez dans Murmur : son écran d’autorisations doit reconnaître l’activation.

**Si le titre de l’écran est « Raccourci vers Murmur »**, vous êtes dans un
réglage facultatif. Revenez d’un écran pour retrouver l’interrupteur du service.
Vous pouvez laisser **le raccourci désactivé** : aucune combinaison des boutons
de volume, touche latérale ou touche Accessibilité n’est nécessaire à la bulle.
Laissez également les autres services, comme Bitwarden ou TalkBack, inchangés.

L’accessibilité permet techniquement de lire le contenu affiché et d’interagir
avec les champs. Murmur l’utilise pour détecter l’éditeur et insérer le texte ;
activez uniquement le service Murmur dont vous avez choisi d’installer l’APK.

<a id="finish-setup"></a>

### Terminer la configuration et télécharger le modèle

Ouvrez Murmur et suivez son assistant. Accordez les accès correspondant aux
fonctions que vous utilisez :

| Accès | Utilité |
| --- | --- |
| **Microphone** | Enregistrer votre dictée. |
| **Apparition par-dessus / Afficher par-dessus les autres applications** | Afficher la bulle flottante. |
| **Murmur — accès aux champs de texte** | Détecter le champ et insérer la transcription depuis la bulle. |
| **Notifications**, si proposées | Afficher l’état de l’enregistrement et les commandes associées. |
| **Installer des applications inconnues**, lors d’une mise à jour | Permettre l’installation d’un APK officiel téléchargé par Murmur, avec confirmation Android. |

Dans **Modèles > TinyASR**, choisissez vous-même la langue à télécharger dans
le menu déroulant : celle de l’appareil apparaît en premier, avec une étoile.
Touchez **Télécharger** pour installer le pack choisi ainsi que ses deux
compléments partagés : **TinyLID** (`tinylid.bin.gz`) identifie la langue et
**Silero VAD** (`silero_vad.onnx.gz`) repère la parole. Les compléments déjà
installés sont réutilisés pour les autres packs.

Le pack devient actif après un téléchargement réussi. La langue parlée passe
alors sur **Détection automatique**, uniquement parmi les langues de ce pack
(français ou allemand pour `fr-de.tzf.gz`). Murmur ne choisit pas un autre pack
en fonction de votre voix. Vous pouvez télécharger plusieurs packs, puis
toucher celui à utiliser dans **Packs de langue téléchargés**. Une langue
absente du pack nécessite de choisir et télécharger un pack qui la contient.

Le téléchargement nécessite Internet ; la dictée et ses statistiques
fonctionnent ensuite localement. Gardez le nettoyage sur **Auto** pour commencer.

Pour tester, ouvrez un champ de texte dans une autre application, touchez la
bulle pour enregistrer, puis touchez-la à nouveau pour terminer. Le Playground
permet également de tester la transcription dans Murmur.

<a id="adb-installation"></a>

### Installation via ADB : script pour macOS, Linux et Windows

ADB installe l’application depuis un ordinateur et peut éviter certaines
difficultés du parcours navigateur/gestionnaire de fichiers. Les contrôles
du téléphone, de Play Protect et les confirmations d’accessibilité peuvent
toutefois rester nécessaires. Le script ne désactive aucune protection et
n’active pas automatiquement l’accessibilité.

**Préparation, une fois :**

1. Installez **Python 3.9 ou plus récent** et les [Android SDK Platform-Tools officiels](https://developer.android.com/tools/releases/platform-tools). Aucun paquet Python supplémentaire, Flutter ou compte GitHub n’est nécessaire.
2. Sur Samsung, ouvrez **Paramètres → À propos du téléphone → Informations sur le logiciel**, puis touchez **Numéro de version** sept fois pour afficher les options de développement. Confirmez votre code si demandé.
3. Dans **Paramètres → Options de développement**, activez **Débogage USB**.
4. Branchez le téléphone avec un câble USB de données, déverrouillez-le et acceptez **Autoriser le débogage USB** pour votre ordinateur.
5. [Téléchargez les sources du dépôt](https://github.com/garnajee/murmur/archive/refs/heads/main.zip), extrayez-les et ouvrez un terminal à la racine du dossier, ou utilisez votre clone existant.

Sur **macOS ou Linux** :

```bash
python3 scripts/install-adb.py
```

Sur **Windows**, dans PowerShell :

```powershell
py -3 scripts/install-adb.py
```

Le script trouve ADB dans le `PATH` ou aux emplacements habituels du SDK,
vérifie la connexion du téléphone, télécharge **`Murmur.apk`** et sa somme
**SHA-256** depuis la dernière release officielle, contrôle le téléchargement,
puis exécute **`adb install -r`**. Il ouvre ensuite Murmur et supprime ses
fichiers téléchargés temporaires, y compris si l’installation échoue.
Il conserve les données lors d’une mise à jour compatible et ne désinstalle
jamais automatiquement une application.

Exemples pour adapter l’installation :

```bash
# Ouvrir directement la fiche Murmur pour débloquer les paramètres restreints
python3 scripts/install-adb.py --open-settings

# Choisir explicitement le S21 ou le S25 lorsque plusieurs appareils sont branchés
adb devices -l
python3 scripts/install-adb.py --serial SERIAL_DU_TELEPHONE

# Utiliser une version précise ou indiquer où se trouve ADB
python3 scripts/install-adb.py --version v0.4.1
python3 scripts/install-adb.py --adb "$HOME/Library/Android/sdk/platform-tools/adb"

# Installer sans ouvrir l’application, ou afficher toutes les options
python3 scripts/install-adb.py --no-launch
python3 scripts/install-adb.py --help
```

Sous Windows, remplacez `python3` par `py -3` dans ces exemples. Vous pouvez
aussi fournir le chemin de `adb.exe` avec `--adb`.

Les tests du script s’exécutent sans téléphone et sans téléchargement réel :

```bash
python3 -m unittest discover -s scripts/tests -p 'test_install_adb.py'
```

Après l’installation, terminez les étapes [paramètres restreints](#restricted-settings),
[accessibilité](#accessibility-service) et [configuration](#finish-setup) si elles
sont encore demandées. Vous pouvez ensuite désactiver le débogage USB.
Voir la [documentation officielle ADB](https://developer.android.com/tools/adb).

<a id="installation-troubleshooting"></a>

### Dépannage de l’installation

| Symptôme | Action |
| --- | --- |
| Aucun téléphone détecté par le script | Utilisez un câble de données, vérifiez le débogage USB et déverrouillez le téléphone. |
| Appareil `unauthorized` | Acceptez la demande de débogage USB sur le téléphone, puis relancez le script. |
| Plusieurs appareils détectés | Utilisez `--serial` pour choisir le bon téléphone. |
| « Paramètre restreint » dans Accessibilité | Autorisez d’abord les paramètres restreints depuis la fiche de Murmur, puis activez le service. |
| « Raccourci vers Murmur » avec plusieurs boutons proposés | Revenez à l’écran précédent ; seul l’interrupteur principal du service est nécessaire. |
| Signature incompatible avec une installation existante | Conservez vos données et vérifiez l’APK installé : les builds de développement et officielles utilisent des clés différentes. Le script ne supprime pas l’application. |
| Android refuse une version plus ancienne | Installez une version officielle au moins aussi récente ; le script ne force pas de rétrogradation. |
| Blocage Play Protect persistant | ADB n’en garantit pas la levée. Consultez le [guide Google et sa procédure de réexamen](https://developers.google.com/android/play-protect/warning-dev-guidance#appeals). |
| Ancienne version affichant « Connexion à GitHub impossible » | Installez manuellement l’APK officiel **0.4.3 ou ultérieur**, sans désinstaller. Le nouveau mécanisme de mise à jour utilise les liens directs des releases et conserve les modèles et les données. |

Voir aussi [Android integration](docs/ANDROID.md) pour le fonctionnement des
services et [release and privacy details](docs/MURMUR_RELEASES.md) pour les
signatures et les mises à jour.

## Murmur 0.4

- TinyASR language picker with device-language recommendation and official Hugging Face catalog refresh; Whisper remains an alternative.
- Guided first launch: Android permissions, then a verified language pack plus Silero VAD and TinyLID.
- User-selected language packs, with local TinyLID auto-detection only within the active pack and shared Silero speech detection.
- French interface for French devices, English otherwise; recognized text is never translated.
- Offline word counters and weighted words/minute for both Playground and bubble dictation.
- Drag an idle bubble to the bottom × to dismiss it for the current text field.
- Signed GitHub release workflow and in-app update downloads with checksum/package/certificate checks. Android confirms installation; the downloaded APK is deleted after updating.

See [release and privacy details](docs/MURMUR_RELEASES.md), including signing secrets required by CI. The repository must be public for unauthenticated in-app updates.

No audio or transcript leaves the device. There are no cloud inference APIs, accounts, analytics, or telemetry.

## Features

- Fully offline recognition after a verified TinyASR pack and auxiliaries (or Whisper model) are downloaded
- Fast Whisper Small and higher-accuracy Large V3 Turbo transcription through a vendored `whisper.cpp` JNI runtime
- Automatic language detection by default, with explicit language selection available
- Instant deterministic cleaning by default, with optional Gemma 4 E4B inference through Google LiteRT-LM 0.16.1
- Strict post-generation guard that rejects rewriting or changed wording
- Draggable overlay with a 60dp central circle and idle, listening, processing, and error states
- Accessibility-based detection and cursor-aware `ACTION_SET_TEXT` insertion
- Download, SHA-256 verification, deletion, and local model import
- Playground showing raw and cleaned transcripts side by side
- Local settings with Hive and local transcript history with Drift
- Material 3 dark interface built with Riverpod and GoRouter

## How it works

```text
Focused Android text field
        ↓
Floating voice bubble
        ↓
16 kHz mono PCM recording
        ↓
Whisper Small or Large V3 Turbo (whisper.cpp)
        ↓
Raw transcript
        ├── Auto → strict deterministic cleaner
        └── CPU/GPU → Gemma 4 E4B → no-rewrite guard
                            ↓
                    Accepted clean text
        ↓
Accessibility ACTION_SET_TEXT at the current cursor
```

The cleaner may remove only standalone hesitation sounds such as `euh`, `uh`, `um`, `er`, and `hmm`. It does not summarize, paraphrase, translate, improve grammar, reorder words, or collapse repeated meaningful phrases.

The **Speech model** setting is separate from the cleaner backend. Initial setup recommends TinyASR for the device language; **Auto** prefers an installed verified TinyASR pack, then Small, then Turbo. **Fast** requires Small; **Accurate** requires Turbo. Model downloads are explicit user actions.

Choosing a TinyASR pack activates **Auto-detect** for its supported languages. Changing the download dropdown alone does not change the active model. The installed-pack list lets you explicitly switch or delete packs; TinyLID and Silero are downloaded once and shared. The separate **Auto** model preference is a compatibility fallback based on installed files, not a detector that routes speech between packs.

The default **Auto** cleaner backend takes the fast deterministic path. This is not a weaker fallback: the safety guard already accepts only the exact deterministic result, so running the 4B model cannot produce a different accepted output. Selecting **CPU** or **GPU** explicitly still runs the local Gemma/LiteRT engine for testing and compatibility.

```text
RAW    uh hello I wanted to ask uh if tomorrow you are open
CLEAN  hello I wanted to ask if tomorrow you are open
```

```text
RAW    I think I think we should go there
CLEAN  I think I think we should go there
```

## Device requirements

- Android 8.0 (API 26) or newer
- 64-bit ARM device for production use (`x86_64` is included for emulator testing)
- At least 8 GB RAM recommended when explicitly running Gemma on CPU or GPU
- About 488 MB of private app storage for Small, plus space for the application and recordings; optional Turbo uses 1.62 GB and Gemma uses 3.66 GB
- Microphone, Accessibility Service, and Display over other apps permissions

Onboarding recommends TinyASR for quick dictation. Existing verified Whisper installations continue to work. Gemma is optional with the default Auto cleaner.

On one 4.49-second synthetic French sample, explicit-French inference took 2.225 seconds with Small versus 12.87 seconds with Turbo on the development Mac CPU (six threads). Small also preserved negation, a question, and a meaningful repetition across three additional French phrases, taking 2.216–2.273 seconds per phrase. These are desktop observations, not Android latency guarantees; see [dictation validation](docs/DICTATION_VALIDATION.md) for methodology and outstanding device checks.

## Models

The in-app model manager downloads the official artifacts directly from Hugging Face and verifies their byte counts and SHA-256 digests before marking them ready.

| Runtime | File | Size | SHA-256 |
| --- | --- | ---: | --- |
| Whisper Small (Fast) | `ggml-small.bin` | 487,601,967 bytes | `1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b` |
| Whisper Turbo (Accurate) | `ggml-large-v3-turbo.bin` | 1,624,555,275 bytes | `1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69` |
| Gemma (optional cleaner) | `gemma-4-E4B-it.litertlm` | 3,659,530,240 bytes | `0b2a8980ce155fd97673d8e820b4d29d9c7d99b8fa6806f425d969b145bd52e0` |

Supported imports are `.bin`, `.ggml`, `.gguf`, `.task`, and `.litertlm`. See [Model management](docs/MODELS.md) for compatibility and storage details.

## Build

The repository is verified with Flutter 3.47.2, Dart 3.13.2, Android SDK 36, NDK 28.2, and CMake 3.22.1.

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
sh scripts/build-tinyasr-android.sh
flutter build apk --debug
```

The `whisper.cpp` v1.8.2 source required by CMake is vendored under `android/app/src/main/cpp/whisper.cpp`. If that directory is intentionally removed, restore the pinned source with `scripts/bootstrap-whisper.sh`.

The debug APK is produced at `build/app/outputs/flutter-apk/app-debug.apk`. Model weights are not bundled in the APK.

To update an existing installation without downloading the models again,
install the new APK over the current app:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Keep the same signing key and do not uninstall the app or clear its storage. The package ID and private
`filesDir/models` layout are intentionally stable across updates; see [Model
management](docs/MODELS.md#in-place-application-updates).

Official releases from **0.4.1** use the package **`dev.murmur.ai`** and a
dedicated signing key. Moving from 0.4.0 creates a separate app; private data
is not transferred. Keep the old installation while saving needed text, grant
permissions and download models in the new app, then remove the old app when
ready. Later official releases can update in place. See
[signing and migration](docs/MURMUR_RELEASES.md).

## Architecture

The Flutter code uses feature-first Clean Architecture and MVVM-style Riverpod controllers. Platform channels form a narrow boundary around Kotlin services, audio capture, `whisper.cpp`, LiteRT-LM, and accessibility insertion. See [Architecture](docs/ARCHITECTURE.md).

```text
lib/
├── core/          # routing, theme, native bridge, Drift, Hive
├── features/      # cleaning, home, models, onboarding, permissions, playground, settings
└── shared/        # reusable presentation components

android/app/src/main/
├── cpp/           # whisper.cpp and the JNI bridge
├── kotlin/        # accessibility, overlay, audio, inference, platform channels
└── res/           # service configuration and Android resources
```

## Privacy

Network access is limited to official model catalogs/downloads, enabled GitHub update checks/downloads, and external links. Recording, transcription, cleaning, history, statistics and insertion are local. Android backup is disabled. See [release and privacy details](docs/MURMUR_RELEASES.md).

## Roadmap

- [x] Android Flutter application shell
- [x] Floating overlay and global editable-field detection
- [x] Offline Whisper and Gemma native runtimes
- [x] Verified model manager and playground
- [ ] Broader device benchmark matrix
- [x] Selectable Fast (Small) and Accurate (Turbo) Whisper profiles
- [ ] Runtime selection for imported custom models
- [ ] Export/import model packs

## Contributing

Contributions are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md), and preserve the project’s central invariant: cleaning may remove disfluencies but must never rewrite the speaker’s words.

## License

Murmur is licensed under the [Apache License 2.0](LICENSE). The vendored `whisper.cpp` source retains its own MIT license and notices; LiteRT-LM is consumed from Google Maven under its published license.
