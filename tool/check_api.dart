// Checks the .env.json credentials and the User parser against the real 42 API,
// without the phone:  dart run tool/check_api.dart <login>
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:swifty_companion/api/api42.dart';
import 'package:swifty_companion/api/user.dart';
import 'package:swifty_companion/core/result.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tool/check_api.dart <login>');
    exit(64);
  }
  final env = jsonDecode(File('.env.json').readAsStringSync());
  if (env case {'API_UID': String uid, 'API_SECRET': String secret}) {
    final client = http.Client();
    final api = Api42(uid: uid, secret: secret, client: client);
    final result = await api.user(args.single);
    stdout.writeln(switch (result) {
      Ok(:final value) =>
        'OK ${value.login}: level ${value.level42}, '
            'location ${value.location ?? '-'}, ${value.cursus.length} cursus, '
            '${value.skills42.length} skills, ${value.projects.length} graded projects',
      Err(error: BadJson(:final message)) => 'BAD JSON: $message',
      Err(:final error) => 'ERROR: ${error.runtimeType}',
    });
    if (result case Ok(value: User(imageUrl: final String url))) {
      final picture = await client.get(
        Uri.parse(url),
        headers: api.authHeadersFor(url),
      );
      stdout.writeln('picture with the app token: ${picture.statusCode}');
    }
    client.close();
  } else {
    stderr.writeln('.env.json needs "API_UID" and "API_SECRET" strings');
    exit(1);
  }
}
