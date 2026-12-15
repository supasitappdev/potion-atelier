import 'package:material_ui/material_ui.dart';

import '../../core/game_session.dart';
import '../../core/level.dart';
import '../palette.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SceneScaffold(
      title: 'Adventure',
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: kToolbarHeight)),
          for (final chapter in Chapter.values) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  '${chapter.title}  ·  ${chapter.firstLevel}-${chapter.lastLevel}',
                  style: const TextStyle(
                      color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.count(
                crossAxisCount: 5,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  for (var n = chapter.firstLevel;
                      n <= chapter.lastLevel && n <= app.adventureCount;
                      n++)
                    _LevelTile(number: n),
                ],
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final level = app.adventureLevel(number);
    final unlocked = app.isUnlocked(number);
    final done = app.isCompleted(level);
    return Semantics(
      button: unlocked,
      label: 'Level $number${done ? ', completed' : unlocked ? '' : ', locked'}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: unlocked
            ? () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => GameScreen(level: level, mode: GameMode.adventure)))
            : null,
        child: Container(
          decoration: BoxDecoration(
            color: done
                ? AppColors.gold
                : unlocked
                    ? AppColors.wood
                    : Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
            border: level.hard && unlocked
                ? Border.all(color: const Color(0xFFE5484D), width: 2)
                : null,
          ),
          child: Center(
            child: unlocked
                ? Text('$number',
                    style: TextStyle(
                        color: done ? AppColors.ink : AppColors.parchment,
                        fontWeight: FontWeight.bold))
                : const Icon(Icons.lock_outline, color: Colors.white38, size: 18),
          ),
        ),
      ),
    );
  }
}
