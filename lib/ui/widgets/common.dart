import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../art/art.dart';
import '../palette.dart';

/// Gives screens access to the [AppController] without extra packages.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// Painted background + safe area for every screen.
class SceneScaffold extends StatelessWidget {
  const SceneScaffold({
    super.key,
    required this.child,
    this.title,
    this.actions,
    this.background = Art.home,
    this.dim = 0.0,
  });

  final Widget child;
  final String? title;
  final List<Widget>? actions;

  /// Asset path of the background painting.
  final String background;

  /// Extra darkening (0-1) for busy screens like lists.
  final double dim;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepIndigo,
      appBar: title == null
          ? null
          : AppBar(
              title: Text(
                title!,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold,
                  shadows: _textShadow,
                ),
              ),
              backgroundColor: Colors.transparent,
              foregroundColor: AppColors.cream,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              actions: actions,
            ),
      extendBodyBehindAppBar: title != null,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              background,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: AppColors.deepIndigo),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35 + dim * 0.4),
                    Colors.black.withValues(alpha: dim * 0.4),
                    Colors.black.withValues(alpha: dim * 0.4),
                  ],
                  stops: const [0, 0.18, 1],
                ),
              ),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

const _textShadow = [
  Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2)),
];

class GoldChip extends StatelessWidget {
  const GoldChip({super.key});

  @override
  Widget build(BuildContext context) {
    final gold = AppScope.of(context).save.gold;
    return Semantics(
      label: '$gold Gold',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 3, 14, 3),
        decoration: BoxDecoration(
          color: AppColors.deepIndigo.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ArtImage(Art.coin, size: 26),
            const SizedBox(width: 6),
            Text(
              '$gold',
              style: const TextStyle(
                color: AppColors.cream,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gold (primary) or purple (secondary) pill button from the mockup, drawn
/// in code with gradients so it scales to any label.
class AtelierButton extends StatelessWidget {
  const AtelierButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.primary = false,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;

  /// Painted icon (assets/images/icons); wins over [icon].
  final String? iconAsset;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = primary ? AppColors.ink : AppColors.cream;
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: primary
            ? const [Color(0xFFFFE7A3), AppColors.gold, AppColors.goldDeep]
            : const [Color(0xFF6E4AA8), AppColors.wood, Color(0xFF3F2768)],
      ),
      border: Border.all(
        color: primary
            ? const Color(0xFF8A5418)
            : AppColors.gold.withValues(alpha: 0.85),
        width: 2,
      ),
      boxShadow: const [
        BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: subtitle == null ? label : '$label, $subtitle',
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: decoration,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onPressed,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 18,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (iconAsset != null) ...[
                      ArtImage(iconAsset!, size: 34),
                      const SizedBox(width: 10),
                    ] else if (icon != null) ...[
                      Icon(icon, color: fg),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: fg,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: fg.withValues(alpha: 0.85),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round purple button with a gold ring and a painted icon, plus a label.
class RoundArtButton extends StatelessWidget {
  const RoundArtButton({
    super.key,
    required this.iconAsset,
    required this.label,
    required this.onPressed,
    this.badge,
    this.size = 60,
  });

  final String iconAsset;
  final String label;
  final VoidCallback? onPressed;
  final String? badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: badge == null ? label : '$label, $badge left',
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: badge != null,
                  label: Text(
                    badge ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: AppColors.rose,
                  textColor: Colors.white,
                  offset: const Offset(-2, 2),
                  child: Container(
                    width: size,
                    height: size,
                    padding: EdgeInsets.all(size * 0.14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xFF6A47A6), AppColors.nightPurple],
                      ),
                      border: Border.all(color: AppColors.gold, width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ArtImage(iconAsset),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    shadows: _textShadow,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cream parchment card or dark purple panel with a gold edge.
BoxDecoration panelDecoration({
  bool cream = false,
  Color? border,
  double width = 1.5,
}) => BoxDecoration(
  color: cream ? AppColors.cream : AppColors.panel.withValues(alpha: 0.92),
  borderRadius: BorderRadius.circular(18),
  border: Border.all(
    color: border ?? AppColors.gold.withValues(alpha: 0.7),
    width: width,
  ),
  boxShadow: const [
    BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
  ],
);

/// Small gold pill used for prices and "Use" buttons.
class PricePill extends StatelessWidget {
  const PricePill({
    super.key,
    required this.label,
    required this.onPressed,
    this.coin = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool coin;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: coin ? '$label Gold' : label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE7A3), AppColors.gold, AppColors.goldDeep],
              ),
              border: Border.all(color: const Color(0xFF8A5418), width: 1.5),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (coin) ...[
                        const ArtImage(Art.coin, size: 18),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        label,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(color: AppColors.cream)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.7)),
        ),
      ),
    );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.nightPurple,
    brightness: Brightness.dark,
    primary: AppColors.gold,
    onPrimary: AppColors.ink,
    surface: AppColors.panel,
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
    side: BorderSide(color: AppColors.gold.withValues(alpha: 0.7), width: 1.5),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.deepIndigo,
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.panel,
      shape: rounded,
      titleTextStyle: const TextStyle(
        color: AppColors.gold,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: const TextStyle(color: AppColors.cream, fontSize: 14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(
          color: AppColors.gold.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? AppColors.gold : AppColors.cream,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? AppColors.wood : Colors.black38,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.gold),
    ),
  );
}

/// Purple panel that hosts ListTiles (keeps their ink visible).
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Material(
      color: AppColors.panel.withValues(alpha: 0.92),
      elevation: 3,
      shadowColor: Colors.black54,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: AppColors.gold.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: child,
    ),
  );
}
