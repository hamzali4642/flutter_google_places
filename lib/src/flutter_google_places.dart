import 'dart:async';

import 'package:google_api_headers/google_api_headers.dart';
import 'package:google_maps_apis/places.dart';
import 'package:http/http.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rxdart/rxdart.dart';

class PlacesAutocompleteWidget extends StatefulWidget {
  final String apiKey;
  final String? startText;
  final String hint;
  final BorderRadius? overlayBorderRadius;
  final Location? location;
  final num? offset;
  final num? radius;
  final String? language;
  final String? sessionToken;
  final List<String>? types;
  final List<Component>? components;
  final bool? strictbounds;
  final String? region;
  final Mode mode;
  final Widget? logo;
  final ValueChanged<PlacesAutocompleteResponse>? onError;
  final int debounce;
  final InputDecoration? decoration;
  final TextStyle? textStyle;
  final ThemeData? themeData;

  /// optional - sets 'proxy' value in google_maps_apis
  ///
  /// In case of using a proxy the baseUrl can be set.
  /// The apiKey is not required in case the proxy sets it.
  /// (Not storing the apiKey in the app is good practice)
  final String? proxyBaseUrl;

  /// A caller-owned HTTP client for proxy authentication or custom transport.
  final Client? httpClient;

  /// Overrides the default text style of each prediction.
  final TextStyle? resultTextStyle;

  const PlacesAutocompleteWidget({
    required this.apiKey,
    this.mode = Mode.fullscreen,
    this.hint = "Search",
    this.overlayBorderRadius,
    this.offset,
    this.location,
    this.radius,
    this.language,
    this.sessionToken,
    this.types,
    this.components,
    this.strictbounds,
    this.region,
    this.logo,
    this.onError,
    super.key,
    this.proxyBaseUrl,
    this.httpClient,
    this.startText,
    this.debounce = 300,
    this.decoration,
    this.textStyle,
    this.themeData,
    this.resultTextStyle,
  });

  @override
  State<PlacesAutocompleteWidget> createState() =>
      _PlacesAutocompleteOverlayState();

  static PlacesAutocompleteState? of(BuildContext context) =>
      context.findAncestorStateOfType<PlacesAutocompleteState>();
}

class _PlacesAutocompleteOverlayState extends PlacesAutocompleteState {
  @override
  Widget build(BuildContext context) {
    if (widget.mode == Mode.fullscreen) return _buildAutocomplete(context);
    return ListenableBuilder(
      listenable: _searchState,
      builder: (context, _) => _buildAutocomplete(context),
    );
  }

  Widget _buildAutocomplete(BuildContext context) {
    final theme = widget.themeData ?? Theme.of(context);
    if (widget.mode == Mode.fullscreen) {
      return Theme(
        data: theme,
        child: Scaffold(
          appBar: AppBar(
            title: AppBarPlacesAutoCompleteTextField(
              textDecoration: widget.decoration,
              textStyle: widget.textStyle,
            ),
          ),
          body: PlacesAutocompleteResult(
            onTap: Navigator.of(context).pop,
            logo: widget.logo,
            resultTextStyle: widget.resultTextStyle,
          ),
        ),
      );
    } else {
      final dialogColor =
          theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface;
      final headerTopLeftBorderRadius = widget.overlayBorderRadius != null
          ? widget.overlayBorderRadius!.topLeft
          : const Radius.circular(2);

      final headerTopRightBorderRadius = widget.overlayBorderRadius != null
          ? widget.overlayBorderRadius!.topRight
          : const Radius.circular(2);

      final header = Column(
        children: <Widget>[
          Material(
            color: dialogColor,
            borderRadius: BorderRadius.only(
              topLeft: headerTopLeftBorderRadius,
              topRight: headerTopRightBorderRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                IconButton(
                  color: theme.brightness == Brightness.light
                      ? Colors.black45
                      : null,
                  icon: _iconBack,
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: _textField(context),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
        ],
      );

      Widget body;

      final bodyBottomLeftBorderRadius = widget.overlayBorderRadius != null
          ? widget.overlayBorderRadius!.bottomLeft
          : const Radius.circular(2);

      final bodyBottomRightBorderRadius = widget.overlayBorderRadius != null
          ? widget.overlayBorderRadius!.bottomRight
          : const Radius.circular(2);

      final predictions = _predictions;
      if (_searchState.value.searching) {
        body = const Stack(
          alignment: FractionalOffset.bottomCenter,
          children: <Widget>[_Loader()],
        );
      } else if (predictions.isEmpty) {
        body = Material(
          color: dialogColor,
          borderRadius: BorderRadius.only(
            bottomLeft: bodyBottomLeftBorderRadius,
            bottomRight: bodyBottomRightBorderRadius,
          ),
          child: widget.logo ?? const PoweredByGoogleImage(),
        );
      } else {
        body = SingleChildScrollView(
          child: Material(
            borderRadius: BorderRadius.only(
              bottomLeft: bodyBottomLeftBorderRadius,
              bottomRight: bodyBottomRightBorderRadius,
            ),
            color: dialogColor,
            child: ListBody(
              children: predictions
                  .map(
                    (p) => PredictionTile(
                      key: ValueKey(p.placeId),
                      prediction: p,
                      onTap: Navigator.of(context).pop,
                      resultTextStyle: widget.resultTextStyle,
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      }

      final container = Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 30.0),
        child: Stack(
          children: <Widget>[
            header,
            Padding(padding: const EdgeInsets.only(top: 48.0), child: body),
          ],
        ),
      );

      if (Theme.of(context).platform == TargetPlatform.iOS) {
        return Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: container,
        );
      }
      return container;
    }
  }

  Icon get _iconBack => Theme.of(context).platform == TargetPlatform.iOS
      ? const Icon(Icons.arrow_back_ios)
      : const Icon(Icons.arrow_back);

  Widget _textField(BuildContext context) => TextField(
    controller: _queryTextController,
    autofocus: true,
    style:
        widget.textStyle ??
        TextStyle(
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.black87
              : null,
          fontSize: 16.0,
        ),
    decoration:
        widget.decoration ??
        InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(
            color: Theme.of(context).brightness == Brightness.light
                ? Colors.black45
                : null,
            fontSize: 16.0,
          ),
          border: InputBorder.none,
        ),
  );
}

class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 2.0),
      child: const LinearProgressIndicator(),
    );
  }
}

class PlacesAutocompleteResult extends StatefulWidget {
  final ValueChanged<Prediction>? onTap;
  final Widget? logo;
  final TextStyle? resultTextStyle;

  const PlacesAutocompleteResult({
    super.key,
    this.onTap,
    this.logo,
    this.resultTextStyle,
  });

  @override
  PlacesAutocompleteResultState createState() =>
      PlacesAutocompleteResultState();
}

class PlacesAutocompleteResultState extends State<PlacesAutocompleteResult> {
  @override
  Widget build(BuildContext context) {
    final state = PlacesAutocompleteWidget.of(context)!;

    return ListenableBuilder(
      listenable: state._searchState,
      builder: (context, _) {
        final predictions = state._predictions;
        if (predictions.isEmpty) {
          return Stack(
            children: [
              if (state._searchState.value.searching) const _Loader(),
              widget.logo ?? const PoweredByGoogleImage(),
            ],
          );
        }
        return PredictionsListView(
          predictions: predictions,
          onTap: widget.onTap,
          resultTextStyle: widget.resultTextStyle,
        );
      },
    );
  }
}

class AppBarPlacesAutoCompleteTextField extends StatefulWidget {
  final InputDecoration? textDecoration;
  final TextStyle? textStyle;

  const AppBarPlacesAutoCompleteTextField({
    super.key,
    this.textDecoration,
    this.textStyle,
  });

  @override
  AppBarPlacesAutoCompleteTextFieldState createState() =>
      AppBarPlacesAutoCompleteTextFieldState();
}

class AppBarPlacesAutoCompleteTextFieldState
    extends State<AppBarPlacesAutoCompleteTextField> {
  @override
  Widget build(BuildContext context) {
    final state = PlacesAutocompleteWidget.of(context)!;

    return Container(
      alignment: Alignment.topLeft,
      margin: const EdgeInsets.only(top: 4.0),
      child: TextField(
        controller: state._queryTextController,
        autofocus: true,
        style: widget.textStyle ?? _defaultStyle(),
        decoration:
            widget.textDecoration ?? _defaultDecoration(state.widget.hint),
      ),
    );
  }

  InputDecoration _defaultDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Theme.of(context).brightness == Brightness.light
          ? Colors.white30
          : Colors.black38,
      hintStyle: TextStyle(
        color: Theme.of(context).brightness == Brightness.light
            ? Colors.black38
            : Colors.white30,
        fontSize: 16.0,
      ),
      border: InputBorder.none,
    );
  }

  TextStyle _defaultStyle() {
    return TextStyle(
      color: Theme.of(context).brightness == Brightness.light
          ? Colors.black.withValues(alpha: 0.9)
          : Colors.white.withValues(alpha: 0.9),
      fontSize: 16.0,
    );
  }
}

class PoweredByGoogleImage extends StatelessWidget {
  static const _poweredByGoogleWhite =
      "packages/flutter_google_places/assets/google_white.png";
  static const _poweredByGoogleBlack =
      "packages/flutter_google_places/assets/google_black.png";

  const PoweredByGoogleImage({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Image.asset(
            Theme.of(context).brightness == Brightness.light
                ? _poweredByGoogleWhite
                : _poweredByGoogleBlack,
            scale: 2.5,
          ),
        ),
      ],
    );
  }
}

class PredictionsListView extends StatelessWidget {
  final List<Prediction> predictions;
  final ValueChanged<Prediction>? onTap;
  final TextStyle? resultTextStyle;

  const PredictionsListView({
    super.key,
    required this.predictions,
    this.onTap,
    this.resultTextStyle,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: predictions
          .map(
            (Prediction p) => PredictionTile(
              key: ValueKey(p.placeId),
              prediction: p,
              onTap: onTap,
              resultTextStyle: resultTextStyle,
            ),
          )
          .toList(),
    );
  }
}

class PredictionTile extends StatelessWidget {
  final Prediction prediction;
  final ValueChanged<Prediction>? onTap;
  final TextStyle? resultTextStyle;

  const PredictionTile({
    super.key,
    required this.prediction,
    this.onTap,
    this.resultTextStyle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.location_on),
      title: Text(
        prediction.description ?? '',
        style: resultTextStyle ?? Theme.of(context).textTheme.bodyMedium,
      ),
      onTap: () {
        onTap?.call(prediction);
      },
    );
  }
}

enum Mode { overlay, fullscreen }

abstract class PlacesAutocompleteState extends State<PlacesAutocompleteWidget> {
  late final TextEditingController _queryTextController;
  GoogleMapsPlaces? _places;
  int _searchGeneration = 0;
  late String _lastQuery;
  late final StreamSubscription<String> _querySubscription;

  final _queries = PublishSubject<String>();
  final _searchState = ValueNotifier((
    searching: false,
    response: null as PlacesAutocompleteResponse?,
  ));

  List<Prediction> get _predictions => _queryTextController.text.isEmpty
      ? const []
      : _searchState.value.response?.predictions ?? const [];

  @override
  void initState() {
    super.initState();
    _queryTextController = TextEditingController(text: widget.startText);
    _lastQuery = _queryTextController.text;
    _queryTextController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _lastQuery.length,
    );
    _queryTextController.addListener(_onQueryChange);
    _querySubscription = _queries
        .debounceTime(Duration(milliseconds: widget.debounce))
        .listen(doSearch);
  }

  Future<void> doSearch(String value) async {
    if (!mounted) return;
    final generation = ++_searchGeneration;
    if (value.isEmpty) {
      onResponse(null);
      return;
    }

    _searchState.value = (
      searching: true,
      response: _searchState.value.response,
    );
    late final PlacesAutocompleteResponse response;
    try {
      final places = _places ?? await _createPlaces(generation);
      if (places == null) return;
      response = await places
          .autocomplete(
            value,
            offset: widget.offset,
            location: widget.location,
            radius: widget.radius,
            language: widget.language,
            sessionToken: widget.sessionToken,
            types: widget.types ?? const [],
            components: widget.components ?? const [],
            strictbounds: widget.strictbounds ?? false,
            region: widget.region,
          )
          .timeout(const Duration(seconds: 15));
    } on Exception {
      if (mounted && generation == _searchGeneration) {
        onResponseError(
          PlacesAutocompleteResponse(
            status: ResponseStatus.unknownError,
            errorMessage: 'Place search is unavailable. Please try again.',
          ),
        );
      }
      return;
    }

    if (!mounted || generation != _searchGeneration) return;
    if (response.errorMessage?.isNotEmpty == true ||
        (!response.isOk && !response.hasNoResults)) {
      onResponseError(response);
    } else {
      onResponse(response);
    }
  }

  Future<GoogleMapsPlaces?> _createPlaces(int generation) async {
    final headers = await const GoogleApiHeaders().getHeaders();
    if (!mounted || generation != _searchGeneration) return null;
    return _places ??= GoogleMapsPlaces(
      apiKey: widget.apiKey.isEmpty ? null : widget.apiKey,
      baseUrl: widget.proxyBaseUrl,
      httpClient: widget.httpClient,
      apiHeaders: headers,
    );
  }

  void _onQueryChange() {
    final query = _queryTextController.text;
    if (query == _lastQuery) return;
    _lastQuery = query;
    _searchGeneration++;
    if (query.isEmpty) {
      _searchState.value = (searching: false, response: null);
    }
    _queries.add(query);
  }

  @override
  void dispose() {
    unawaited(_querySubscription.cancel());
    unawaited(_queries.close());
    if (widget.httpClient == null) _places?.dispose();
    _queryTextController.dispose();
    _searchState.dispose();
    super.dispose();
  }

  @mustCallSuper
  void onResponseError(PlacesAutocompleteResponse response) {
    if (!mounted) return;
    _searchState.value = (searching: false, response: null);
    widget.onError?.call(response);
  }

  @mustCallSuper
  void onResponse(PlacesAutocompleteResponse? response) {
    if (!mounted) return;
    _searchState.value = (searching: false, response: response);
  }
}

class PlacesAutocomplete {
  static Future<Prediction?> show({
    required BuildContext context,
    required String apiKey,
    Mode mode = Mode.fullscreen,
    String hint = "Search",
    BorderRadius? overlayBorderRadius,
    num? offset,
    Location? location,
    num? radius,
    String? language,
    String? sessionToken,
    List<String>? types,
    List<Component>? components,
    bool? strictbounds,
    String? region,
    Widget? logo,
    ValueChanged<PlacesAutocompleteResponse>? onError,
    String? proxyBaseUrl,
    Client? httpClient,
    InputDecoration? decoration,
    String startText = "",
    Duration transitionDuration = const Duration(milliseconds: 300),
    TextStyle? textStyle,
    ThemeData? themeData,
    TextStyle? resultTextStyle,
  }) {
    final autoCompleteWidget = PlacesAutocompleteWidget(
      apiKey: apiKey,
      mode: mode,
      overlayBorderRadius: overlayBorderRadius,
      language: language,
      sessionToken: sessionToken,
      components: components,
      types: types,
      location: location,
      radius: radius,
      strictbounds: strictbounds,
      region: region,
      offset: offset,
      hint: hint,
      logo: logo,
      onError: onError,
      proxyBaseUrl: proxyBaseUrl,
      httpClient: httpClient,
      startText: startText,
      decoration: decoration,
      textStyle: textStyle,
      themeData: themeData,
      resultTextStyle: resultTextStyle,
    );

    if (mode == Mode.overlay) {
      return showDialog(
        context: context,
        builder: (BuildContext ctx) => autoCompleteWidget,
      );
    } else {
      return Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, _, _) => autoCompleteWidget,
          transitionDuration: transitionDuration,
        ),
      );
    }
  }
}
