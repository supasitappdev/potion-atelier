import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../painters/background_painter.dart';
import '../palette.dart';

/// Gives screens access to the [AppController] without extra packages.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({super.key, required AppController controller, required super.child})
      : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// Themed background + safe area for every screen.
class SceneScaffold extends StatelessWidget {
  const SceneScaffold({super.key, required this.child, this.title, this.actions});

  final Widget child;
  final String? title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.forest,
      appBar: title == null
          ? null
          : AppBar(
              title: Text(title!),
              backgroundColor: Colors.transparent,
              foregroundColor: AppColors.parchment,
              elevation: 0,
              actions: actions,
            ),
      extendBodyBehindAppBar: title != null,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: BackgroundPainter(app.save.selectedTheme)),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class GoldChip extends StatelessWidget {
  const GoldChip({super.key});

  @override
  Widget build(BuildContext context) {
    final gold = AppScope.of(context).save.gold;
    return Semantics(
      label: '$gold Gold',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, color: AppColors.gold, size: 16),
            const SizedBox(width: 6),
            Text('$gold',
                style: const TextStyle(
                    color: AppColors.parchment, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class AtelierButton extends StatelessWidget {
  const AtelierButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: primary ? AppColors.gold : AppColors.wood,
          foregroundColor: primary ? AppColors.ink : AppColors.parchment,
          disabledBackgroundColor: Colors.black26,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon), const SizedBox(width: 10)],
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.mystic,
    ));
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.gold,
    brightness: Brightness.dark,
    surface: AppColors.mystic,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.forest,
    fontFamily: null,
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.mystic),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: AppColors.mystic),
  );
}
