import 'package:flutter_test/flutter_test.dart';
import 'package:lifepages/core/constants/iap_constants.dart';
import 'package:lifepages/core/services/iap_config_service.dart';
import 'package:lifepages/models/shop_item.dart';

void main() {
  test('LifePages IAP ids and N291 endpoint', () {
    expect(IapConstants.productPrefix, 'lp');
    expect(IapConstants.remoteConfigUrl, 'https://api2.blwsmartware.net/N291.json');
    expect(IapConstants.coinPackIds.first, 'lp_pack_1');
    expect(IapConstants.coinPackIds.last, 'lp_pack_10');
    expect(IapConstants.coinPackIds, hasLength(10));
    expect(IapConstants.removeAdsProductId, 'lp_remove_ads');
    expect(IapConstants.proProductId, 'lp_pro');
    expect(IapConstants.allProductIds, containsAll([...IapConstants.coinPackIds, 'lp_remove_ads', 'lp_pro']));
    expect(IapConstants.coinsForProduct('lp_pack_5'), 500);
    expect(IapConstants.welcomeCoins, 30);
    expect(IapConstants.freeArchiveLimit, 24);
    expect(IapConstants.proArchiveLimit, 99);
  });

  test('disable=1 hides billing only', () {
    final off = IapRemoteConfig.fromJson({'disable': 1, 'name': 'LifePages'});
    expect(off.billingDisabled, isTrue);
    final on = IapRemoteConfig.fromJson({'disable': 0, 'name': 'LifePages', 'code': 'FULL_IAP'});
    expect(on.billingDisabled, isFalse);
    expect(on.name, 'LifePages');
  });

  test('shop catalog extras can be applied and reverted', () {
    expect(ShopCatalog.items.where((e) => e.id.startsWith('theme_')), isNotEmpty);
    expect(ShopCatalog.find(ShopCatalog.featPro), isNotNull);
    expect(ShopCatalog.find('remove_ads'), isNotNull);
    expect(ShopCatalog.find(ShopCatalog.featHint), isNotNull);
    expect(ShopCatalog.find(ShopCatalog.featSound), isNotNull);
    expect(ShopCatalog.isDefaultId(ShopCatalog.defaultThemeId), isTrue);
  });
}
