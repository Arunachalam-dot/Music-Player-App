import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdsManager {
  static final AdsManager _instance = AdsManager._internal();
  factory AdsManager() => _instance;
  AdsManager._internal();

  // AD UNIT IDS (Extracted from your dashboard)
  static const String bannerId = "ca-app-pub-5335171431807197/9504736680";
  static const String interstitialId = "ca-app-pub-5335171431807197/4443981697";
  static const String rewardedId = "ca-app-pub-5335171431807197/7181525670";

  // Equalizer unlock with 3-hour window
  DateTime? _equalizerUnlockTime;
  static const Duration _unlockDuration = Duration(hours: 3);

  bool get isEqualizerUnlocked {
    if (_equalizerUnlockTime == null) return false;
    return DateTime.now().difference(_equalizerUnlockTime!) < _unlockDuration;
  }

  Duration? get equalizerTimeRemaining {
    if (_equalizerUnlockTime == null) return null;
    final remaining = _unlockDuration - DateTime.now().difference(_equalizerUnlockTime!);
    return remaining.isNegative ? null : remaining;
  }

  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;

  Future<void> init() async {
    await MobileAds.instance.initialize();
    
    // Configure test device for development (remove in production)
    MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(testDeviceIds: ['39A44B3681FAB13D1CC2590D4F2D7CA6']),
    );
    
    _loadRewardedAd();
    _loadInterstitialAd();
    debugPrint("Mobile Ads Initialized with Test Device");
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          debugPrint("Rewarded Ad Loaded");
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          debugPrint("Rewarded Ad Failed: $error");
        },
      ),
    );
  }

  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          debugPrint("Interstitial Ad Loaded");
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          debugPrint("Interstitial Ad Failed: $error");
        },
      ),
    );
  }

  Future<void> showInterstitialAd() async {
    if (_interstitialAd == null) {
      _loadInterstitialAd();
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitialAd();
      },
    );
    await _interstitialAd!.show();
  }

  Future<void> showRewardedAd(BuildContext context, {required Function onReward}) async {
    if (_rewardedAd == null) {
      _loadRewardedAd();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Premium content loading, try again in a moment...")),
      );
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewardedAd();
      },
    );

    await _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
      _equalizerUnlockTime = DateTime.now();
      onReward();
    });
  }
}
