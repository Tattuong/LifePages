import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifepages/core/services/hive_service.dart';
import 'package:lifepages/core/services/trip_api.dart';
import 'package:lifepages/models/app_theme_preset.dart';
import 'package:lifepages/providers/account_provider.dart';
import 'package:lifepages/providers/shop_provider.dart';
import 'package:lifepages/screens/daily_stars_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('stars_test');
    await HiveService.init(path: dir.path, suffix: '_stars');
  });
  setUp(() async {
    await HiveService.kv.clear();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  test(
      'video rewards only change local coins and preserve the cap across restarts',
      () async {
    final shop = ShopProvider();
    addTearDown(shop.dispose);
    await shop.init(remote: false);
    final original = shop.coins;
    for (var i = 0; i < 4; i++) {
      await shop.creditRewardedVideo();
    }
    expect(shop.coins, original + 15);
    expect(shop.videosToday, 3);
    final next = ShopProvider();
    addTearDown(next.dispose);
    await next.init(remote: false);
    await next.creditRewardedVideo();
    expect(next.coins, original + 15);
    expect(next.videosToday, 3);
  });

  testWidgets('invitation, check-in and daily focus use the signed-in account',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final shop = ShopProvider();
    final requests = <String>[];
    bool checked = false;
    bool invited = false;
    String? focus;
    http.Response ok(Object data) =>
        http.Response(jsonEncode({'success': true, 'data': data}), 200);
    final account = AccountProvider(api: TripApi(client: MockClient((r) async {
      if (r.url.path.endsWith('auth/login')) {
        return ok({'accessToken': 'test', 'refreshToken': 'test2'});
      }
      if (r.url.path.endsWith('auth/me')) return ok({'userGames': []});
      expect(r.headers['Authorization'], 'Bearer test');
      expect(
          r.url.path,
          startsWith(
              '/api/v1/games/${Uri.encodeComponent(TripApi.gameCode)}/rewards'));
      final action = r.url.pathSegments.last;
      requests.add(action);
      if (requests.length == 1) {
        return http.Response('{"message":"Not Found"}', 404);
      }
      if (action == 'check-in') {
        expect(jsonDecode(r.body), isEmpty);
        checked = true;
      } else if (action == 'invite') {
        expect(jsonDecode(r.body), {'code': 'A123456789'});
        invited = true;
      } else if (action == 'focus') {
        expect(jsonDecode(r.body), {'focus': 'STEP'});
        focus = 'STEP';
      }
      return ok({
        'stars':
            (checked ? 10 : 0) + (focus == null ? 0 : 20) + (invited ? 20 : 0),
        'today': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 7))
            .toIso8601String()
            .substring(0, 10),
        'checkIns': checked ? 1 : 0,
        'focus': focus,
        'hasInviter': invited,
        'canEnterCode': !invited,
        'inviteExpiresAt': invited
            ? null
            : DateTime.now().add(const Duration(hours: 20)).toIso8601String(),
        'inviteCompletionStars': invited ? 30 : 0,
        'code': 'BD02345678',
        'checkedIn': checked,
        'referrals': 0,
        'rules': {
          'checkIn': 10,
          'focus': 20,
          'referral': 100,
          'splitReferral': true,
          'referralStart': 20,
          'welcomeStars': 20,
          'completionStars': 30,
          'qualifyingDays': 3
        },
        'history': [
          if (checked)
            {
              'kind': 'CHECK_IN',
              'stars': 10,
              'createdAt': '2026-12-16T03:10:00Z'
            }
        ],
      });
    })));
    addTearDown(shop.dispose);
    addTearDown(account.dispose);
    await tester.runAsync(() async {
      await shop.init(remote: false);
      await account.init(completed: 0);
      await account.authenticate(
          email: 'test@example.test', password: 'abcdef');
    });
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: shop),
          ChangeNotifierProvider.value(value: account),
        ],
        child: MaterialApp(
            theme: AppThemePresets.defaultPreset.lightTheme(),
            home: const DailyStarsScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Referral code'), findsOneWidget);
    expect(find.textContaining('currently unavailable'), findsOneWidget);
    expect(find.text('BD02345678'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('0 Stars'), findsOneWidget);
    expect(find.text('BD02345678'), findsOneWidget);
    expect(find.byTooltip('Share code'), findsNothing);
    expect(find.byTooltip('Copy code'), findsNothing);
    expect(find.textContaining('within 24 hours'), findsOneWidget);
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();
    expect(find.text('10 Stars'), findsOneWidget);
    expect(find.textContaining('Earn 20 Stars when a friend'), findsOneWidget);
    await tester.tap(find.text('Enter a friend’s code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a123456789');
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invitation accepted  ·'), findsOneWidget);
    expect(find.textContaining('Earn 30 more Stars'), findsOneWidget);
    expect(find.text('30 Stars'), findsOneWidget);
    expect(find.text('Enter a friend’s code'), findsNothing);
    expect(find.byTooltip('Share code'), findsOneWidget);
    expect(find.byTooltip('Copy code'), findsOneWidget);
    expect(find.text('BD02345678'), findsOneWidget);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take one small step'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('50 Stars'), findsOneWidget);
    expect(find.text('Check in'), findsNothing);
    expect(find.text('Choose'), findsNothing);
    expect(requests, ['rewards', 'rewards', 'check-in', 'invite', 'focus']);
    await tester.pumpWidget(const SizedBox());
  });
}
