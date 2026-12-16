class DailyStars {
  final String today;
  final String code;
  final int stars;
  final int checkIns;
  final bool checkedIn;
  final bool hasInviter;
  final int referrals;
  final String? focus;
  final int dailyBonus;
  final int focusBonus;
  final int referralBonus;
  final int qualifyingDays;
  final List<({String kind, int stars, DateTime time})> history;

  DailyStars.fromJson(Map data)
      : today = data['today'],
        code = data['code'],
        stars = data['stars'],
        checkIns = data['checkIns'],
        checkedIn = data['checkedIn'],
        hasInviter = data['hasInviter'],
        referrals = data['referrals'],
        focus = data['focus'],
        dailyBonus = data['rules']['checkIn'],
        focusBonus = data['rules']['focus'],
        referralBonus = data['rules']['referral'],
        qualifyingDays = data['rules']['qualifyingDays'],
        history = [
          for (final item in data['history'] as List)
            (
              kind: item['kind'] as String,
              stars: item['stars'] as int,
              time: DateTime.parse(item['createdAt']).toLocal()
            )
        ];
}
