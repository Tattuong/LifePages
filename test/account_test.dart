import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifepages/core/services/trip_api.dart';
import 'package:lifepages/models/app_theme_preset.dart';
import 'package:lifepages/providers/account_provider.dart';
import 'package:lifepages/widgets/account_sheet.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response ok(Object data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);
http.Response error(int status, Object message) =>
    http.Response(jsonEncode({'message': message}), status);
http.Response tokens(String id) =>
    ok({'accessToken': 'access$id', 'refreshToken': 'refresh$id'});
AccountProvider mock(http.Response Function(http.Request) respond) {
  final account = AccountProvider(api: TripApi(client: MockClient((r) async {
    expect(r.url.host, 'trip-api.blwsmartware.net');
    return respond(r);
  })));
  addTearDown(account.dispose);
  return account;
}

Future<void> login(AccountProvider account, [String name = 'alex']) async {
  await account.authenticate(email: '$name@example.test', password: 'secret');
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test(
      'guest stays offline, progress only increases and only this game is posted',
      () async {
    final scores = <Object>[];
    final account = mock((r) {
      switch (r.url.path) {
        case '/api/v1/auth/login':
          return tokens('1');
        case '/api/v1/auth/me':
          return ok({
            'nickname': 'Alex',
            'userGames': [
              {
                'game': {'code': 'other'},
                'level': 100,
                'highScore': 9000
              },
              {
                'game': {'code': TripApi.gameCode},
                'level': 2,
                'highScore': 6
              }
            ]
          });
        case '/api/v1/scores':
          scores.add(jsonDecode(r.body));
          return ok({});
        case '/api/v1/auth/logout':
          throw http.ClientException('offline');
      }
      fail('Unexpected request ${r.url}');
    });
    await account.init(completed: 2);
    await account.completedWish();
    expect(scores, isEmpty);
    await login(account);
    expect(account.nickname, 'Alex');
    expect(account.level, 4);
    expect(account.bestScore, 6);
    await account.completedWish();
    expect(scores, [
      {
        'gameCode': TripApi.gameCode,
        'level': 5,
        'score': 7,
        'metadata': {'unlockedLevel': 5}
      }
    ]);
    final restored = mock((r) => fail('Unexpected network call'));
    await restored.init(completed: 0);
    expect(restored.nickname, 'Alex');
    expect(restored.bestScore, 7);
    await account.signOut();
    expect(account.signedIn, isFalse);
    expect(account.level, 5);
    final guest = mock((r) => fail('Unexpected network call'));
    await guest.init(completed: 0);
    expect(guest.signedIn, isFalse);
    expect(guest.bestScore, 7);
  });

  test('401 rotates once and a failed refresh clears the session', () async {
    var refreshes = 0;
    var scores = 0;
    final account = mock((r) {
      switch (r.url.path) {
        case '/api/v1/auth/login':
          return tokens('1');
        case '/api/v1/auth/me':
          return ok({'userGames': []});
        case '/api/v1/scores':
          scores++;
          if (scores == 2) {
            expect(r.headers['Authorization'], 'Bearer access2');
            return ok({});
          }
          return error(401, 'Unauthorized');
        case '/api/v1/auth/refresh':
          refreshes++;
          expect(jsonDecode(r.body), {'refreshToken': 'refresh$refreshes'});
          return refreshes == 1 ? tokens('2') : error(401, 'Expired');
      }
      fail('Unexpected request');
    });
    await account.init(completed: 0);
    await login(account);
    await account.saveProgress();
    expect(scores, 2);
    expect(refreshes, 1);
    await expectLater(
        account.saveProgress(),
        throwsA(isA<TripError>()
            .having((e) => e.message, 'message', 'Sign in again')));
    expect(refreshes, 2);
    expect(account.signedIn, isFalse);
  });

  test('guest receipts survive restart and retries preserve order and account',
      () async {
    final guest = mock((r) => fail('Guest request'));
    await guest.init(completed: 0);
    for (final id in ['1', '2', '2', '3']) {
      await guest.enqueuePurchase(
          productId: 'lp_pack_1',
          transactionId: id,
          receipt: 'receipt$id',
          platform: 'ANDROID');
    }
    expect(guest.pendingCount, 3);
    final verified = <String>[];
    final account = mock((r) {
      switch (r.url.path) {
        case '/api/v1/auth/login':
          return tokens('1');
        case '/api/v1/auth/logout':
          return ok({});
        case '/api/v1/auth/me':
          return ok({'userGames': []});
        case '/api/v1/games/${TripApi.gameCode}/packs':
          return ok([
            {'packId': 'lp_pack_1'}
          ]);
        case '/api/v1/purchase/verify':
          final body = jsonDecode(r.body);
          final id = body['transactionId'] as String;
          expect(body, {
            'productId': 'lp_pack_1',
            'gameCode': TripApi.gameCode,
            'transactionId': id,
            'receiptData': 'receipt$id',
            'platform': 'ANDROID'
          });
          verified.add(id);
          if (id == '1') return error(409, 'Already recorded');
          if (verified.length == 2) return error(503, 'Try later');
          return ok({});
      }
      fail('Unexpected request');
    });
    await account.init(completed: 0);
    await login(account);
    expect(verified, ['1', '2']);
    expect(account.pendingCount, 2);
    await account.signOut();
    await login(account, 'other');
    expect(verified, ['1', '2']);
    await account.signOut();
    await login(account);
    expect(verified, ['1', '2', '2', '3']);
    expect(account.pendingCount, 0);
  });

  test('profile failure does not block access, first server error is shown',
      () async {
    final account = mock((r) {
      if (r.url.path.endsWith('login')) return tokens('1');
      if (r.url.path.endsWith('me')) return error(503, 'Unavailable');
      return error(400, ['Try again', 'Other error']);
    });
    await account.init(completed: 5);
    await login(account);
    expect(account.signedIn, isTrue);
    expect(account.nickname, 'alex');
    expect(account.bestScore, 5);
    await expectLater(
        account.saveProgress(),
        throwsA(
            isA<TripError>().having((e) => e.message, 'message', 'Try again')));
  });

  testWidgets(
      'guest can open the sheet, validate, register and return to the signed-in sheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final account = mock((r) {
      if (r.url.path.endsWith('/auth/register')) {
        expect(jsonDecode(r.body), {
          'email': 'alex@example.test',
          'nickname': 'Alex',
          'password': 'secret'
        });
        return tokens('1');
      }
      if (r.url.path.endsWith('/auth/me')) {
        return ok({'nickname': 'Alex', 'userGames': []});
      }
      fail('Unexpected request');
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: account,
        child: MaterialApp(
            theme: AppThemePresets.defaultPreset.lightTheme(),
            home: Scaffold(
                body: Builder(
                    builder: (context) => Column(children: [
                          const AccountButton(),
                          TextButton(
                              onPressed: () => saveLifeProgress(context),
                              child: const Text('Save'))
                        ]))))));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to save progress'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'alex@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.enterText(find.byType(TextField).at(2), 'Alex');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Alex'));
    await tester.pumpAndSettle();
    expect(find.text('Save progress'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
