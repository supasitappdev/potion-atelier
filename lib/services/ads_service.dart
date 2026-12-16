import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Ads behind an interface so gameplay never depends on the SDK.
/// Rewards are only granted when [showRewarded] completes with `true`, which
/// happens only after the SDK's onUserEarnedReward callback.
abstract class AdsService {
  /// True while a rewarded ad is loaded and can be offered. Offline or no
  /// fill keeps this false, and the UI hides the "watch ad" options.
  ValueListenable<bool> get rewardedAvailable;

  /// True when the privacy options entry point must be shown (GDPR etc.).
  bool get privacyOptionsRequired;

  Future<void> initialize();
  Future<bool> showRewarded(String placement);
  Future<bool> showInterstitial(String placement);
  Future<void> showPrivacyOptions();
}

/// Ad unit ids. The defaults are Google's public TEST units; pass real ids at
/// build time, e.g. `--dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-...`.
class AdUnitIds {
  static String get rewarded => Platform.isAndroid
      ? const String.fromEnvironment('ADMOB_REWARDED_ANDROID',
          defaultValue: 'ca-app-pub-3940256099942544/5224354917')
      : const String.fromEnvironment('ADMOB_REWARDED_IOS',
          defaultValue: 'ca-app-pub-3940256099942544/1712485313');

  static String get interstitial => Platform.isAndroid
      ? const String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID',
          defaultValue: 'ca-app-pub-3940256099942544/1033173712')
      : const String.fromEnvironment('ADMOB_INTERSTITIAL_IOS',
          defaultValue: 'ca-app-pub-3940256099942544/4411468910');
}

class AdMobAdsService implements AdsService {
  final _rewardedAvailable = ValueNotifier<bool>(false);
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  bool _canRequestAds = false;
  bool _privacyRequired = false;
  int _rewardedRetry = 0;
  int _interstitialRetry = 0;

  @override
  ValueListenable<bool> get rewardedAvailable => _rewardedAvailable;

  @override
  bool get privacyOptionsRequired => _privacyRequired;

  @override
  Future<void> initialize() async {
    await _gatherConsent();
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    _privacyRequired = await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    if (!_canRequestAds) return;
    await MobileAds.instance.initialize();
    _loadRewarded();
    _loadInterstitial();
  }

  /// Google UMP consent flow: update info, show the form if required.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {
          if (!done.isCompleted) done.complete();
        });
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
  }

  void _loadRewarded() {
    if (!_canRequestAds) return;
    RewardedAd.load(
      adUnitId: AdUnitIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _rewardedRetry = 0;
          _rewardedAvailable.value = true;
        },
        onAdFailedToLoad: (error) {
          _rewarded = null;
          _rewardedAvailable.value = false;
          _retry(() => _loadRewarded(), ++_rewardedRetry);
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (!_canRequestAds) return;
    InterstitialAd.load(
      adUnitId: AdUnitIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _interstitialRetry = 0;
        },
        onAdFailedToLoad: (error) {
          _interstitial = null;
          _retry(() => _loadInterstitial(), ++_interstitialRetry);
        },
      ),
    );
  }

  void _retry(void Function() load, int attempt) {
    final seconds = (5 * (1 << attempt.clamp(0, 6))).clamp(5, 300);
    Timer(Duration(seconds: seconds), load);
  }

  @override
  Future<bool> showRewarded(String placement) async {
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    _rewardedAvailable.value = false;
    final result = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewarded();
        if (!result.isCompleted) result.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewarded();
        if (!result.isCompleted) result.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return result.future;
  }

  @override
  Future<bool> showInterstitial(String placement) async {
    final ad = _interstitial;
    if (ad == null) return false;
    _interstitial = null;
    final result = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
        if (!result.isCompleted) result.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
        if (!result.isCompleted) result.complete(false);
      },
    );
    await ad.show();
    return result.future;
  }

  @override
  Future<void> showPrivacyOptions() async {
    final done = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((_) {
      if (!done.isCompleted) done.complete();
    });
    return done.future;
  }
}

/// Offline stand-in used in tests and debug builds without ads.
class FakeAdsService implements AdsService {
  FakeAdsService({bool available = true, this.grantReward = true})
      : _available = ValueNotifier(available);

  final ValueNotifier<bool> _available;
  bool grantReward;
  int rewardedShown = 0;
  int interstitialsShown = 0;
  final List<String> placements = [];

  set available(bool v) => _available.value = v;

  @override
  ValueListenable<bool> get rewardedAvailable => _available;

  @override
  bool get privacyOptionsRequired => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> showRewarded(String placement) async {
    if (!_available.value) return false;
    rewardedShown++;
    placements.add(placement);
    return grantReward;
  }

  @override
  Future<bool> showInterstitial(String placement) async {
    interstitialsShown++;
    placements.add(placement);
    return true;
  }

  @override
  Future<void> showPrivacyOptions() async {}
}
