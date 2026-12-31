import '../../domain/entities/driver_wallet_entity.dart';
import 'driver_wallet_transaction_model.dart';

class DriverWalletModel extends DriverWalletEntity {
  const DriverWalletModel({
    super.driverId,
    required super.balance,
    super.todayEarnings,
    super.totalWithdrawn,
    super.commissionTotal,
    super.penaltyTotal,
    super.currency,
    super.bankAccountInfo,
    required super.lastUpdated,
    super.transactions,
    super.currentPage,
    super.totalPages,
    super.totalTransactions,
  });

  factory DriverWalletModel.fromJson(
    Map<String, dynamic> json, {
    int requestedPage = 1,
    int requestedLimit = 20,
  }) {
    final payload = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    final rawTxns = payload['transactions'];
    List<DriverWalletTransactionModel> txns = [];
    if (rawTxns is List) {
      txns = rawTxns
          .whereType<Map>()
          .map(
            (e) => DriverWalletTransactionModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    }

    final breakdown = payload['breakdown'] is Map
        ? Map<String, dynamic>.from(payload['breakdown'] as Map)
        : null;
    final rideEarningMap = breakdown?['ride_earning'] is Map
        ? Map<String, dynamic>.from(breakdown!['ride_earning'] as Map)
        : null;
    final withdrawalMap = breakdown?['withdrawal'] is Map
        ? Map<String, dynamic>.from(breakdown!['withdrawal'] as Map)
        : null;
    final commissionMap = breakdown?['commission'] is Map
        ? Map<String, dynamic>.from(breakdown!['commission'] as Map)
        : null;
    final penaltyMap = breakdown?['penalty'] is Map
        ? Map<String, dynamic>.from(breakdown!['penalty'] as Map)
        : null;

    final num? balanceNum =
        (payload['walletBalance'] ?? payload['balance']) as num?;
    final num? earningsNum =
        (rideEarningMap?['totalAmount'] ?? payload['todayEarnings']) as num?;
    final num? withdrawnNum =
        (withdrawalMap?['totalAmount'] ?? payload['totalWithdrawn']) as num?;
    final num? commissionNum = commissionMap?['totalAmount'] as num?;
    final num? penaltyNum = penaltyMap?['totalAmount'] as num?;

    final paginationRaw = json['pagination'] ?? payload['pagination'];
    final Map<String, dynamic>? pagination = paginationRaw is Map
        ? Map<String, dynamic>.from(paginationRaw)
        : null;
    final int currentPage =
        int.tryParse(
          (pagination?['page'] ?? pagination?['currentPage'] ?? requestedPage)
              .toString(),
        ) ??
        requestedPage;
    final int totalPages =
        int.tryParse(
          (pagination?['totalPages'] ?? pagination?['pages'] ?? '').toString(),
        ) ??
        (txns.length >= requestedLimit ? currentPage + 1 : currentPage);
    final int totalTransactions =
        int.tryParse(
          (pagination?['total'] ?? pagination?['totalCount'] ?? txns.length)
              .toString(),
        ) ??
        txns.length;

    return DriverWalletModel(
      driverId: payload['driverId']?.toString() ?? '',
      balance: balanceNum?.toDouble() ?? 0.0,
      todayEarnings: earningsNum?.toDouble() ?? 0.0,
      totalWithdrawn: withdrawnNum?.toDouble() ?? 0.0,
      commissionTotal: commissionNum?.toDouble() ?? 0.0,
      penaltyTotal: penaltyNum?.toDouble() ?? 0.0,
      currency: payload['currency']?.toString() ?? '₹',
      bankAccountInfo: payload['bankAccountInfo']?.toString() ?? '',
      lastUpdated: payload['lastUpdated'] != null
          ? DateTime.tryParse(payload['lastUpdated'].toString()) ??
                DateTime.now()
          : DateTime.now(),
      transactions: txns,
      currentPage: currentPage,
      totalPages: totalPages,
      totalTransactions: totalTransactions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'balance': balance,
      'todayEarnings': todayEarnings,
      'totalWithdrawn': totalWithdrawn,
      'currency': currency,
      'bankAccountInfo': bankAccountInfo,
      'lastUpdated': lastUpdated.toIso8601String(),
      'transactions': transactions
          .map((e) => (e is DriverWalletTransactionModel
              ? e
              : DriverWalletTransactionModel(
                  id: e.id,
                  title: e.title,
                  description: e.description,
                  amount: e.amount,
                  timestamp: e.timestamp,
                  type: e.type,
                  status: e.status,
                )).toJson())
          .toList(),
    };
  }
}
