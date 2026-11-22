import '../core/result.dart';

class const User({
  required final String login,
  required final String email,
  required final int wallet,
  required final int correctionPoints,
  required final String? location,
  required final String? imageUrl,
  required final List<CursusUser> cursus,
  required final List<Project> projects,
}) {
  CursusUser? get _cursus42 =>
      cursus.where((c) => c.slug == '42cursus').firstOrNull;

  /// Main-curriculum level; null for students who only did the Piscine.
  double? get level42 => _cursus42?.level;

  List<Skill> get skills42 => _cursus42?.skills ?? const [];

  static Result<User, String> parse(Object? json) => switch (json) {
    {
      'login': String login,
      'email': String email,
      'wallet': int wallet,
      'correction_point': int correctionPoints,
      'location': String? location,
      'image': {'link': String? imageUrl},
      'cursus_users': List<Object?> cursusUsers,
      'projects_users': List<Object?> projectsUsers,
    } =>
      // Two Results at once: match on a record of both
      switch ((
        sequence(cursusUsers.map(CursusUser.parse)),
        sequence(projectsUsers.map(Project.parse)),
      )) {
        (Ok(value: final cursus), Ok(value: final projects)) => Ok(
          User(
            login: login,
            email: email,
            wallet: wallet,
            correctionPoints: correctionPoints,
            location: location,
            imageUrl: imageUrl,
            cursus: cursus,
            // Drop the nulls (projects not graded yet)
            projects: projects.nonNulls.toList(),
          ),
        ),
        (Err(:final error), _) || (_, Err(:final error)) => Err(error),
      },
    _ => Err('unexpected user JSON'),
  };
}

/// One entry of the API's `cursus_users` (Piscine, 42cursus, …).
class const CursusUser(
  final String slug,
  final double level,
  final List<Skill> skills,
) {
  static Result<CursusUser, String> parse(Object? json) => switch (json) {
    // JSON gives `0` as an int and `7.42` as a double: match num, convert.
    {
      'cursus': {'slug': String slug},
      'level': num level,
      'skills': List<Object?> skillsJson,
    } =>
      switch (sequence(skillsJson.map(Skill.parse))) {
        Ok(value: final skills) => Ok(
          CursusUser(slug, level.toDouble(), skills),
        ),
        Err(:final error) => Err(error),
      },
    _ => Err('unexpected cursus_users entry: $json'),
  };
}

class const Skill(final String name, final double level) {
  static Result<Skill, String> parse(Object? json) => switch (json) {
    {'name': String name, 'level': num level} => Ok(
      Skill(name, level.toDouble()),
    ),
    _ => Err('unexpected skill: $json'),
  };
}

/// A graded project from the API's `projects_users`, passed or failed.
class const Project(final String name, final int mark, final bool validated) {
  /// Ok(null) for a project that isn't graded yet: not an error, just not shown
  static Result<Project?, String> parse(Object? json) => switch (json) {
    {
      'status': 'finished',
      'final_mark': int mark,
      'validated?': bool validated,
      'project': {'name': String name},
    } =>
      Ok(Project(name, mark, validated)),
    // In progress, waiting for a correction, or finished without a mark
    // lenient on purpose, one odd entry shouldn't hide a whole profile.
    {'status': String _, 'project': {'name': String _}} => const Ok(null),
    _ => Err('unexpected projects_users entry: $json'),
  };
}
