# World Puzzle

World Puzzle is an offline-first Flutter puzzle game with eight planets and
eight stages per planet. Each planet uses its own puzzle mechanic, including
jigsaw, shape matching, maze, math, symbol, path-connection, number-sequence,
and crystal-light puzzles.

## Run locally

Install the Flutter SDK compatible with the Dart constraint in `pubspec.yaml`,
then run:

```shell
flutter pub get
flutter run
```

## Validate changes

```shell
flutter analyze
flutter test
```

To create a local Android debug build:

```shell
flutter build apk --debug
```

## Project layout

- `lib/screens/` contains the home, planet, level, gameplay, and rewards flows.
- `lib/puzzle/` contains the planet-specific puzzle widgets and configurations.
- `lib/model/` contains planet and achievement models and shared modal UI.
- `lib/service/` contains local game-state persistence and feedback settings.
- `test/` contains puzzle logic, widget, progression, and responsive-layout tests.

Player progress, currencies, hints, suits, and settings are stored locally using
`shared_preferences`; uninstalling the app or clearing its storage removes that
local data.

## Android release setup

Before publishing, replace the example Android application ID with the
store-owned ID and configure a production release signing key. The current
release build configuration uses the debug signing config and is for
development only. Keep signing credentials outside source control.
