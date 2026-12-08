# flutter_google_places

[![Flutter Community: flutter_google_places](https://fluttercommunity.dev/_github/header/flutter_google_places)](https://github.com/fluttercommunity/community)

[![Pub](https://img.shields.io/pub/v/flutter_google_places.svg)](https://pub.dartlang.org/packages/flutter_google_places)

Flutter widgets for Google Places autocomplete, powered by [google_maps_apis](https://pub.dev/packages/google_maps_apis).

## Installation

Use Flutter 3.50 or later with Dart 3.14 or later. Add `flutter_google_places` and [`material_ui`](https://pub.dev/packages/material_ui) to your Flutter app.

The widgets use [Places API (Legacy)](https://developers.google.com/maps/documentation/places/web-service/legacy/autocomplete). Use a Google Cloud project with billing and that API already enabled, or supply `proxyBaseUrl` for a backend that makes the requests. Keep server keys on the backend.

## Usage

```dart
import 'package:flutter_google_places/flutter_google_places.dart';

final prediction = await PlacesAutocomplete.show(
  context: context,
  apiKey: const String.fromEnvironment('GOOGLE_PLACES_API_KEY'),
  mode: Mode.overlay,
  language: 'fr',
  components: [Component(Component.country, 'fr')],
);
```

Use `package:material_ui/material_ui.dart` for the app's Material widgets and theme, including the `ThemeData` and `InputDecoration` passed to this package. The main library exports the autocomplete models. If you use the Places web-service client directly, change its import to `package:google_maps_apis/places.dart`. Predictions may be absent from a response, and its status is a `ResponseStatus` enum.

## Examples
<div style="text-align: center"><table><tr>
    <td style="text-align: center">
<img src="https://raw.githubusercontent.com/fluttercommunity/flutter_google_places/master/flutter_01.png" height="400">
</td>
<td style="text-align: center">
<img src="https://raw.githubusercontent.com/fluttercommunity/flutter_google_places/master/flutter_02.png" height="400">
</td>
</tr>
</table>
</div>

## Example App

See the [example app setup and platform requirements](example/README.md).
