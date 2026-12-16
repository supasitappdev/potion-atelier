import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/board.dart';
import '../../core/economy.dart';
import '../../core/game_session.dart';
import '../../core/level.dart';
import '../art/art.dart';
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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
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
    final next = await showResultSheet(
      context,
      session: session,
      reward: reward,
    );
    if (!mounted) return;
    await app.maybeShowInterstitial();
    if (!mounted) return;
    if (next == ResultAction.next &&
        widget.mode == GameMode.adventure &&
        widget.level.number < app.adventureCount) {
      final level = app.adventureLevel(widget.level.number + 1);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameScreen(level: level, mode: GameMode.adventure),
        ),
      );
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
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArtImage(Art.mascot('sad'), size: 110),
                const SizedBox(height: 8),
                const Text(
                  'There is no way to finish from here. Undo a few pours or restart the level. '
                  'No Gold was used.',
                ),
              ],
            ),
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
    final cost = isHint
        ? app.economy.config.hintCost
        : app.economy.config.extraBottleCost;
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
                ArtImage(
                  isHint ? Art.mascot('thinking') : Art.icon('extra_bottle'),
                  size: 96,
                ),
                Text(
                  isHint ? 'Hint' : 'Extra Bottle',
                  style: const TextStyle(
                    fontSize: 22,
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
                    onPressed: () =>
                        Navigator.pop(ctx, BoosterSource.inventory),
                  ),
                  const SizedBox(height: 10),
                ],
                AtelierButton(
                  label: 'Use $cost Gold',
                  iconAsset: Art.coin,
                  onPressed: app.save.gold >= cost
                      ? () => Navigator.pop(ctx, BoosterSource.gold)
                      : null,
                ),
                const SizedBox(height: 10),
                AtelierButton(
                  label: adReady ? 'Watch a video' : 'Video not available',
                  iconAsset: Art.icon('video_ad'),
                  onPressed: adReady
                      ? () => Navigator.pop(ctx, BoosterSource.ad)
                      : null,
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
        background: widget.mode == GameMode.daily
            ? Art.daily
            : Art.gameplay(app.save.selectedTheme),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.cream,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            shadows: [
                              Shadow(color: Colors.black87, blurRadius: 6),
                            ],
                          ),
                        ),
                        Text(
                          '${widget.mode == GameMode.daily ? Economy.dateKey(app.nowUtc) : Chapter.forLevel(widget.level.number).title}'
                          '${widget.level.hasMystery ? ' · Mystery' : ''}'
                          ' · Moves ${session.moveCount}',
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.85),
                            fontSize: 12,
                            shadows: const [
                              Shadow(color: Colors.black87, blurRadius: 4),
                            ],
                          ),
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
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  RoundArtButton(
                    iconAsset: Art.icon('undo'),
                    label: 'Undo',
                    size: 56,
                    onPressed: session.canUndo && !session.inputLocked
                        ? _undo
                        : null,
                  ),
                  RoundArtButton(
                    iconAsset: Art.icon('restart'),
                    label: 'Restart',
                    size: 56,
                    onPressed: session.isWon ? null : _restart,
                  ),
                  RoundArtButton(
                    iconAsset: Art.icon('hint'),
                    label: 'Hint',
                    size: 56,
                    badge: hintCount > 0 ? '$hintCount' : null,
                    onPressed: _busy || session.isWon
                        ? null
                        : () => _booster('hint'),
                  ),
                  RoundArtButton(
                    iconAsset: Art.icon('extra_bottle'),
                    label: 'Bottle',
                    size: 56,
                    badge: bottleCount > 0 ? '$bottleCount' : null,
                    onPressed:
                        _busy || session.isWon || !session.canAddExtraBottle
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
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: panelDecoration(cream: true),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (number == 1) ...[
            const SizedBox(width: 8),
            ArtImage(Art.item('hand_pointer'), size: 44),
          ],
        ],
      ),
    );
  }
}
