import 'dart:developer' as developer;

/// Analytics events from GDD 07. Never pass purchase tokens or personal data.
abstract class AnalyticsService {
  void log(String event, [Map<String, Object?> params = const {}]);

  void levelStart({required String levelId, required String mode,
          required double difficulty, required String attemptId}) =>
      log('level_start', {
        'level_id': levelId, 'mode': mode, 'difficulty': difficulty,
        'attempt_id': attemptId,
      });

  void levelEnd({required String levelId, required String mode,
          required double difficulty, required String attemptId,
          required int moves, required int durationSec, required String result}) =>
      log('level_end', {
        'level_id': levelId, 'mode': mode, 'difficulty': difficulty,
        'attempt_id': attemptId, 'moves': moves, 'duration': durationSec,
        'result': result,
      });

  void booster(String type, {required String levelId, required String source,
          required bool success}) =>
      log(type, {'level_id': levelId, 'source': source, 'success': success});

  void ad(String event, {required String placement, required String format,
          String? result}) =>
      log(event, {'placement': placement, 'format': format, 'result': result});

  void purchase(String event, {required String sku, String? currency,
          double? value, required String result}) =>
      log(event, {'sku': sku, 'currency': currency, 'value': value, 'result': result});
}

/// Writes events to the debug log. Swap for a Firebase (or other) backend
/// once the project has its config files; the call sites stay the same.
class DebugAnalyticsService extends AnalyticsService {
  final List<(String, Map<String, Object?>)> events = [];

  @override
  void log(String event, [Map<String, Object?> params = const {}]) {
    events.add((event, params));
    developer.log('$event $params', name: 'analytics');
  }
}
