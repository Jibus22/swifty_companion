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
    // Keeps content clear of the camera cutout and system bars (Android draws edge to edge).
    body: SafeArea(
      child: switch (_result) {
        null => const Center(child: CircularProgressIndicator()),
        Ok(:final value) => RefreshIndicator(
          // Pull down: reload while the profile stays on screen.
          onRefresh: _load,
          child: _Profile(value, widget.api),
        ),
        Err(:final error) => _Message(
          describe(error),
          onRetry: error is NotFound ? null : _retry,
        ),
      },
    ),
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

/// Top of the intra's level scale.
const _maxLevel = 21.0;

String _percent(double level) =>
    '${(level / _maxLevel * 100).toStringAsFixed(0)}%';

class const _Profile(final User user, final Api42 api) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final image = user.imageUrl;
    final level = user.level42;
    final identity = <Widget>[
      CircleAvatar(
        radius: 56,
        child: image == null
            ? const Icon(Icons.person, size: 56)
            : ClipOval(
                child: Image.network(
                  image,
                  headers: api.authHeadersFor(image),
                  width: 112,
                  height: 112,
                  fit: BoxFit.cover,
                  // Show icon if 42's CDN error
                  errorBuilder: (_, _, _) => const Icon(Icons.person, size: 56),
                ),
              ),
      ),
      const SizedBox(height: 12),
      Text(
        user.login,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      if (level != null) ...[
        Text('Level ${level.toStringAsFixed(2)}', textAlign: TextAlign.center),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: level / _maxLevel),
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
    ];
    final details = <Widget>[
      const _Header('Skills'),
      if (user.skills42.isEmpty) const ListTile(title: Text('None yet')),
      for (final skill in user.skills42)
        ListTile(
          title: Text(skill.name),
          subtitle: LinearProgressIndicator(value: skill.level / _maxLevel),
          trailing: Text(
            '${skill.level.toStringAsFixed(2)} · ${_percent(skill.level)}',
          ),
        ),
      const _Header('Projects'),
      if (user.projects.isEmpty) const ListTile(title: Text('None yet')),
      for (final project in user.projects)
        ListTile(
          leading: project.validated
              ? const Icon(Icons.check_circle, color: Colors.green)
              : Icon(Icons.cancel, color: Theme.of(context).colorScheme.error),
          title: Text(project.name),
          trailing: Text('${project.mark}'),
        ),
    ];
    // Scrollable even when the content is short, so pull-to-refresh always works.
    ListView list(List<Widget> children) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: children,
    );
    // Decides on the width this widget really gets.
    return LayoutBuilder(
      // 600dp: where Material's "compact" width (a phone in portrait) ends.
      builder: (context, constraints) => constraints.maxWidth < 600
          ? list([...identity, ...details])
          // Landscape or tablet: two columns, each scrolling on its own.
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: list(identity)),
                Expanded(child: list(details)),
              ],
            ),
    );
  }
}

class const _Header(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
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
