# MindMesh

## Overview
An offline-first Flutter app for managing interconnected knowledge entries as a graph. Built with pure Flutter SDK and Dart.

## Features
1. Entry creation/editing with graph linking.
2. Full CRUD including deletion (confirm dialog + cascade link removal).
3. Advanced search with suggestions.
4. Interactive graph visualization.
5. Export and backup management.
6. Vibrant UI with loading splash (logo + progress indicator).

## Setup
1. Clone the repo.
2. Run `flutter pub get`.
3. (Optional) Configure MongoDB for persistent sync on mobile/desktop.
   - Create a `.env` file (not committed) using `.env.example` as a guide.
   - Or pass secrets via `--dart-define` at runtime.
4. Run `flutter run` on emulator/device.

## Architecture
- Models: Data structures.
- Services: Business logic.
- Screens/Widgets: UI.
- Screens/Widgets: UI.

## Testing

- Unit tests: `flutter test -r compact`
- Integration tests: `flutter test integration_test -r compact`
- Optional coverage: `flutter test --coverage` (outputs to `coverage/`)

### What integration tests cover
- Presence of `DbStatusIndicator` in `Home`, `Search`, `Graph`, and `Backup` screens.
- Theme consistency: card margins and rounded corners, input field padding.
- Entry card padding and tap surface feedback.

## Secure Config and Git Hygiene

- Secrets: keep MongoDB credentials out of source. Use a local `.env` file or `--dart-define` flags.
- `.env` and `.env.*` are ignored by Git; do not commit them.
- Test coverage outputs (`coverage/`, `lcov.info`) and IDE metadata (`*.iml`) are ignored.

## Run Modes

- Web: local persistence using `SharedPreferences`. Direct MongoDB connections are disabled.
- Desktop/Mobile: configure `MONGO_URI`, `MONGO_DB`, `MONGO_COLLECTION` via `.env` or `--dart-define` to enable MongoDB sync.

### Quick commands
- Web dev server: `flutter run -d web-server --web-hostname localhost --web-port 7351`
- Desktop with Mongo: `flutter run --dart-define=MONGO_URI=<...> --dart-define=MONGO_DB=mindmesh --dart-define=MONGO_COLLECTION=entries`

## Secure MongoDB Configuration
Direct database connections are disabled for the web build.

Mobile/Desktop builds can sync entries to MongoDB Atlas using `mongo_dart` when configured.

Set one of the following without hardcoding secrets:
- With a local `.env` (development only):
  - Create `.env` in the project root:
    - `MONGO_URI=your-mongodb-uri`
    - `MONGO_DB=mindmesh`
    - `MONGO_COLLECTION=entries`
  - `.env` is gitignored.
- With `--dart-define` (recommended):
  - `flutter run --dart-define=MONGO_URI=your-mongodb-uri`
  - `flutter run --dart-define=MONGO_DB=mindmesh`
  - `flutter run --dart-define=MONGO_COLLECTION=entries`

Notes:
- Avoid exposing production credentials in the app bundle.
- Atlas IP access rules must allow your runtime environment.
- When MongoDB is not configured, the app persists locally (file on desktop; SharedPreferences on web).

### Connection Status Indicator
- A small indicator in each screen’s AppBar shows persistence mode:
  - Cloud with check: MongoDB connected.
  - Cloud with off: MongoDB not connected (desktop/mobile).
  - Memory chip: Web runtime using local SharedPreferences.

### Running
- Web (local persistence): `flutter run -d chrome`
- Desktop/mobile with MongoDB: `flutter run --dart-define=MONGO_URI=...` or set `.env`.

## Testing
Run `flutter test` for unit tests.
Run `flutter analyze` to check for lints.
