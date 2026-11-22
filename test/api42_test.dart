import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swifty_companion/api/api42.dart';
import 'package:swifty_companion/api/user.dart';
import 'package:swifty_companion/core/result.dart';

const userJson = '''
  {"login": "jdoe", "email": "jdoe@student.42.fr", "wallet": 42,
   "correction_point": 5, "location": null, "image": {"link": null},
   "cursus_users": [], "projects_users": []}
''';

/// A fake 42 API: the token endpoint hands out "t1", "t2"…; [users] answers the rest.
({Api42 api, int Function() tokenCalls}) fakeApi(
  http.Response Function(http.Request request) users, {
  int tokenStatus = 200,
}) {
  var tokenCalls = 0;
  final client = MockClient((request) async {
    if (request.url.path != '/oauth/token') return users(request);
    tokenCalls++;
    return http.Response('{"access_token": "t$tokenCalls"}', tokenStatus);
  });
  return (
    api: Api42(uid: 'uid', secret: 'secret', client: client),
    tokenCalls: () => tokenCalls,
  );
}

void main() {
  test(
    'reuses the token, and renews it when the API says it expired',
    () async {
      var userCalls = 0;
      final fake = fakeApi((request) {
        userCalls++;
        final expired =
            userCalls == 3 && request.headers['Authorization'] == 'Bearer t1';
        return http.Response(expired ? '' : userJson, expired ? 401 : 200);
      });

      for (var i = 0; i < 3; i++) {
        expect(await fake.api.user('jdoe'), isA<Ok<User, ApiError>>());
      }
      expect(fake.tokenCalls(), 2); // t1 for calls 1-2, t2 after the 401
    },
  );

  test('maps an unknown login to NotFound', () async {
    final fake = fakeApi((_) => http.Response('{}', 404));
    expect(
      await fake.api.user('nobody'),
      isA<Err<User, ApiError>>().having(
        (e) => e.error,
        'error',
        isA<NotFound>(),
      ),
    );
  });

  test('maps refused credentials to AuthFailed', () async {
    final fake = fakeApi((_) => http.Response(userJson, 200), tokenStatus: 401);
    expect(
      await fake.api.user('jdoe'),
      isA<Err<User, ApiError>>().having(
        (e) => e.error,
        'error',
        isA<AuthFailed>(),
      ),
    );
  });

  test('keeps the login inside the users path', () async {
    Uri? asked;
    final fake = fakeApi((request) {
      asked = request.url;
      return http.Response('{}', 404);
    });
    await fake.api.user('a/../b');
    expect(asked?.path, '/v2/users/a%2F..%2Fb');
  });
}
