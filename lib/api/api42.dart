import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/result.dart';
import 'user.dart';

/// Everything that can go wrong when asking the 42 API.
sealed class const ApiError();

/// No student with this login.
final class const NotFound() extends ApiError;

/// The token request was refused: wrong or expired UID/SECRET in .env.json.
final class const AuthFailed(final int status) extends ApiError;

/// No connection, DNS failure, timeout…
final class const NetworkError(final String message) extends ApiError;

/// Any other HTTP status (429 rate limit, 5xx…).
final class const HttpError(final int status) extends ApiError;

/// The response didn't have the shape our parsers expect.
final class const BadJson(final String message) extends ApiError;

/// Client for the 42 API with the OAuth2 "client credentials" flow.
///
/// Exceptions stay inside this class: public methods return a [Result].
class Api42({
  required final String uid,
  required final String secret,
  required final http.Client client,
}) {
  static const _host = 'api.intra.42.fr';
  static const _timeout = Duration(seconds: 10);

  /// Reused for every request until the API answers 401 (expired or revoked).
  String? _token;

  Future<Result<User, ApiError>> user(String login) async {
    try {
      final response = await _get(['v2', 'users', login]);
      return switch (response.statusCode) {
        200 => switch (User.parse(jsonDecode(response.body))) {
          Ok(:final value) => Ok(value),
          Err(:final error) => Err(BadJson(error)),
        },
        404 => Err(NotFound()),
        final status => Err(HttpError(status)),
      };
    } on _TokenRefused catch (e) {
      return Err(AuthFailed(e.status));
    } on FormatException catch (e) {
      return Err(BadJson(e.message)); // body wasn't JSON at all
    } on http.ClientException catch (e) {
      return Err(NetworkError(e.message));
    } on TimeoutException {
      return Err(NetworkError('no answer after ${_timeout.inSeconds}s'));
    }
  }

  /// The app token as a header, for a file on 42's CDN (the profile picture)
  Map<String, String> authHeadersFor(String url) =>
      switch ((Uri.tryParse(url), _token)) {
        (Uri(scheme: 'https', host: 'cdn.intra.42.fr'), final String token) => {
          'Authorization': 'Bearer $token',
        },
        _ => const {},
      };

  /// GET with the app token; on 401, fetches a new token and retries once.
  Future<http.Response> _get(List<String> pathSegments) async {
    // pathSegments percent-encodes each part: a login like "a/../b" can't escape /v2/users/.
    final uri = Uri(scheme: 'https', host: _host, pathSegments: pathSegments);
    Future<http.Response> send() async => client
        .get(uri, headers: {'Authorization': 'Bearer ${await _accessToken()}'})
        .timeout(_timeout);

    final response = await send();
    if (response.statusCode != 401) return response;
    _token = null;
    return send();
  }

  Future<String> _accessToken() async {
    if (_token case final token?) return token;
    final response = await client
        .post(
          Uri.https(_host, '/oauth/token'),
          body: {
            'grant_type': 'client_credentials',
            'client_id': uid,
            'client_secret': secret,
          },
        )
        .timeout(_timeout);
    if (response.statusCode != 200) throw _TokenRefused(response.statusCode);
    if (jsonDecode(response.body) case {'access_token': String token}) {
      _token = token;
      return token;
    }
    throw const FormatException('unexpected token JSON');
  }
}

class const _TokenRefused(final int status) implements Exception;
