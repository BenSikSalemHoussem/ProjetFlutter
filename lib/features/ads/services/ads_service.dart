import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/config/app_config.dart';

/// AdMob with Google's TEST unit IDs only (AppConfig). An ad must never block
/// or break the app: every error is logged and ignored.
/// Waits before retrying a failed ad load (shared with the banner).
const List<Duration> adRetryDelays = [Duration(seconds: 5), Duration(seconds: 15), Duration(seconds: 45)];

class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  InterstitialAd? _interstitial;
  bool _loading = false;
  int _failures = 0;
  final Set<String> _shownFor = {};

  /// True while a card payment runs (bonus B3): no interstitial then.
  bool paymentInProgress = false;

  /// Called once in main(); not awaited, the first frame does not wait for ads.
  Future<void> init() async {
    try {
      await MobileAds.instance.initialize();
      _loadInterstitial();
    } catch (e) {
      debugPrint('ads init failed: $e');
    }
  }

  void _loadInterstitial() {
    if (_loading || _interstitial != null) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AppConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _failures = 0;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('interstitial failed to load: ${error.message}');
          // The first request after launch often fails while the ads WebView
          // starts ("Unable to obtain a JavascriptEngine"): retry a few times.
          if (++_failures <= adRetryDelays.length) {
            Timer(adRetryDelays[_failures - 1], _loadInterstitial);
          }
        },
      ),
    );
  }

  /// Shows the preloaded interstitial after an order confirmation, at most
  /// once per order. Returns immediately; the ad is drawn above the app,
  /// so the caller navigates at the same time.
  void showInterstitialOnce(String orderId) {
    final ad = _interstitial;
    if (paymentInProgress || _shownFor.contains(orderId)) return;
    if (ad == null) {
      _loadInterstitial(); // not ready: skip this time, try for the next order
      return;
    }
    _shownFor.add(orderId);
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('interstitial failed to show: ${error.message}');
        ad.dispose();
        _loadInterstitial();
      },
    );
    unawaited(ad.show());
  }
}
