import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/referral_entity.dart';

class ReferralModel extends ReferralEntity {
  const ReferralModel({
    required super.referralCode,
    required super.shareLink,
    super.rewardPerReferral,
    super.totalReferrals,
    super.totalEarned,
    super.currency,
    super.howItWorks,
    super.history,
  });

  factory ReferralModel.fromJson(
    Map<String, dynamic> json, {
    String? defaultCode,
    int? fallbackReferrals,
    double? fallbackEarned,
  }) {
    final rawCode = (json['referralCode'] ??
            json['code'] ??
            json['referral_code'])
        ?.toString()
        .trim();
    final code = (rawCode != null && rawCode.isNotEmpty)
        ? rawCode
        : (defaultCode ?? '');

    final link = json['shareLink']?.toString() ??
        json['share_url']?.toString() ??
        json['link']?.toString() ??
        ApiEndpoints.referralShareLink(code);

    final reward = (json['rewardPerReferral'] ??
            json['reward_amount'] ??
            json['reward'] ??
            100.0)
        .toDouble();

    final referrals = (json['referralCount'] ??
            json['totalReferrals'] ??
            json['total_referrals'] ??
            json['count'] ??
            fallbackReferrals ??
            0) as num;

    final earned = (json['referralEarnings'] ??
            json['totalEarned'] ??
            json['total_earned'] ??
            json['earned_amount'] ??
            fallbackEarned ??
            (referrals * reward))
        .toDouble();

    final currency = json['currency']?.toString() ?? '₹';

    List<String> steps = const [
      'Share your unique referral code with fellow drivers & friends.',
      'They register using your code and complete their first ride.',
      'You get ₹100 credited directly to your driver wallet!',
    ];

    if (json['howItWorks'] is List) {
      steps = (json['howItWorks'] as List)
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    final rawHistory = json['history'];
    final List<Map<String, dynamic>> parsedHistory = rawHistory is List
        ? rawHistory
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const [];

    return ReferralModel(
      referralCode: code,
      shareLink: link,
      rewardPerReferral: reward,
      totalReferrals: referrals.toInt(),
      totalEarned: earned,
      currency: currency,
      howItWorks: steps,
      history: parsedHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'referralCode': referralCode,
      'shareLink': shareLink,
      'rewardPerReferral': rewardPerReferral,
      'totalReferrals': totalReferrals,
      'totalEarned': totalEarned,
      'currency': currency,
      'howItWorks': howItWorks,
    };
  }
}

