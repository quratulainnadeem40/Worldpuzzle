import 'package:hive_flutter/hive_flutter.dart';
import 'package:world_puzzle/core/errors/failures.dart';
import '../constants/storage_keys.dart';


class HiveStorageService {
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Hive.initFlutter();
      await Future.wait([
        Hive.openBox(StorageKeys.profileBox),
        Hive.openBox(StorageKeys.progressBox),
        Hive.openBox(StorageKeys.levelProgressBox),
        Hive.openBox(StorageKeys.walletBox),
        Hive.openBox(StorageKeys.inventoryBox),
        Hive.openBox(StorageKeys.achievementsBox),
        Hive.openBox(StorageKeys.dailyBox),
        Hive.openBox(StorageKeys.syncQueueBox),
        Hive.openBox<dynamic>(StorageKeys.settingsBox),
      ]);
      _initialized = true;
    } catch (e) {
      throw LocalStorageFailure(
        'Local storage initialization failed: $e',
        code: 'HIVE_INIT_ERROR',
      );
    }
  }

  Box mapBox(String boxName) {
    if (!_initialized || !Hive.isBoxOpen(boxName)) {
      throw LocalStorageFailure(
        'Box "$boxName" is not open.',
        code: 'HIVE_BOX_CLOSED',
      );
    }
    return Hive.box(boxName);
  }

  Box<dynamic> settingsBox() {
    if (!_initialized || !Hive.isBoxOpen(StorageKeys.settingsBox)) {
      throw const LocalStorageFailure(
        'Settings box is not open.',
        code: 'HIVE_SETTINGS_CLOSED',
      );
    }
    return Hive.box<dynamic>(StorageKeys.settingsBox);
  }
}