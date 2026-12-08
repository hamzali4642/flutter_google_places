import 'dart:async';
import 'dart:math';

import 'package:google_api_headers/google_api_headers.dart';
import 'package:flutter_google_places/flutter_google_places.dart';
import 'package:google_maps_apis/places.dart' show GoogleMapsPlaces;
import 'package:material_ui/material_ui.dart';

const kGoogleApiKey = String.fromEnvironment('GOOGLE_PLACES_API_KEY');

void main() {
  runApp(const RoutesWidget());
}

final customTheme = ThemeData(
  brightness: Brightness.dark,
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(4.00)),
    ),
    contentPadding: EdgeInsets.symmetric(vertical: 12.50, horizontal: 10.00),
  ),
);

class RoutesWidget extends StatelessWidget {
  const RoutesWidget({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "My App",
    darkTheme: customTheme,
    themeMode: ThemeMode.dark,
    routes: {
      "/": (_) => const MyApp(),
      "/search": (_) => CustomSearchScaffold(),
    },
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

final homeScaffoldKey = GlobalKey<ScaffoldState>();
final searchScaffoldKey = GlobalKey<ScaffoldState>();

class _MyAppState extends State<MyApp> {
  final _mode = ValueNotifier(Mode.overlay);

  @override
  void dispose() {
    _mode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: homeScaffoldKey,
      appBar: AppBar(title: const Text("My App")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (kGoogleApiKey.isEmpty)
              const Text('Set GOOGLE_PLACES_API_KEY to try place search.'),
            _buildDropdownMenu(),
            ElevatedButton(
              onPressed: kGoogleApiKey.isEmpty ? null : _handlePressButton,
              child: const Text("Search places"),
            ),
            ElevatedButton(
              onPressed: kGoogleApiKey.isEmpty
                  ? null
                  : () => Navigator.of(context).pushNamed("/search"),
              child: const Text("Custom"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownMenu() {
    return ValueListenableBuilder(
      valueListenable: _mode,
      builder: (context, mode, _) => DropdownButton<Mode>(
        value: mode,
        items: const [
          DropdownMenuItem(value: Mode.overlay, child: Text('Overlay')),
          DropdownMenuItem(value: Mode.fullscreen, child: Text('Fullscreen')),
        ],
        onChanged: (mode) {
          if (mode != null) _mode.value = mode;
        },
      ),
    );
  }

  void onError(PlacesAutocompleteResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(response.errorMessage ?? 'Place search failed.')),
    );
  }

  Future<void> _handlePressButton() async {
    // show input autocomplete with selected mode
    // then get the Prediction selected
    final prediction = await PlacesAutocomplete.show(
      context: context,
      apiKey: kGoogleApiKey,
      onError: onError,
      mode: _mode.value,
      language: "fr",
      decoration: InputDecoration(
        hintText: 'Search',
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.white),
        ),
      ),
      components: [Component(Component.country, "fr")],
    );

    if (mounted) await displayPrediction(prediction, context);
  }
}

Future<void> displayPrediction(
  Prediction? prediction,
  BuildContext context,
) async {
  final placeId = prediction?.placeId;
  if (placeId == null) return;

  GoogleMapsPlaces? places;
  String message;
  try {
    places = GoogleMapsPlaces(
      apiKey: kGoogleApiKey,
      apiHeaders: await const GoogleApiHeaders().getHeaders(),
    );
    final details = await places
        .getDetailsByPlaceId(placeId)
        .timeout(const Duration(seconds: 15));
    final location = details.result?.geometry?.location;
    message = location == null
        ? details.errorMessage ?? 'This place has no coordinates.'
        : '${prediction?.description ?? placeId} - ${location.lat}/${location.lng}';
  } on Exception {
    message = 'Place details are unavailable. Please try again.';
  } finally {
    places?.dispose();
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

// custom scaffold that handle search
// basically your widget need to extends [GooglePlacesAutocompleteWidget]
// and your state [GooglePlacesAutocompleteState]
class CustomSearchScaffold extends PlacesAutocompleteWidget {
  CustomSearchScaffold({super.key})
    : super(
        apiKey: kGoogleApiKey,
        sessionToken: Uuid().generateV4(),
        language: "en",
        components: [Component(Component.country, "uk")],
      );

  @override
  PlacesAutocompleteState createState() => _CustomSearchScaffoldState();
}

class _CustomSearchScaffoldState extends PlacesAutocompleteState {
  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(title: const AppBarPlacesAutoCompleteTextField());
    final body = PlacesAutocompleteResult(
      onTap: (p) {
        displayPrediction(p, context);
      },
      logo: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [FlutterLogo()],
      ),
    );
    return Scaffold(key: searchScaffoldKey, appBar: appBar, body: body);
  }

  @override
  void onResponseError(PlacesAutocompleteResponse response) {
    super.onResponseError(response);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(response.errorMessage ?? 'Place search failed.')),
    );
  }

  @override
  void onResponse(PlacesAutocompleteResponse? response) {
    super.onResponse(response);
    if (response?.predictions?.isNotEmpty ?? false) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Got answer")));
    }
  }
}

class Uuid {
  final Random _random = Random();

  String generateV4() {
    // Generate xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx / 8-4-4-4-12.
    final int special = 8 + _random.nextInt(4);

    return '${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}-'
        '${_bitsDigits(16, 4)}-'
        '4${_bitsDigits(12, 3)}-'
        '${_printDigits(special, 1)}${_bitsDigits(12, 3)}-'
        '${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}';
  }

  String _bitsDigits(int bitCount, int digitCount) =>
      _printDigits(_generateBits(bitCount), digitCount);

  int _generateBits(int bitCount) => _random.nextInt(1 << bitCount);

  String _printDigits(int value, int count) =>
      value.toRadixString(16).padLeft(count, '0');
}
