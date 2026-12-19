/// The signed-in account (or a local guest profile).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.dailyGoalMinutes = 120,
    this.isGuest = false,
  });

  final String id;
  final String name;
  final String email;
  final int dailyGoalMinutes;
  final bool isGuest;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        name: m['name'] as String,
        email: m['email'] as String,
        dailyGoalMinutes: (m['daily_goal_minutes'] as int?) ?? 120,
        isGuest: (m['is_guest'] as bool?) ?? false,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'daily_goal_minutes': dailyGoalMinutes,
        'is_guest': isGuest,
      };

  AppUser copyWith({String? name, int? dailyGoalMinutes}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
        isGuest: isGuest,
      );
}
