import 'package:flutter/material.dart';

import '../api/api42.dart';
import 'profile_screen.dart';

class const SearchScreen(final Api42 api, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Swifty Companion')),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          decoration: const InputDecoration(
            labelText: '42 login',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          autocorrect: false,
          textInputAction: TextInputAction.search,
          onSubmitted: (text) {
            final login = text.trim().toLowerCase();
            if (login.isEmpty) return;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileScreen(api, login),
              ),
            );
          },
        ),
      ),
    ),
  );
}
