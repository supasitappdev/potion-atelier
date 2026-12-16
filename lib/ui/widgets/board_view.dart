import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/board.dart';
import '../../core/game_session.dart';
import '../painters/board_painter.dart';
import '../art/art.dart';
import '../painters/skins.dart';

/// Interactive board. Taps go to the [GameSession]; legal pours are committed
/// there immediately and then animated here with input locked.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.session,
    required this.style,
    required this.showSymbols,
    required this.reduceMotion,
    required this.haptics,
    required this.onPoured,
    required this.onPourAnimationDone,
    this.hint,
  });

  final GameSession session;
  final BottleStyle style;
  final bool showSymbols;
  final bool reduceMotion;
  final bool haptics;
  final Move? hint;

  /// Called right after a pour is committed (save here).
  final void Function(Poured poured) onPoured;

  /// Called once the pour animation finished and input is unlocked.
  final void Function(Poured poured) onPourAnimationDone;

  @override
  State<BoardView> createState() => BoardViewState();
}

class BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  late final AnimationController _pour;
  late final AnimationController _shake;
  late final AnimationController _sparkle;
  Poured? _current;
  int? _shakeIndex;
  List<Rect> _slots = const [];
  ui.Image? _sprite;

  void _loadSprite() {
    final asset = widget.style.spriteAsset;
    _sprite = SpriteCache.peek(asset);
    if (_sprite != null) return;
    SpriteCache.load(asset).then((img) {
      if (mounted && img != null && widget.style.spriteAsset == asset) {
        setState(() => _sprite = img);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _pour = AnimationController(vsync: this)
      ..addListener(() => setState(() {}))
      ..addStatusListener(_onPourStatus);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..addListener(() => setState(() {}));
    _sparkle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..addListener(() => setState(() {}));
    _syncSparkle();
    _loadSprite();
  }

  /// The twinkle only runs while a finished bottle is on screen (and motion
  /// is allowed), so an idle board costs no frames.
  void _syncSparkle() {
    final want = !widget.reduceMotion && _hasComplete;
    if (want && !_sparkle.isAnimating) _sparkle.repeat();
    if (!want && _sparkle.isAnimating) _sparkle.stop();
  }

  bool get _hasComplete {
    final b = widget.session.board;
    for (var i = 0; i < b.bottleCount; i++) {
      if (b.isComplete(i)) return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSparkle();
    if (oldWidget.style.skinId != widget.style.skinId) _loadSprite();
  }

  @override
  void dispose() {
    // If the screen closes mid-pour the board is already committed, so
    // nothing is lost; just make sure input is not left locked.
    if (_current != null && !widget.session.isWon) {
      widget.session.inputLocked = false;
    }
    _pour.dispose();
    _shake.dispose();
    _sparkle.dispose();
    super.dispose();
  }

  void _onPourStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final done = _current;
    _current = null;
    if (!widget.session.isWon) widget.session.inputLocked = false;
    _syncSparkle();
    setState(() {});
    if (done != null) widget.onPourAnimationDone(done);
  }

  /// Skips any running animation (used when the app goes to background).
  void finishAnimations() {
    if (_pour.isAnimating) _pour.value = 1.0;
  }

  void _handleTap(Offset pos) {
    final index = _hit(pos);
    if (index == null) return;
    final outcome = widget.session.tap(index);
    switch (outcome) {
      case Selected():
      case Deselected():
        if (widget.haptics) HapticFeedback.selectionClick();
        setState(() {});
      case IllegalPour(:final to):
        if (widget.haptics) HapticFeedback.lightImpact();
        _shakeIndex = to;
        if (!widget.reduceMotion) _shake.forward(from: 0);
        setState(() {});
      case Poured():
        widget.session.inputLocked = true;
        _current = outcome;
        widget.onPoured(outcome);
        if (widget.haptics) HapticFeedback.lightImpact();
        _pour.duration = Duration(
          milliseconds: widget.reduceMotion ? 180 : 720,
        );
        _pour.forward(from: 0);
      case Ignored():
        break;
    }
  }

  int? _hit(Offset pos) {
    for (var i = 0; i < _slots.length; i++) {
      // Generous hitbox: the bottle rect plus padding, same for every skin.
      if (_slots[i].inflate(10).contains(pos)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final cur = _current;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _slots = layoutBottles(size, s.board.bottleCount, s.board.capacity);
        return Semantics(
          label: 'Potion board with ${s.board.bottleCount} bottles',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _handleTap(d.localPosition),
            child: CustomPaint(
              size: size,
              painter: BoardPainter(
                board: s.board,
                slots: _slots,
                style: widget.style,
                showSymbols: widget.showSymbols,
                selected: s.selected,
                hint: widget.hint,
                shakeIndex: _shakeIndex,
                shake: _shake.isAnimating ? _shake.value : 0,
                sparkle: _sparkle.value,
                sprite: _sprite,
                pour: cur == null
                    ? null
                    : PourAnimation(
                        from: cur.move.from,
                        to: cur.move.to,
                        count: cur.move.count,
                        color: cur.before.bottles[cur.move.from].last,
                        before: cur.before,
                        t: _pour.value,
                        reduceMotion: widget.reduceMotion,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
