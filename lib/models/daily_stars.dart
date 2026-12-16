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
  final bool splitReferral;
  final bool canEnterCode;
  final DateTime? inviteExpiresAt;
  final int referralStart;
  final int welcomeStars;
  final int completionStars;
  final int inviteCompletionStars;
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
        splitReferral = data['rules']['splitReferral'] ?? false,
        canEnterCode = data['canEnterCode'] ??
            (data['checkIns'] == 0 && data['hasInviter'] == false),
        inviteExpiresAt =
            DateTime.tryParse(data['inviteExpiresAt'] ?? '')?.toLocal(),
        referralStart = data['rules']['referralStart'] ?? 0,
        welcomeStars = data['rules']['welcomeStars'] ?? 0,
        completionStars = data['rules']['completionStars'] ?? 0,
        inviteCompletionStars = data['inviteCompletionStars'] ?? 0,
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
