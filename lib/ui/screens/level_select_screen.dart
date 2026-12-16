import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/game_session.dart';
import '../../core/level.dart';
import '../art/art.dart';
import '../art/map_paths.g.dart';
import '../palette.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// Most levels shown on one copy of a chapter map. Long chapters repeat
/// their map (every other copy mirrored) and share levels evenly between the
/// copies, so markers never crowd on the path's tight bends.
const _levelsPerMap = 16;
const _bannerHeight = 64.0;

/// The adventure map: painted chapter maps stacked bottom (level 1) to top,
/// level markers placed along each map's traced path.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.deepIndigo,
      appBar: AppBar(
        title: const Text(
          'Adventure',
          style: TextStyle(
            color: AppColors.gold,
            fontWeight: FontWeight.bold,
            fontSize: 22,
            shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
          ),
        ),
        foregroundColor: AppColors.cream,
        backgroundColor: AppColors.deepIndigo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: GoldChip()),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth;
          final mapH = width * 16 / 9;
          final chapters = [
            for (final ch in Chapter.values)
              if (ch.firstLevel <= app.adventureCount) ch,
          ];
          // Start with the next level to play in the middle of the screen.
          final current = app.nextAdventureNumber.clamp(1, app.adventureCount);
          var offset = 0.0;
          for (final ch in chapters) {
            if (current > ch.lastLevel) {
              offset += _bannerHeight + _copies(ch, app.adventureCount) * mapH;
            } else {
              final local = _markerPos(
                ch,
                current,
                width,
                mapH,
                app.adventureCount,
              );
              offset +=
                  _bannerHeight +
                  (_copies(ch, app.adventureCount) * mapH - local.dy);
              break;
            }
          }
          _scroll ??= ScrollController(
            initialScrollOffset: math.max(0, offset - c.maxHeight / 2),
          );
          return CustomScrollView(
            controller: _scroll,
            reverse: true, // Level 1 at the bottom; the journey goes up.
            slivers: [
              for (final ch in chapters) ...[
                SliverToBoxAdapter(child: _ChapterBanner(chapter: ch)),
                SliverToBoxAdapter(
                  child: _ChapterMap(
                    chapter: ch,
                    width: width,
                    mapH: mapH,
                    maxLevel: app.adventureCount,
                  ),
                ),
              ],
              SliverToBoxAdapter(child: SizedBox(height: 8)),
            ],
          );
        },
      ),
    );
  }
}

int _copies(Chapter ch, int maxLevel) {
  final last = math.min(ch.lastLevel, maxLevel);
  return ((last - ch.firstLevel + 1) / _levelsPerMap).ceil().clamp(1, 99);
}

/// Position of a level's marker inside its chapter block (origin top-left).
Offset _markerPos(
  Chapter ch,
  int number,
  double width,
  double mapH, [
  int? maxLevel,
]) {
  final copies = _copies(ch, maxLevel ?? ch.lastLevel);
  final count =
      math.min(ch.lastLevel, maxLevel ?? ch.lastLevel) - ch.firstLevel + 1;
  final i = number - ch.firstLevel;
  int start(int c) => (c * count / copies).ceil();
  var copy = (i * copies) ~/ count;
  while (copy > 0 && i < start(copy)) {
    copy--;
  }
  while (copy < copies - 1 && i >= start(copy + 1)) {
    copy++;
  }
  final k = i - start(copy);
  final n = start(copy + 1) - start(copy);
  final (x, y) = _PathSampler.of(ch).at((k + 0.5) / n);
  final mirrored = copy.isOdd;
  final top = (copies - 1 - copy) * mapH;
  return Offset((mirrored ? 1 - x : x) * width, top + y * mapH);
}

/// Even spacing along a traced map path by arc length.
class _PathSampler {
  _PathSampler(this.points) {
    var acc = 0.0;
    lengths.add(0);
    for (var i = 1; i < points.length; i++) {
      final (x0, y0) = points[i - 1];
      final (x1, y1) = points[i];
      // Maps are 9:16, so weight y to measure real distance.
      acc += math.sqrt(math.pow(x1 - x0, 2) + math.pow((y1 - y0) * 16 / 9, 2));
      lengths.add(acc);
    }
  }

  final List<(double, double)> points;
  final lengths = <double>[];

  static final _cache = <Chapter, _PathSampler>{};
  static _PathSampler of(Chapter c) => _cache[c] ??= _PathSampler(
    chapterMapPaths[c] ?? const [(0.5, 0.95), (0.5, 0.05)],
  );

  /// t in 0..1 from the bottom of the map to the top.
  (double, double) at(double t) {
    final target = lengths.last * t.clamp(0.0, 1.0);
    for (var i = 1; i < lengths.length; i++) {
      if (lengths[i] >= target) {
        final seg = lengths[i] - lengths[i - 1];
        final f = seg == 0 ? 0.0 : (target - lengths[i - 1]) / seg;
        final (x0, y0) = points[i - 1];
        final (x1, y1) = points[i];
        return (x0 + (x1 - x0) * f, y0 + (y1 - y0) * f);
      }
    }
    return points.last;
  }
}

class _ChapterBanner extends StatelessWidget {
  const _ChapterBanner({required this.chapter});
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _bannerHeight,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.deepIndigo,
            AppColors.nightPurple,
            AppColors.deepIndigo,
          ],
        ),
      ),
      child: Semantics(
        header: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: panelDecoration(),
          child: Text(
            '${chapter.title}  ·  ${chapter.firstLevel}-${chapter.lastLevel}',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterMap extends StatelessWidget {
  const _ChapterMap({
    required this.chapter,
    required this.width,
    required this.mapH,
    required this.maxLevel,
  });

  final Chapter chapter;
  final double width;
  final double mapH;
  final int maxLevel;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final copies = _copies(chapter, maxLevel);
    final last = math.min(chapter.lastLevel, maxLevel);
    final allDone = [
      for (var n = chapter.firstLevel; n <= last; n++)
        app.isCompleted(app.adventureLevel(n)),
    ].every((d) => d);
    const marker = 44.0;
    return SizedBox(
      width: width,
      height: copies * mapH,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          for (var copy = 0; copy < copies; copy++)
            Positioned(
              left: 0,
              width: width,
              top: (copies - 1 - copy) * mapH,
              height: mapH,
              child: Transform.flip(
                flipX: copy.isOdd,
                child: _SeamFade(
                  fadeBottom: copy > 0,
                  fadeTop: copy < copies - 1,
                  child: ArtImage(
                    Art.map(chapter),
                    fit: BoxFit.fill,
                    width: width,
                    height: mapH,
                  ),
                ),
              ),
            ),
          // Chapter chest at the end of the road.
          Positioned(
            right: 12,
            top: 12,
            child: Semantics(
              label: allDone
                  ? '${chapter.title} complete'
                  : '${chapter.title} chest',
              child: ArtImage(
                Art.item(allDone ? 'chest_open' : 'chest_closed'),
                size: 64,
              ),
            ),
          ),
          for (var n = chapter.firstLevel; n <= last; n++)
            Builder(
              builder: (context) {
                final p = _markerPos(chapter, n, width, mapH, maxLevel);
                return Positioned(
                  left: p.dx - marker / 2,
                  top: p.dy - marker / 2,
                  width: marker,
                  height: marker,
                  child: _LevelMarker(
                    number: n,
                    current: n == app.nextAdventureNumber,
                  ),
                );
              },
            ),
          // The pointer goes on top of every marker, on the side away from
          // the next marker, with the finger aimed at the current level.
          if (app.nextAdventureNumber >= chapter.firstLevel &&
              app.nextAdventureNumber <= last)
            Builder(
              builder: (context) {
                final n = app.nextAdventureNumber;
                final p = _markerPos(chapter, n, width, mapH, maxLevel);
                final other = n < last
                    ? _markerPos(chapter, n + 1, width, mapH, maxLevel)
                    : n > chapter.firstLevel
                    ? _markerPos(chapter, n - 1, width, mapH, maxLevel)
                    : p.translate(0, -1);
                var dir = p - other;
                dir = dir.distance == 0
                    ? const Offset(0, -1)
                    : dir / dir.distance;
                // Keep the hand on screen near the left and right edges.
                final c = p + dir * 42;
                final center = Offset(c.dx.clamp(22.0, width - 22), c.dy);
                final v = p - center;
                final angle = math.atan2(v.dy, v.dx) - math.pi / 2;
                return Positioned(
                  left: center.dx - 20,
                  top: center.dy - 20,
                  width: 40,
                  height: 40,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: angle,
                      child: ArtImage(Art.item('hand_pointer')),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Softens the hard edge where two copies of a map meet with a band of
/// mist on both sides of the seam.
class _SeamFade extends StatelessWidget {
  const _SeamFade({
    required this.child,
    required this.fadeBottom,
    required this.fadeTop,
  });
  final Widget child;
  final bool fadeBottom;
  final bool fadeTop;

  static const _mist = Color(0xFFF3E6FF);

  Widget _band(bool top) => Positioned(
    left: 0,
    right: 0,
    top: top ? 0 : null,
    bottom: top ? null : 0,
    height: 46,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [_mist.withValues(alpha: 0.8), _mist.withValues(alpha: 0)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!fadeBottom && !fadeTop) return child;
    return Stack(
      fit: StackFit.expand,
      children: [child, if (fadeBottom) _band(false), if (fadeTop) _band(true)],
    );
  }
}

class _LevelMarker extends StatelessWidget {
  const _LevelMarker({required this.number, required this.current});
  final int number;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final level = app.adventureLevel(number);
    final unlocked = app.isUnlocked(number);
    final done = app.isCompleted(level);
    final ring = level.hard && unlocked
        ? AppColors.rose
        : current
        ? Colors.white
        : const Color(0xFF8A5418);
    return Semantics(
      button: unlocked,
      label:
          'Level $number'
          '${done
              ? ', completed'
              : unlocked
              ? ''
              : ', locked'}'
          '${level.hard ? ', hard' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: unlocked
            ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      GameScreen(level: level, mode: GameMode.adventure),
                ),
              )
            : null,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: done
                      ? const [
                          Color(0xFFFFE7A3),
                          AppColors.gold,
                          AppColors.goldDeep,
                        ]
                      : unlocked
                      ? const [
                          Color(0xFF8A66C8),
                          AppColors.wood,
                          AppColors.nightPurple,
                        ]
                      : const [Color(0xFF4A3F63), Color(0xFF2E2645)],
                ),
                border: Border.all(
                  color: unlocked ? ring : Colors.black45,
                  width: current || level.hard ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: current
                        ? AppColors.gold.withValues(alpha: 0.8)
                        : Colors.black54,
                    blurRadius: current ? 14 : 6,
                    offset: current ? Offset.zero : const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: unlocked
                  ? Text(
                      '$number',
                      style: TextStyle(
                        color: done ? AppColors.ink : AppColors.cream,
                        fontWeight: FontWeight.w900,
                        fontSize: number >= 100 ? 14 : 16,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(10),
                      child: ArtImage(
                        Art.icon('lock'),
                        color: Colors.white.withValues(alpha: 0.55),
                        colorBlendMode: BlendMode.modulate,
                      ),
                    ),
            ),
            if (done)
              Positioned(
                top: -10,
                right: -8,
                child: ArtImage(Art.item('star_full'), size: 22),
              ),
          ],
        ),
      ),
    );
  }
}
