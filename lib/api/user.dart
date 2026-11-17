import '../core/result.dart';

class const User({
  required final String login,
  required final String email,
  required final int wallet,
  required final int correctionPoints,
  required final String? location,
  required final String? imageUrl,
  required final List<CursusUser> cursus,
}) {
  /// Main-curriculum level; null for students who only did the Piscine.
  double? get level42 =>
      cursus.where((c) => c.slug == '42cursus').firstOrNull?.level;

  static Result<User, String> parse(Object? json) => switch (json) {
    {
      'login': String login,
      'email': String email,
      'wallet': int wallet,
      'correction_point': int correctionPoints,
      'location': String? location,
      'image': {'link': String? imageUrl},
      'cursus_users': List<Object?> cursusUsers,
    } =>
      // unwrap the list's Result with a nested switch.
      switch (sequence(cursusUsers.map(CursusUser.parse))) {
        Ok(value: final cursus) => Ok(
          User(
            login: login,
            email: email,
            wallet: wallet,
            correctionPoints: correctionPoints,
            location: location,
            imageUrl: imageUrl,
            cursus: cursus,
          ),
        ),
        Err(:final error) => Err(error),
      },
    _ => Err('unexpected user JSON'),
  };
}

/// One entry of the API's `cursus_users` (Piscine, 42cursus, …).
class const CursusUser(final String slug, final double level) {
  static Result<CursusUser, String> parse(Object? json) => switch (json) {
    // JSON gives `0` as an int and `7.42` as a double: match num, convert.
    {'cursus': {'slug': String slug}, 'level': num level} => Ok(
      CursusUser(slug, level.toDouble()),
    ),
    _ => Err('unexpected cursus_users entry'),
  };
}
