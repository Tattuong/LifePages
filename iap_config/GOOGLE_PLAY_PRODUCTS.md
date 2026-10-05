# Google Play IAP — LifePages

Package: `com.LifePagesMNG.LifePages`

Remote config: `https://api2.blwsmartware.net/N291.json`  
If JSON field `disable` is `1`, hide Google Play purchase popups. Shop stays open for coin unlocks.

## Consumable coin packs (buy many times)

| Product ID | Coins |
| --- | --- |
| `lp_pack_1` | 50 |
| `lp_pack_2` | 100 |
| `lp_pack_3` | 200 |
| `lp_pack_4` | 350 |
| `lp_pack_5` | 500 |
| `lp_pack_6` | 750 |
| `lp_pack_7` | 1000 |
| `lp_pack_8` | 1500 |
| `lp_pack_9` | 2200 |
| `lp_pack_10` | 3000 |

## One-time

| Product ID | Unlock |
| --- | --- |
| `lp_remove_ads` | Hide the banner |
| `lp_pro` | Longer local wish list |

Create these IDs in Play Console → Monetize → In-app products. Coin packs must be **consumable**. Remove ads and Pro must be **non-consumable**.
