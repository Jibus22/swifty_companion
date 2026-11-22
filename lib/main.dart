import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api/api42.dart';
import 'screens/search_screen.dart';

void main() {
  runApp(
    SwiftyCompanion(
      Api42(
        // Baked in at build time from: flutter run --dart-define-from-file=.env.json
        uid: const String.fromEnvironment('API_UID'),
        secret: const String.fromEnvironment('API_SECRET'),
        client: http.Client(),
      ),
    ),
  );
}

class const SwiftyCompanion(final Api42 api, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Swifty Companion',
    theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.blueGrey)),
    home: SearchScreen(api),
  );
}
