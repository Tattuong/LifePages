import 'package:flutter/foundation.dart';

/// Fill these from [AdMob](https://admob.google.com/) after:
/// Apps → Add app → Ad units → **Banner**.
/// The tab-bar slot stays hidden until [isConfigured] is true.
class AdConstants {
  AdConstants._();

  static const String androidAppId = '';
  static const String iosAppId = '';

  static const String androidBannerId = '';
  static const String iosBannerId = '';

  static String get rewardedId {
    if (kDebugMode) {
      return _ios
          ? 'ca-app-pub-3940256099942544/1712485313'
          : 'ca-app-pub-3940256099942544/5224354917';
    }
    const android = String.fromEnvironment('ANDROID_REWARDED_ID');
    const ios = String.fromEnvironment('IOS_REWARDED_ID');
    final unit = _ios ? ios : android;
    if (!appId.startsWith('ca-app-pub-') ||
        appId.contains(_samplePublisher) ||
        unit.contains(_samplePublisher) ||
        !unit.startsWith('ca-app-pub-') ||
        !unit.contains('/')) {
      return '';
    }
    return unit;
  }

  static const double bannerHeight = 50;

  static const String _samplePublisher = '3940256099942544';

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => _ios ? iosAppId : androidAppId;
  static String get bannerAdUnitId => _ios ? iosBannerId : androidBannerId;

  /// False while IDs are empty or still Google's sample/test publisher.
  static bool get isConfigured {
    final app = appId.trim();
    final unit = bannerAdUnitId.trim();
    if (app.isEmpty || unit.isEmpty) return false;
    if (app.contains(_samplePublisher) || unit.contains(_samplePublisher)) {
      return false;
    }
    return app.startsWith('ca-app-pub-') &&
        unit.startsWith('ca-app-pub-') &&
        unit.contains('/');
  }
}
