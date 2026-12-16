import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/ad_constants.dart';
import 'ad_service.dart';

/// Ad rewards stay on this device and never touch the Star ledger.
class RewardedVideo {
  static bool get supported =>
      AdService.isSupported && AdConstants.rewardedId.isNotEmpty;
  static bool _busy = false;

  static Future<bool> show({
    required bool Function() canShow,
    required Future<void> Function() earn,
  }) async {
    if (!supported || _busy) return false;
    _busy = true;
    try {
      await AdService.init();
      final loaded = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: AdConstants.rewardedId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (loaded.isCompleted) {
              ad.dispose();
            } else {
              loaded.complete(ad);
            }
          },
          onAdFailedToLoad: (_) {
            if (!loaded.isCompleted) loaded.complete(null);
          },
        ),
      );
      final ad = await loaded.future.timeout(const Duration(seconds: 15),
          onTimeout: () {
        loaded.complete(null);
        return null;
      });
      if (ad == null) return false;
      if (!canShow()) {
        await ad.dispose();
        return false;
      }
      final dismissed = Completer<bool>();
      Future<void>? award;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          if (!dismissed.isCompleted) dismissed.complete(true);
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          if (!dismissed.isCompleted) dismissed.complete(false);
        },
      );
      try {
        await ad.show(onUserEarnedReward: (_, __) {
          award ??= earn();
        });
      } catch (_) {
        await ad.dispose();
        rethrow;
      }
      final shown = await dismissed.future;
      await award;
      return shown;
    } finally {
      _busy = false;
    }
  }
}
