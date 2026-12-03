class PlayerProfile {
  final String id;
  final String displayName;
  final String avatarId;
  final bool isGuest;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool reduceMotion;
  final DateTime createdAt;

  const PlayerProfile({
    required this.id,
    required this.displayName,
    required this.avatarId,
    required this.isGuest,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.reduceMotion = false,
    required this.createdAt,
  });

  PlayerProfile copyWith({
    String? displayName,
    String? avatarId,
    bool? isGuest,
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? reduceMotion,
  }) {
    return PlayerProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      avatarId: avatarId ?? this.avatarId,
      isGuest: isGuest ?? this.isGuest,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'displayName': displayName,
      'avatarId': avatarId,
      'isGuest': isGuest,
      'soundEnabled': soundEnabled,
      'hapticsEnabled': hapticsEnabled,
      'reduceMotion': reduceMotion,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PlayerProfile.fromMap(Map<dynamic, dynamic> map) {
    return PlayerProfile(
      id: (map['id'] as String?) ?? 'guest_local_player',
      displayName: (map['displayName'] as String?) ?? 'Explorer',
      avatarId: (map['avatarId'] as String?) ?? 'avatar_crystal_01',
      isGuest: (map['isGuest'] as bool?) ?? true,
      soundEnabled: (map['soundEnabled'] as bool?) ?? true,
      hapticsEnabled: (map['hapticsEnabled'] as bool?) ?? true,
      reduceMotion: (map['reduceMotion'] as bool?) ?? false,
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}