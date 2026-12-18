import 'package:equatable/equatable.dart';
import 'driver_wallet_transaction_entity.dart';

class DriverWalletEntity extends Equatable {
  final String driverId;
  final double balance;
  final double todayEarnings;
  final double totalWithdrawn;
  final double commissionTotal;
  final double penaltyTotal;
  final String currency;
  final String bankAccountInfo;
  final DateTime lastUpdated;
  final List<DriverWalletTransactionEntity> transactions;

  const DriverWalletEntity({
    this.driverId = '',
    required this.balance,
    this.todayEarnings = 0.0,
    this.totalWithdrawn = 0.0,
    this.commissionTotal = 0.0,
    this.penaltyTotal = 0.0,
    this.currency = '₹',
    this.bankAccountInfo = '',
    required this.lastUpdated,
    this.transactions = const [],
  });

  DriverWalletEntity copyWith({
    String? driverId,
    double? balance,
    double? todayEarnings,
    double? totalWithdrawn,
    double? commissionTotal,
    double? penaltyTotal,
    String? currency,
    String? bankAccountInfo,
    DateTime? lastUpdated,
    List<DriverWalletTransactionEntity>? transactions,
  }) {
    return DriverWalletEntity(
      driverId: driverId ?? this.driverId,
      balance: balance ?? this.balance,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      totalWithdrawn: totalWithdrawn ?? this.totalWithdrawn,
      commissionTotal: commissionTotal ?? this.commissionTotal,
      penaltyTotal: penaltyTotal ?? this.penaltyTotal,
      currency: currency ?? this.currency,
      bankAccountInfo: bankAccountInfo ?? this.bankAccountInfo,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      transactions: transactions ?? this.transactions,
    );
  }

  @override
  List<Object?> get props => [
    driverId,
    balance,
    todayEarnings,
    totalWithdrawn,
    commissionTotal,
    penaltyTotal,
    currency,
    bankAccountInfo,
    lastUpdated,
    transactions,
  ];
}
