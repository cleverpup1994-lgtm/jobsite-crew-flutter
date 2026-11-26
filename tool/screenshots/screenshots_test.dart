// Renders README screenshots against the live DummyJSON demo API.
// Run: flutter test tool/screenshots/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobsite_crew/api/api_client.dart';
import 'package:jobsite_crew/main.dart';
import 'package:jobsite_crew/screens/crew_list_screen.dart';
import 'package:jobsite_crew/theme.dart';

import 'shot_helpers.dart';

/// Lets real network calls finish, then loads every image on screen.
Future<void> settleNetwork(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await tester.pump();
  }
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
    // Widget tests block the network by default; these screenshots use the
    // real demo API, like the app does.
    HttpOverrides.global = null;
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
    final api = ApiClient();
    final name = await tester.runAsync(() => api.login('emilys', 'emilyspass'));
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: CrewListScreen(api: api, userName: name ?? 'Emily'),
    ));
    await settleNetwork(tester);
    await capture(tester, 'crew_list');

    await tester.tap(find.byType(ListTile).at(1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await settleNetwork(tester);
    await capture(tester, 'crew_detail');
  });
}
