import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/worker.dart';

/// A readable error the UI can show directly to the user.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Talks to the REST API.
///
/// Uses the free DummyJSON service as a stand-in backend
/// (https://dummyjson.com). To point the app at a real backend, change
/// [baseUrl] and, if needed, the paths below; the screens don't change.
class ApiClient {
  ApiClient({http.Client? httpClient, this.baseUrl = 'https://dummyjson.com'})
      : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String baseUrl;
  static const _timeout = Duration(seconds: 15);

  /// Bearer token from a successful login, sent with later requests.
  String? _token;
  bool get isLoggedIn => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// Signs in and stores the access token. Returns the signed-in user's
  /// first name for the welcome message.
  Future<String> login(String username, String password) async {
    final json = await _send(
      () => _http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
          'expiresInMins': 60,
        }),
      ),
      badRequestMessage: 'Wrong username or password.',
    );

    // Newer API versions use "accessToken", older ones "token".
    final token = (json['accessToken'] ?? json['token'])?.toString();
    if (token == null || token.isEmpty) {
      throw const ApiException('Sign-in failed. Please try again.');
    }
    _token = token;
    return json['firstName']?.toString() ?? username;
  }

  /// Creates an account. The demo API accepts the request and echoes the
  /// new user back, but doesn't store it, so you still sign in with the
  /// demo account afterwards.
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String username,
    required String password,
  }) async {
    await _send(
      () => _http.post(
        Uri.parse('$baseUrl/users/add'),
        headers: _headers,
        body: jsonEncode({
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'username': username.trim(),
          'password': password,
        }),
      ),
    );
  }

  /// One page of crew members. Pass [query] to search by name.
  Future<WorkerPage> fetchCrew({
    int skip = 0,
    int limit = 20,
    String query = '',
  }) async {
    final path = query.trim().isEmpty ? '/users' : '/users/search';
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      'skip': '$skip',
      'limit': '$limit',
    });
    final json = await _send(() => _http.get(uri, headers: _headers));
    return WorkerPage.fromJson(json);
  }

  /// Full record for one crew member.
  Future<Worker> fetchWorker(int id) async {
    final json = await _send(
      () => _http.get(Uri.parse('$baseUrl/users/$id'), headers: _headers),
    );
    return Worker.fromJson(json);
  }

  void logout() => _token = null;

  /// Runs a request and turns every failure into one readable [ApiException],
  /// so the screens only ever handle a single error type.
  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    String? badRequestMessage,
  }) async {
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long. Check your signal and try again.');
    } on SocketException {
      throw const ApiException('No internet connection.');
    } on http.ClientException {
      throw const ApiException('Could not reach the server.');
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) return body;
      throw const ApiException('Unexpected response from the server.');
    }
    if ((res.statusCode == 400 || res.statusCode == 401) &&
        badRequestMessage != null) {
      throw ApiException(badRequestMessage);
    }
    if (res.statusCode == 404) {
      throw const ApiException('Not found.');
    }
    throw ApiException('Server error (${res.statusCode}). Please try again.');
  }
}
