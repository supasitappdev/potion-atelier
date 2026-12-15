import 'level.dart';
import 'rng.dart';
import 'board.dart';

/// Picks today's Daily Ritual from the verified pool. Uses only the UTC date
/// and the rules version, so every player gets the same puzzle on the same day.
class DailyPicker {
  const DailyPicker(this.pool);

  final List<LevelDef> pool;

  LevelDef forDate(DateTime now) {
    final u = now.toUtc();
    final key = '${u.year}-${u.month}-${u.day}:r$rulesVersion';
    return pool[stableHash(key) % pool.length];
  }
}
