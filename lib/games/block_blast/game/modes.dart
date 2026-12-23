import '../services/storage.dart';

enum GameMode { classic, zen, daily, rush }

class ModeInfo {
  final String id, title, sub, icon;
  const ModeInfo(this.id, this.title, this.sub, this.icon);
}

const Map<GameMode, ModeInfo> kModes = {
  GameMode.classic: ModeInfo('classic', 'Classic', 'Play until the board fills up', 'crown'),
  GameMode.zen: ModeInfo('zen', 'Zen', 'No game over. Just relax', 'leaf'),
  GameMode.daily: ModeInfo('daily', 'Daily', 'Same pieces for everyone today', 'calendar'),
  GameMode.rush: ModeInfo('rush', 'Time Rush', '90 seconds. Lines add time', 'timer'),
};

/// Score needed in today's Daily challenge to win the bonus.
const int kDailyTarget = 1500;
const int kDailyBonus = 40;

/// Seconds at the start of a Time Rush, and seconds added per cleared line.
const double kRushStart = 90;
const double kRushPerLine = 2;

/// Best score for a mode (Daily keeps one best per day).
int bestFor(GameMode m) {
  switch (m) {
    case GameMode.classic:
      return Store.best;
    case GameMode.zen:
      return Store.geti('best_zen');
    case GameMode.rush:
      return Store.geti('best_rush');
    case GameMode.daily:
      return Store.geti('best_daily_$today');
  }
}

void setBestFor(GameMode m, int v) {
  switch (m) {
    case GameMode.classic:
      Store.best = v;
      break;
    case GameMode.zen:
      Store.seti('best_zen', v);
      break;
    case GameMode.rush:
      Store.seti('best_rush', v);
      break;
    case GameMode.daily:
      Store.seti('best_daily_$today', v);
      break;
  }
}

bool get dailyBonusClaimed => Store.geti('daily_bonus_day') == today;

/// Today's Daily seed: the same for every player on the same date.
int get dailySeed => today * 7919 + 1301;
