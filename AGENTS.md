# Repository Guidelines

## Project Structure & Module Organization

Application code lives in `lib/`. Infrastructure is under `lib/core/`, reusable UI under `lib/shared/`, and product areas under `lib/features/<feature>/`, organized into `domain`, `data`, `application`, and `presentation` layers. Dart tests live in `test/`.

Android integration is in `android/app/src/main/`: Kotlin services and platform channels are in `kotlin/`, JNI/CMake sources in `cpp/`, and resources in `res/`. Treat `cpp/whisper.cpp/` as vendored upstream code. Documentation belongs in `docs/`; model placeholders belong in `models/`, but weights must never be committed.

## Build, Test, and Development Commands

- `flutter pub get` installs Dart dependencies.
- `dart run build_runner build` regenerates Drift output after database schema changes.
- `dart format --set-exit-if-changed lib test` checks Dart formatting.
- `flutter analyze` runs the configured lints and static analysis.
- `flutter test` runs the Dart/Flutter test suite.
- `cd android && ./gradlew test` runs Android JVM unit tests.
- `flutter build apk --debug` builds `build/app/outputs/flutter-apk/app-debug.apk`, including native C++.
- `flutter run` launches the app on a connected device or emulator.

## Coding Style & Naming Conventions

Use standard Dart formatting (two-space indentation), package imports, trailing commas, and `final` locals where possible; `analysis_options.yaml` enforces these rules. Name Dart files `snake_case.dart`, types `UpperCamelCase`, and members `lowerCamelCase`. Follow Kotlin conventions: four-space indentation, `UpperCamelCase` types, and `lowerCamelCase` functions. Keep Android capabilities behind `CleanVoiceBridge` and keep feature-specific logic within its feature directory. Commit generated `app_database.g.dart` when its schema source changes.

## Testing Guidelines

Use `flutter_test` for Dart and JUnit 4 for Kotlin. Name Dart files `*_test.dart` and Kotlin classes `*Test.kt`. Add regression tests for behavior changes. Cleaning changes must prove both valid filler removal and preservation of similar-looking or repeated meaningful words. Test native changes on a physical ARM64 device when possible.

## Commit & Pull Request Guidelines

History currently contains only `Initial commit`, so no formal commit convention exists. Use short, imperative subjects such as `Add model checksum validation`, and keep commits focused. Pull requests should describe user-visible behavior, privacy impact, tests run, and model/runtime compatibility. Link relevant issues; include screenshots for UI changes and raw/clean transcript pairs for cleaning changes. For native work, report device, Android version, backend, latency, and peak memory.

## Security & Privacy

Never commit model binaries, recordings, signing keys, `android/local.properties`, or secrets. Do not add telemetry or implicit network access. Preserve the central invariant: cleaning may remove supported disfluencies, but must never rewrite, reorder, translate, or summarize the speaker's words.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
