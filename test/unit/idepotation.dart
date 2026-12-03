import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:world_puzzle/core/constants/storage_keys.dart';
import 'package:world_puzzle/core/errors/puzzle_contracts.dart';
import 'package:world_puzzle/core/services/hive_storage_service.dart';
import 'package:world_puzzle/data/repositories/local_progress.dart';
import 'package:world_puzzle/features/worlds/domain/world_level_model.dart';

class _TestHiveStorage extends HiveStorageService {
  final Directory dir;
  _TestHiveStorage(this.dir);

  @override
  Future<void> init() async {
    Hive.init(dir.path);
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
  }

  @override
  Box mapBox(String boxName) => Hive.box(boxName);

  @override
  Box<dynamic> settingsBox() => Hive.box<dynamic>(StorageKeys.settingsBox);
}

void main() {
  test('First clear awards XP once and unlocks next level; replay does not duplicate XP', () async {
    final tempDir = await Directory.systemTemp.createTemp('world_puzzle_test_');
    final storage = _TestHiveStorage(tempDir);
    await storage.init();

    final repo = LocalProgressRepository(storage);
    final meta = SeedCatalog.crystalHavenLevels
        .map((l) => (levelId: l.levelId, worldId: l.worldId, number: l.number))
        .toList();

    const result = PuzzleResult(
      completed: true,
      moves: 2,
      elapsed: Duration(seconds: 6),
      stars: 3,
      xp: 50,
    );

    final firstSnap = await repo.recordLevelCompletion(
      playerId: 'guest_test',
      levelId: 'ch_01',
      worldId: 'world_01_crystal_haven',
      number: 1,
      nextLevelId: 'ch_02',
      result: result,
      allLevels: meta,
    );

    expect(firstSnap.totalXp, 50);
    expect(firstSnap.levels['ch_01']?.completed, isTrue);
    expect(firstSnap.levels['ch_02']?.unlocked, isTrue);

    final replaySnap = await repo.recordLevelCompletion(
      playerId: 'guest_test',
      levelId: 'ch_01',
      worldId: 'world_01_crystal_haven',
      number: 1,
      nextLevelId: 'ch_02',
      result: result,
      allLevels: meta,
    );

    expect(replaySnap.totalXp, 50);
    await Hive.close();
    await tempDir.delete(recursive: true);
  });
}