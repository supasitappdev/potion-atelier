import 'package:material_ui/material_ui.dart';

import '../../core/economy.dart';
import '../../core/game_session.dart';
import '../palette.dart';
import '../widgets/common.dart';

enum ResultAction { next, home }

Future<ResultAction> showResultSheet(
  BuildContext context, {
  required GameSession session,
  required LevelReward reward,
}) async {
  final r = await showModalBottomSheet<ResultAction>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    builder: (_) => _ResultSheet(session: session, reward: reward),
  );
  return r ?? ResultAction.home;
}

class _ResultSheet extends StatefulWidget {
  const _ResultSheet({required this.session, required this.reward});
  final GameSession session;
  final LevelReward reward;

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  int _doubled = 0;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final reward = widget.reward;
    final daily = widget.session.mode == GameMode.daily;
    final canDouble = reward.gold > 0 && _doubled == 0;
    final isLast = !daily && widget.session.level.number >= app.adventureCount;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.gold, size: 48),
            const SizedBox(height: 8),
            Text(daily ? 'Daily Ritual complete!' : 'Potion brewed!',
                style: const TextStyle(
                    fontSize: 26, color: AppColors.parchment, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${widget.session.moveCount} pours',
                style: const TextStyle(color: AppColors.parchment)),
            const SizedBox(height: 14),
            if (reward.gold > 0)
              Text('+${reward.gold + _doubled} Gold',
                  style: const TextStyle(
                      fontSize: 22, color: AppColors.gold, fontWeight: FontWeight.bold))
            else
              Text(daily ? 'Already claimed today' : 'Replay: no Gold this time',
                  style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.7))),
            if (daily) ...[
              const SizedBox(height: 6),
              Text('Streak: ${app.save.streak} day${app.save.streak == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppColors.parchment)),
            ],
            for (final p in reward.newPotions) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.parchment,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('New recipe in your Grimoire: ${p.name}',
                    style: const TextStyle(color: AppColors.ink)),
              ),
            ],
            const SizedBox(height: 18),
            if (canDouble)
              ValueListenableBuilder<bool>(
                valueListenable: app.ads.rewardedAvailable,
                builder: (context, ready, _) => ready
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AtelierButton(
                          label: 'Double it',
                          subtitle: 'Watch a short video',
                          icon: Icons.play_circle_outline,
                          onPressed: _busy
                              ? null
                              : () async {
                                  setState(() => _busy = true);
                                  final extra = await app.doubleReward(reward);
                                  if (!mounted) return;
                                  setState(() {
                                    _busy = false;
                                    _doubled = extra;
                                  });
                                },
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            if (!daily && !isLast)
              AtelierButton(
                label: 'Next level',
                primary: true,
                onPressed: _busy ? null : () => Navigator.pop(context, ResultAction.next),
              ),
            const SizedBox(height: 10),
            AtelierButton(
              label: 'Back to the atelier',
              onPressed: _busy ? null : () => Navigator.pop(context, ResultAction.home),
            ),
          ],
        ),
      ),
    );
  }
}
