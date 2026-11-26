import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

void main() {
  runApp(JobSiteCrewApp(api: ApiClient()));
}

/// Root widget. The [ApiClient] is created once here and handed to each
/// screen, which keeps screens easy to test with a fake client.
class JobSiteCrewApp extends StatelessWidget {
  const JobSiteCrewApp({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Job Site Crew',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: LoginScreen(api: api),
    );
  }
}
