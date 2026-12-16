import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifepages/core/services/hive_service.dart';
import 'package:lifepages/core/services/storage_service.dart';
import 'package:lifepages/models/app_theme_preset.dart';
import 'package:lifepages/models/wish.dart';
import 'package:lifepages/providers/account_provider.dart';
import 'package:lifepages/providers/shop_provider.dart';
import 'package:lifepages/providers/wish_provider.dart';
import 'package:lifepages/screens/home_screen.dart';
import 'package:lifepages/widgets/more_header.dart';
import 'package:provider/provider.dart';

class _Member extends AccountProvider {
  _Member(this.name);
  final String name;
  @override
  bool get signedIn => true;
  @override
  String get nickname => name;
  @override
  String get email => 'member@example.test';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('lp_wishes');
    await HiveService.init(path: dir.path, suffix: '_wish');
    await StorageService.instance.init();
  });

  setUp(() async {
    await HiveService.kv.clear();
  });

  test('a wish moves from someday to this month and becomes a memory', () async {
    final shop = ShopProvider();
    await shop.init(remote: false);
    var completions = 0;
    final wishes = WishProvider(shop, onCompleted: () async { completions++; });
    await wishes.init();
    expect(wishes.wishes, isEmpty);

    expect(await wishes.add(title: 'Learn pottery', firstStep: 'Find a local pottery class'), isTrue);
    final pottery = wishes.wishes.single.id;
    await wishes.addStep(pottery, 'Book a session');
    await wishes.addStep(pottery, 'Complete my first piece');
    expect(wishes.find(pottery)!.lane, WishLane.someday);

    expect(await wishes.add(title: 'See the sunrise'), isTrue);
    final sunrise = wishes.wishes.first.id;
    await wishes.setLane(sunrise, WishLane.month);
    expect(wishes.find(sunrise)!.lane, WishLane.month);

    await wishes.toggleStep(pottery, 2);
    expect(wishes.find(pottery)!.steps[2].done, isTrue);

    await wishes.complete(pottery, 'My first piece.');
    final done = wishes.find(pottery)!;
    expect(done.lane, WishLane.done);
    expect(done.reflection, 'My first piece.');
    expect(done.completedAt, isNotNull);

    await wishes.complete(pottery, 'again');
    expect(completions, 1);
    expect(wishes.find(pottery)!.reflection, 'My first piece.');
  });

  testWidgets('More keeps the account at the right and opens the profile', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final name in ['123', 'A very long profile name for a small phone']) {
      final member = _Member(name);
      addTearDown(member.dispose);
      await tester.pumpWidget(ChangeNotifierProvider<AccountProvider>.value(
        value: member,
        child: MaterialApp(
          theme: AppThemePresets.defaultPreset.lightTheme(),
          home: const Scaffold(body: Padding(padding: EdgeInsets.all(20), child: MoreHeader())),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byIcon(Icons.expand_more_rounded)).right, greaterThan(280));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.text('Sign out'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('More opens referral codes for guests before sign-in', (tester) async {
    final shop = ShopProvider();
    final wishes = WishProvider(shop);
    addTearDown(shop.dispose);
    addTearDown(wishes.dispose);
    await tester.runAsync(() async {
      await shop.init(remote: false);
      await wishes.init();
    });
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: shop),
        ChangeNotifierProvider.value(value: wishes),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
      ],
      child: MaterialApp(
        theme: AppThemePresets.defaultPreset.lightTheme(),
        home: const HomeScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_horiz_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Referral code'));
    await tester.pumpAndSettle();
    expect(find.text('Referral code'), findsOneWidget);
    expect(find.textContaining('Sign in to see your code'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('board shows this month and someday wishes', (tester) async {
    late ShopProvider shop;
    late WishProvider wishes;
    await tester.runAsync(() async {
      shop = ShopProvider();
      await shop.init(remote: false);
      wishes = WishProvider(shop);
      await wishes.init();
      await wishes.add(
        title: 'Learn pottery',
        subtitle: 'Feel the joy of creating something with my hands.',
        why: 'A chance to be present.',
        firstStep: 'Find a local pottery class',
      );
      wishes.wishes.single.tagline = 'Slow down. Create. Be present.';
      await wishes.setWhy(wishes.wishes.single.id, 'A chance to be present.');
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: shop),
          ChangeNotifierProvider.value(value: wishes),
          ChangeNotifierProvider(create: (_) => AccountProvider()),
        ],
        child: MaterialApp(
          theme: AppThemePresets.defaultPreset.lightTheme(),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Wishes'), findsWidgets);
    expect(find.text('Learn pottery'), findsOneWidget);
    expect(find.text('See the sunrise'), findsNothing);

    await tester.tap(find.text('Learn pottery'));
    await tester.pumpAndSettle();
    expect(find.text('Why it matters'), findsOneWidget);
    expect(find.text('Slow down. Create. Be present.'), findsOneWidget);
    expect(find.text('Find a local pottery class'), findsOneWidget);
    expect(find.text('Target month'), findsOneWidget);
    expect(find.text('October'), findsOneWidget);
    expect(find.text('Add progress photo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('plan-more')));
    await tester.pumpAndSettle();
    expect(find.text('Mark complete'), findsOneWidget);
  });

  test('weekly look-back clears after it is marked', () async {
    final shop = ShopProvider();
    await shop.init(remote: false);
    final wishes = WishProvider(shop);
    await wishes.init();
    await wishes.setReviewWeekday(DateTime.now().weekday);
    expect(wishes.reviewDue, isTrue);
    await wishes.markReviewed();
    expect(wishes.reviewDue, isFalse);
  });
}
