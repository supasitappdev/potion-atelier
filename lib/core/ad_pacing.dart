/// Interstitial pacing rules (GDD 06), kept pure so they can be unit tested.
///
/// * Never before the player has won level [firstEligibleWin].
/// * Then at most once every [winsBetween] wins (3-5, picked per cycle),
/// * at least [minGap] since the last interstitial,
/// * not within [afterRewardedCooldown] of a rewarded ad,
/// * never during play (the caller only asks on the result screen),
/// * never once Remove Ads is owned.
class AdPacing {
  AdPacing({
    this.firstEligibleWin = 11,
    this.minWinsBetween = 3,
    this.maxWinsBetween = 5,
    this.minGap = const Duration(seconds: 120),
    this.afterRewardedCooldown = const Duration(seconds: 90),
  });

  final int firstEligibleWin;
  final int minWinsBetween;
  final int maxWinsBetween;
  final Duration minGap;
  final Duration afterRewardedCooldown;

  DateTime? lastInterstitialAt;
  DateTime? lastRewardedAt;

  /// Wins needed for the current cycle; rotates 3, 4, 5, 3 ...
  int winsBetweenFor(int cycle) =>
      minWinsBetween + cycle % (maxWinsBetween - minWinsBetween + 1);

  int _cycle = 0;

  bool shouldShowInterstitial({
    required int totalWins,
    required int winsSinceInterstitial,
    required bool adsRemoved,
    required DateTime now,
  }) {
    if (adsRemoved) return false;
    if (totalWins < firstEligibleWin) return false;
    // winsSinceInterstitial == totalWins means none has ever been shown
    // (the counter is persisted, so this survives an app restart).
    final first = winsSinceInterstitial >= totalWins;
    if (!first && winsSinceInterstitial < winsBetweenFor(_cycle)) return false;
    if (lastInterstitialAt != null && now.difference(lastInterstitialAt!) < minGap) {
      return false;
    }
    if (lastRewardedAt != null &&
        now.difference(lastRewardedAt!) < afterRewardedCooldown) {
      return false;
    }
    return true;
  }

  void recordInterstitial(DateTime now) {
    lastInterstitialAt = now;
    _cycle++;
  }

  void recordRewarded(DateTime now) => lastRewardedAt = now;
}
