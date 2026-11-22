import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:swifty_companion/api/user.dart';
import 'package:swifty_companion/core/result.dart';

/// Parses a user whose `cursus_users` (and `projects_users`) are the given raw JSON arrays.
Result<User, String> parseWith(String cursusUsers, {String projects = '[]'}) =>
    User.parse(
      jsonDecode('''
    {"login": "jdoe", "email": "jdoe@student.42.fr", "wallet": 42,
     "correction_point": 5, "location": null,
     "image": {"link": "https://example.com/jdoe.jpg"},
     "cursus_users": $cursusUsers, "projects_users": $projects}
  '''),
    );

User expectOk(Result<User, String> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail(error),
};

const piscine =
    '{"cursus": {"slug": "c-piscine"}, "level": 3.2, "skills": [{"name": "Unix", "level": 2}]}';

String cursus42(String skills) =>
    '{"cursus": {"slug": "42cursus"}, "level": 7.42, "skills": $skills}';

void main() {
  test('parses a user who is not at school', () {
    final user = expectOk(parseWith('[]'));
    expect(user.login, 'jdoe');
    expect(user.location, isNull);
  });

  test('reads a 42cursus level written as an int', () {
    final user = expectOk(
      parseWith('[{"cursus": {"slug": "42cursus"}, "level": 0, "skills": []}]'),
    );
    expect(user.level42, 0.0);
  });

  test('reads the 42cursus level, not the Piscine one', () {
    final user = expectOk(parseWith('[$piscine, ${cursus42('[]')}]'));
    expect(user.level42, 7.42);
  });

  test('has no level for a Piscine-only student', () {
    expect(expectOk(parseWith('[$piscine]')).level42, isNull);
  });

  test('rejects the user when one cursus entry is malformed', () {
    expect(
      parseWith('[$piscine, {"cursus": {"slug": "42cursus"}}]'),
      isA<Err<User, String>>(),
    );
  });

  test('rejects JSON without a login', () {
    expect(User.parse(jsonDecode('{"wallet": 42}')), isA<Err<User, String>>());
  });
}
