# Murmur releases and local data

## Android identity and signing

The visible app name is Murmur. Starting with 0.4.1, its Android package is
`dev.murmur.ai` and official releases use a dedicated signing key, separate
from the local development key. Keep both identity and signing key stable
for future updates. No signing material belongs in Git.

GitHub Actions needs these repository secrets:
`ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
and `ANDROID_KEY_PASSWORD`. Preserve this release keystore for all future
updates. CI refuses to substitute a debug certificate or another release key.

Making the repository public does not create these secrets. Configure them in
Settings → Secrets and variables → Actions. All four are required, and the
workflow reports each missing name before starting any expensive compilation.
The official certificate from 0.4.1 has SHA-256
`f86afc0cabc9d412808f8211f6d486e81d7499de4a523e4ee8fadfed6f81bac0`;
CI verifies it before uploading release assets. The private local backup is in
the ignored `.signing/` directory; back up its keystore and password securely.
Never commit that directory, print its contents in logs, or replace this key.

**One-time migration:** version 0.4.0 uses a different package and certificate.
Android installs 0.4.1 as a separate app, so you can keep the old installation
while saving any needed text. Private models, history, settings and counters
are not transferred. Grant permissions and download models in the new app.
Uninstall the old app only when ready: doing so deletes its private data.
Subsequent official updates retain the new app's data.

`.github/workflows/release-android.yml` reacts to changes to `pubspec.yaml`
on main, and builds only if its version line changed. README-only commits
do not start the workflow. A manual dispatch is also available.
Each new `major.minor.patch+buildNumber` must increase the Android build
number. The workflow publishes `Murmur.apk` and its SHA-256 to a GitHub release.
Write English release notes in `docs/RELEASE_<version>.md`; CI uses that file
for the release body, falling back to GitHub-generated notes if absent.

## In-app updates

Updates use only public releases from the public `garnajee/murmur` repository.
No access token is included in the application. Checks run on opening/resuming the Home page,
at most every six hours unless explicitly requested. Downloading is automatic
by default and can be disabled. It runs while the app is open; this version
does not schedule background workers when the app is closed.

Starting with 0.4.3, checks resolve the public GitHub `releases/latest` link,
then read the APK size and `Murmur.apk.sha256` from that exact release tag.
They no longer depend on the REST API's anonymous request quota. Redirects
remain restricted to HTTPS on official GitHub download hosts. A temporary
network failure keeps the last validated release information and any already
downloaded APK visible, with a stale-data notice and a manual retry button.
Automatic downloads wait for a successful refresh. Errors distinguish DNS,
timeout, TLS, HTTP refusal, incomplete publication and verification failures.

If an older installed version cannot reach the API to update itself, install
the official 0.4.3 APK manually once, over the existing installation. Keep the
app installed to preserve private data. Subsequent checks use the new path.

Before installation, Murmur checks the official asset URL, size, SHA-256,
package name, increasing Android version code and installed signer. Android
requires user approval for installation and may first request permission to
install unknown apps. After granting it, tap Install again. The package-replaced
receiver deletes the downloaded APK; launch-time cleanup is a fallback.

## Recognition and statistics

The bundled official TinyASR catalog provides offline first-run language
choices; Models can explicitly refresh the catalog from Hugging Face.
Language packs, Silero VAD and TinyLID are checked with published hashes.
The user chooses a language pack before downloading and using it. After a
successful download, that pack becomes active with Auto-detect as its spoken
language setting. TinyLID identifies only languages contained in this pack;
Silero VAD filters silence before language identification. The two companions
are downloaded once and reused across packs. Switching the active pack is an
explicit user action in Models; speech does not trigger another pack download
or switch. Older TinyASR choices migrate to detection within the same pack.
Whisper remains an alternative. Model downloads and version checks are the
only intended network operations: audio, transcriptions and counters are
never uploaded.

The local counters count successful microphone transcriptions from the
Playground and global bubble. Text-only examples are excluded. Words/minute
equals total recognized words divided by total recording minutes, including
silences, rather than inference time. The counters can be reset independently
of history. Interface language is French for a French device locale and
English otherwise; recognized text is never localized.

Dragging an idle bubble toward the bottom centre reveals a removal target.
Dropping on it hides the bubble for the current text field, until the user
focuses another editor. Active recording/processing cannot be accidentally
dismissed by this gesture.
