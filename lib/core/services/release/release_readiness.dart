abstract final class ReleaseReadinessCheck {
  static const String appName = 'WorldPuzzle Master';
  static const String suggestedVersion = '1.0.0+1';
  static const bool offlineFirst = true;
  static const bool paidDependenciesRequired = false;

  static const List<String> preReleaseCommands = [
    'flutter pub get',
    'flutter analyze',
    'flutter test',
    'flutter build appbundle --release',
    'flutter build apk --release',
  ];

  static const List<String> offlineQaChecklist = [
    'Airplane mode / network off mein splash, profile setup, aur home load hon',
    'Level 1 complete karne par next level unlock aur XP/crystals award hon',
    'Same level replay karne par XP/crystals duplicate na hon, sirf best stats improve hon',
    'Achievements claim aur Inventory cosmetics unlock/equip persist hon',
    'Sound aur Haptics toggles settings restart ke baad bhi save rahein',
  ];
}