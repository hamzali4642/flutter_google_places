# Google Places autocomplete example

Use Flutter 3.50 or later with Dart 3.14 or later. Set `GOOGLE_PLACES_API_KEY` in your shell to a restricted key for a project with Places API (Legacy) and billing enabled. Values passed through `--dart-define` are embedded in the built app.

```sh
flutter pub get
flutter run --dart-define=GOOGLE_PLACES_API_KEY="$GOOGLE_PLACES_API_KEY"
```

Run these commands from the `example` directory. The sample disables search when the key is missing.

## Android

The sample uses Kotlin Gradle Plugin 2.4.20, Android Gradle Plugin 9.3.1, and Gradle 9.5. Use JDK 17 or later supported by Gradle and install Android SDK 36. The example supports Android 7.0 (API 24) and later.

```sh
flutter build apk --debug
```

## iOS

The sample supports iOS 15 and later. Flutter generates the local Swift package and resolves iOS plugin dependencies through Swift Package Manager. Run a Flutter build before opening `ios/Runner.xcworkspace` in Xcode so the generated package is available.

```sh
flutter build ios --simulator --debug
```
