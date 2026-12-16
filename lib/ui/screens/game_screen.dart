
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/board.dart';
import '../../core/economy.dart';
import '../../core/game_session.dart';
import '../../core/level.dart';
import '../painters/skins.dart';
import '../palette.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import 'result_sheet.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level, required this.mode});

  final LevelDef level;
  final GameMode mode;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late GameSession session;
  final _boardKey = GlobalKey<BoardViewState>();
  final _timer = Stopwatch();
  Move? _hint;
  bool _busy = false;
  bool _resultShown = false;

  AppController get app => AppScope.read(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    session = AppScope.read(context).startLevel(widget.level, widget.mode);
    _timer.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // State is committed on every pour; finish visuals and save.
      _boardKey.currentState?.finishAnimations();
      if (!session.isWon) app.saveAttempt(session);
      _timer.stop();
    } else if (state == AppLifecycleState.resumed) {
      _timer.start();
    }
  }

  void _onPoured(Poured p) {
    _hint = null;
    app.saveAttempt(session);
    setState(() {});
  }

  void _onPourDone(Poured p) {
    if (p.won && !_resultShown) {
      _resultShown = true;
      _timer.stop();
      final reward = app.completeLevel(session, _timer.elapsed);
      _showResult(reward);
    }
    setState(() {});
  }

  Future<void> _showResult(LevelReward reward) async {
    final next = await showResultSheet(context, session: session, reward: reward);
    if (!mounted) return;
    await app.maybeShowInterstitial();
    if (!mounted) return;
    if (next == ResultAction.next && widget.mode == GameMode.adventure &&
        widget.level.number < app.adventureCount) {
      final level = app.adventureLevel(widget.level.number + 1);
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => GameScreen(level: level, mode: GameMode.adventure),
      ));
    } else {
      Navigator.of(context).pop();
    }
  }

  void _undo() {
    if (session.undo()) {
      _hint = null;
      app.saveAttempt(session);
      setState(() {});
    }
  }

  void _restart() {
    if (session.inputLocked) return;
    session.restart();
    _hint = null;
    app.saveAttempt(session);
    setState(() {});
  }

  Future<void> _booster(String kind) async {
    if (_busy || session.inputLocked || session.isWon) return;
    final isHint = kind == 'hint';
    if (!isHint && !session.canAddExtraBottle) {
      showToast(context, 'Only one Extra Bottle per attempt.');
      return;
    }
    final source = await _chooseSource(kind);
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    final result = isHint
        ? await app.useHint(session, source)
        : await app.useExtraBottle(session, source);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result.ok && isHint) _hint = result.hint;
    });
    if (!result.ok) _explainFailure(result.failure!);
  }

  void _explainFailure(BoosterFailure f) {
    switch (f) {
      case BoosterFailure.noSolution:
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('The brew is stuck'),
            content: const Text(
                'There is no way to finish from here. Undo a few pours or restart the level. '
                'No Gold was used.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _undo();
                },
                child: const Text('Undo'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _restart();
                },
                child: const Text('Restart'),
              ),
            ],
          ),
        );
      case BoosterFailure.notEnoughGold:
        showToast(context, 'Not enough Gold.');
      case BoosterFailure.adUnavailable:
        showToast(context, 'No video available right now. Try again later.');
      case BoosterFailure.adNotCompleted:
        showToast(context, 'Watch the whole video to get the reward.');
      case BoosterFailure.limitReached:
        showToast(context, 'Nothing left to use.');
    }
  }

  Future<BoosterSource?> _chooseSource(String kind) {
    final isHint = kind == 'hint';
    final cost = isHint ? app.economy.config.hintCost : app.economy.config.extraBottleCost;
    final have = app.economy.inventory(kind);
    return showModalBottomSheet<BoosterSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ValueListenableBuilder<bool>(
            valueListenable: app.ads.rewardedAvailable,
            builder: (ctx, adReady, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(isHint ? 'Hint' : 'Extra Bottle',
                    style: const TextStyle(fontSize: 22, color: AppColors.parchment)),
                const SizedBox(height: 6),
                Text(
                  isHint
                      ? 'Shows which bottle to pour into which. You still make the move.'
                      : 'Adds one empty bottle for this attempt.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.parchment),
                ),
                const SizedBox(height: 16),
                if (have > 0) ...[
                  AtelierButton(
                    label: 'Use one ($have left)',
                    primary: true,
                    onPressed: () => Navigator.pop(ctx, BoosterSource.inventory),
                  ),
                  const SizedBox(height: 10),
                ],
                AtelierButton(
                  label: 'Use $cost Gold',
                  onPressed: app.save.gold >= cost
                      ? () => Navigator.pop(ctx, BoosterSource.gold)
                      : null,
                ),
                const SizedBox(height: 10),
                AtelierButton(
                  label: adReady ? 'Watch a video' : 'Video not available',
                  icon: Icons.play_circle_outline,
                  onPressed: adReady ? () => Navigator.pop(ctx, BoosterSource.ad) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final settings = app.save.settings;
    final title = widget.mode == GameMode.daily
        ? 'Daily Ritual'
        : 'Level ${widget.level.number}';
    final hintCount = app.economy.inventory('hint');
    final bottleCount = app.economy.inventory('extraBottle');
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !session.isWon) {
          app.saveAttempt(session);
          app.abandonLevel(session, _timer.elapsed);
        }
      },
      child: SceneScaffold(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, color: AppColors.parchment),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                color: AppColors.parchment,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                        Text(
                          '${widget.mode == GameMode.daily ? Economy.dateKey(app.nowUtc) : Chapter.forLevel(widget.level.number).title}'
                          '${widget.level.hasMystery ? ' · Mystery' : ''}'
                          ' · Moves ${session.moveCount}',
                          style: TextStyle(
                              color: AppColors.parchment.withValues(alpha: 0.7),
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const GoldChip(),
                ],
              ),
            ),
            if (widget.mode == GameMode.adventure && widget.level.number <= 3)
              _TutorialHint(number: widget.level.number),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: BoardView(
                  key: _boardKey,
                  session: session,
                  style: BottleStyle.of(app.save.selectedSkin),
                  showSymbols: settings.showSymbols,
                  reduceMotion: settings.reduceMotion,
                  haptics: settings.haptics,
                  hint: _hint,
                  onPoured: _onPoured,
                  onPourAnimationDone: _onPourDone,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ToolButton(
                    icon: Icons.undo,
                    label: 'Undo',
                    onPressed: session.canUndo && !session.inputLocked ? _undo : null,
                  ),
                  _ToolButton(
                    icon: Icons.refresh,
                    label: 'Restart',
                    onPressed: session.isWon ? null : _restart,
                  ),
                  _ToolButton(
                    icon: Icons.lightbulb_outline,
                    label: 'Hint',
                    badge: hintCount > 0 ? '$hintCount' : null,
                    onPressed: _busy || session.isWon ? null : () => _booster('hint'),
                  ),
                  _ToolButton(
                    icon: Icons.science_outlined,
                    label: 'Bottle',
                    badge: bottleCount > 0 ? '$bottleCount' : null,
                    onPressed: _busy || session.isWon || !session.canAddExtraBottle
                        ? null
                        : () => _booster('extraBottle'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialHint extends StatelessWidget {
  const _TutorialHint({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    final text = switch (number) {
      1 => 'Tap a bottle, then tap another to pour. Pour onto the same color or into an empty bottle.',
      2 => 'Fill each bottle with a single color to brew the potion. Undo is always free.',
      _ => 'Stuck? Hint shows the next pour, and Extra Bottle gives you more room.',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.parchment.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.ink)),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, this.onPressed, this.badge});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: badge != null,
                  label: Text(badge ?? ''),
                  backgroundColor: AppColors.gold,
                  textColor: AppColors.ink,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.wood,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                    ),
                    child: Icon(icon, color: AppColors.parchment),
                  ),
                ),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(color: AppColors.parchment, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

