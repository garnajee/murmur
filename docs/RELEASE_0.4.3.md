# Murmur 0.4.3

- Fixed update discovery by using public GitHub release links and the published APK checksum, removing the dependency on anonymous REST API quotas.
- Kept HTTPS redirect restrictions, APK size and SHA-256 validation, package identity, increasing version code and installed-certificate checks.
- Preserved the last validated update information and downloaded APK when a refresh temporarily fails. Stale information is marked, and automatic downloads resume after a successful refresh.
- Replaced the generic connection error with French and English explanations for DNS, timeout, TLS, HTTP refusal, incomplete releases and verification failures. Added a link to the official releases as a fallback.

If the updater in your installed version is blocked, download this APK from the official release and install it manually once. Install over 0.4.1 or 0.4.2 without uninstalling: the package and signing key are unchanged, preserving models, settings and history. Later update checks use the corrected mechanism.

Validation: 52 Flutter tests and 55 Android JVM tests passed, including HTTP redirect validation, distinct connection errors, checksum parsing, cached-update display and retry behavior. Static analysis and Android lint report no errors. The production Kotlin client also retrieved the real public release metadata and checksum successfully without the REST API; device installation remains to be checked on a connected phone.
