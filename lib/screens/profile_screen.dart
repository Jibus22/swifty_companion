import 'package:flutter/material.dart';

import '../api/api42.dart';
import '../api/user.dart';
import '../core/result.dart';

// Each push creates a new route, hence a new State
class const ProfileScreen(final Api42 api, final String login, {super.key})
    extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Result<User, ApiError>? _result;

  @override
  void initState() {
    super.initState();
    // initState can't be async: start the load and return.
    _load();
  }

  Future<void> _load() async {
    final result = await widget.api.user(widget.login);
    // The user may have pressed back during the request: setState would throw.
    if (!mounted) return;
    setState(() => _result = result);
  }

  void _retry() {
    setState(() => _result = null); // back to the spinner
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.login)),
    body: switch (_result) {
      null => const Center(child: CircularProgressIndicator()),
      Ok(:final value) => RefreshIndicator(
        // Pull down: reload while the profile stays on screen.
        onRefresh: _load,
        child: _Profile(value),
      ),
      Err(:final error) => _Message(
        describe(error),
        onRetry: error is NotFound ? null : _retry,
      ),
    },
  );
}

String describe(ApiError error) => switch (error) {
  NotFound() => 'No student with this login.',
  NetworkError() => 'Cannot reach the 42 API. Check your connection.',
  HttpError(status: 429) => 'Too many requests. Wait a few seconds.',
  HttpError(:final status) => 'The 42 API answered with an error ($status).',
  AuthFailed() =>
    'The 42 API refused the app credentials. '
        'Was the app built with --dart-define-from-file=.env.json?',
  BadJson() => 'Unexpected answer from the 42 API.',
};

class const _Profile(final User user) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final image = user.imageUrl;
    final level = user.level42;
    return ListView(
      // Scrollable even when the content is short, so pull-to-refresh always works.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        CircleAvatar(
          radius: 56,
          backgroundImage: image == null ? null : NetworkImage(image),
          child: image == null ? const Icon(Icons.person, size: 56) : null,
        ),
        const SizedBox(height: 12),
        Text(
          user.login,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        if (level != null) ...[
          Text(
            'Level ${level.toStringAsFixed(2)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: (level / 21.0) % 1),
        ] else
          const Text('Piscine only', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        ListTile(leading: const Icon(Icons.email), title: Text(user.email)),
        ListTile(
          leading: const Icon(Icons.place),
          title: Text(user.location ?? 'Unavailable'),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_wallet),
          title: Text('${user.wallet} ₳'),
        ),
        ListTile(
          leading: const Icon(Icons.fact_check),
          title: Text('${user.correctionPoints} correction points'),
        ),
      ],
    );
  }
}

class const _Message(final String text, {final VoidCallback? onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    ),
  );
}
