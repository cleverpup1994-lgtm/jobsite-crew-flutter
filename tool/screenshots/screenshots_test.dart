// Renders README screenshots with real data from the DummyJSON demo API.
// Run: flutter test tool/screenshots/screenshots_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobsite_crew/api/api_client.dart';
import 'package:jobsite_crew/main.dart';
import 'package:jobsite_crew/screens/crew_list_screen.dart';
import 'package:jobsite_crew/theme.dart';

import 'shot_helpers.dart';

/// Real demo-API responses, fetched once before the screenshots.
final Map<String, String> _responses = {};

Future<void> _prefetch() async {
  final real = http.Client();
  Future<String> get(String path) async =>
      (await real.get(Uri.parse('https://dummyjson.com$path'))).body;
  final list = await get('/users?skip=0&limit=20');
  _responses['/users'] = list;
  final users = (jsonDecode(list) as Map<String, dynamic>)['users'] as List;
  for (final u in users.take(3)) {
    final id = (u as Map<String, dynamic>)['id'];
    _responses['/users/$id'] = await get('/users/$id');
  }
  real.close();
}

/// Serves the prefetched responses, so the screens render without waiting
/// on the network inside the test clock.
ApiClient _demoApi() => ApiClient(
      httpClient: MockClient((req) async {
        if (req.url.path == '/auth/login') {
          return http.Response('{"accessToken":"demo","firstName":"Emily"}', 200);
        }
        final body = _responses[req.url.path];
        return body == null ? http.Response('{}', 404) : http.Response(body, 200);
      }),
    );

/// Loads every image on screen (profile photos come from the demo API).
Future<void> _loadImages(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  final context = tester.element(find.byType(Scaffold).last);
  await tester.runAsync(() async {
    for (final img in tester.widgetList<Image>(find.byType(Image))) {
      await precacheImage(img.image, context, onError: (_, __) {});
    }
  });
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(() async {
    // Widget tests block the network by default; allow it to fetch the
    // demo data and profile photos.
    HttpOverrides.global = null;
    await _prefetch();
    await loadScreenshotFonts();
  });

  testWidgets('screenshot: login', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(JobSiteCrewApp(api: ApiClient()));
    await tester.enterText(find.widgetWithText(TextFormField, 'Username'), 'emilys');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'emilyspass');
    FocusManager.instance.primaryFocus?.unfocus();
    await capture(tester, 'crew_login');
  });

  testWidgets('screenshot: crew list and worker details', (tester) async {
    usePhoneScreen(tester);
    final api = _demoApi();
    final name = await api.login('emilys', 'emilyspass');
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: CrewListScreen(api: api, userName: name),
    ));
    await tester.pumpAndSettle();
    await _loadImages(tester);
    await capture(tester, 'crew_list');

    await tester.tap(find.byType(ListTile).at(1));
    await tester.pump();
    await tester.pumpAndSettle();
    await _loadImages(tester);
    await capture(tester, 'crew_detail');
  });
}
