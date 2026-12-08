// Created by Hamza Ali on 2026-12-08.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_google_places/flutter_google_places.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('passes autocomplete options through the HTTP proxy', (
    tester,
  ) async {
    Uri? requestUrl;
    final client = MockClient((request) async {
      requestUrl = request.url;
      return _response('OK', description: 'Café & tea');
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: PlacesAutocompleteWidget(
          apiKey: '',
          debounce: 0,
          proxyBaseUrl: 'https://example.test/places-proxy/',
          httpClient: client,
          language: 'fr',
          components: [Component(Component.country, 'fr')],
          types: const ['establishment'],
          sessionToken: 'sample-session',
        ),
      ),
    );
    await _search(tester, 'Café & tea');

    expect(requestUrl?.host, 'example.test');
    expect(requestUrl?.path, '/places-proxy/maps/api/place/autocomplete/json');
    expect(requestUrl?.queryParameters, {
      'input': 'Café & tea',
      'language': 'fr',
      'components': 'country:fr',
      'types': 'establishment',
      'sessiontoken': 'sample-session',
    });
    expect(find.widgetWithText(ListTile, 'Café & tea'), findsOneWidget);
  });

  testWidgets('supports empty results, API denial and transport failure', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.queryParameters['input']) {
        case 'denied':
          return _response('REQUEST_DENIED');
        case 'offline':
          throw http.ClientException('Connection failed');
        default:
          return _response('ZERO_RESULTS');
      }
    });
    addTearDown(client.close);
    final statuses = <ResponseStatus>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PlacesAutocompleteWidget(
          apiKey: '',
          debounce: 0,
          httpClient: client,
          onError: (response) => statuses.add(response.status),
        ),
      ),
    );

    await _search(tester, 'empty');
    expect(statuses, isEmpty);
    expect(find.byType(PoweredByGoogleImage), findsOneWidget);

    await _search(tester, 'denied');
    await _search(tester, 'offline');
    expect(statuses, [
      ResponseStatus.requestDenied,
      ResponseStatus.unknownError,
    ]);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('ignores a response superseded by a newer query', (tester) async {
    final oldResponse = Completer<http.Response>();
    final client = MockClient((request) {
      return request.url.queryParameters['input'] == 'old'
          ? oldResponse.future
          : Future.value(_response('OK', description: 'Latest result'));
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: PlacesAutocompleteWidget(
          apiKey: '',
          debounce: 0,
          httpClient: client,
        ),
      ),
    );

    await _search(tester, 'old');
    await _search(tester, 'new');
    oldResponse.complete(_response('OK', description: 'Old result'));
    await tester.pump();

    expect(find.text('Latest result'), findsOneWidget);
    expect(find.text('Old result'), findsNothing);
  });
}

Future<void> _search(WidgetTester tester, String input) async {
  await tester.enterText(find.byType(TextField), input);
  await tester.pump();
  await tester.pump();
}

http.Response _response(String status, {String? description}) {
  return http.Response(
    jsonEncode({
      'status': status,
      if (description != null)
        'predictions': [
          {'description': description, 'place_id': 'sample-place'},
        ],
    }),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
