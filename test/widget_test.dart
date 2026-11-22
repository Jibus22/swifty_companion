import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swifty_companion/api/api42.dart';
import 'package:swifty_companion/main.dart';

const userJson = '''
  {"login": "jdoe", "email": "jdoe@student.42.fr", "wallet": 42,
   "correction_point": 5, "location": "e1r2p3", "image": {"link": null},
   "cursus_users": [{"cursus": {"slug": "42cursus"}, "level": 7.42,
                     "skills": [{"name": "Unix", "level": 10.5}]}],
   "projects_users": [{"status": "finished", "final_mark": 0, "validated?": false,
                       "project": {"name": "Libft"}}]}
''';

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a search opens the profile, or says the login does not exist', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => switch (request.url.path) {
        '/oauth/token' => http.Response('{"access_token": "t"}', 200),
        '/v2/users/jdoe' => http.Response(userJson, 200),
        _ => http.Response('{}', 404),
      },
    );
    await tester.pumpWidget(
      // Dependency injection: the whole app, but talking to a fake 42 API.
      SwiftyCompanion(Api42(uid: 'uid', secret: 'secret', client: client)),
    );

    await search(tester, '  JDoe '); // trimmed and lowercased
    expect(find.text('jdoe@student.42.fr'), findsOneWidget);
    expect(find.text('Level 7.42'), findsOneWidget);
    expect(find.text('Unix'), findsOneWidget);
    expect(find.text('10.50 · 50%'), findsOneWidget);
    // ListView only builds what's near the screen: scroll down to the projects.
    await tester.scrollUntilVisible(find.text('Libft'), 100);
    expect(find.text('Libft'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await search(tester, 'nobody');
    expect(find.text('No student with this login.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}
