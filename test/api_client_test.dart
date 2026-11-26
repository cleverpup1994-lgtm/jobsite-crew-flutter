import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobsite_crew/api/api_client.dart';

void main() {
  test('login stores the token and sends it on later requests', () async {
    String? authHeader;
    final api = ApiClient(
      httpClient: MockClient((req) async {
        if (req.url.path == '/auth/login') {
          return http.Response(
            jsonEncode({'accessToken': 'abc123', 'firstName': 'Emily'}),
            200,
          );
        }
        authHeader = req.headers['Authorization'];
        return http.Response(jsonEncode({'users': [], 'total': 0}), 200);
      }),
    );

    final name = await api.login('emilys', 'emilyspass');
    await api.fetchCrew();

    expect(name, 'Emily');
    expect(api.isLoggedIn, isTrue);
    expect(authHeader, 'Bearer abc123');
  });

  test('wrong password gives a friendly message', () async {
    final api = ApiClient(
      httpClient: MockClient((_) async => http.Response('{"message":"x"}', 400)),
    );

    expect(
      () => api.login('emilys', 'nope'),
      throwsA(isA<ApiException>().having(
        (e) => e.message,
        'message',
        'Wrong username or password.',
      )),
    );
  });

  test('search uses the search endpoint with paging', () async {
    late Uri requested;
    final api = ApiClient(
      httpClient: MockClient((req) async {
        requested = req.url;
        return http.Response(jsonEncode({'users': [], 'total': 0}), 200);
      }),
    );

    await api.fetchCrew(query: ' john ', skip: 20, limit: 20);

    expect(requested.path, '/users/search');
    expect(requested.queryParameters['q'], 'john');
    expect(requested.queryParameters['skip'], '20');
  });

  test('server errors become an ApiException', () async {
    final api = ApiClient(
      httpClient: MockClient((_) async => http.Response('oops', 500)),
    );

    expect(api.fetchWorker(1), throwsA(isA<ApiException>()));
  });
}
