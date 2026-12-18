import '../../domain/entities/driver_wallet_transaction_entity.dart';

class DriverWalletTransactionModel extends DriverWalletTransactionEntity {
  const DriverWalletTransactionModel({
    required super.id,
    required super.title,
    required super.description,
    required super.amount,
    required super.timestamp,
    required super.type,
    super.status,
  });

  factory DriverWalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawEntryType =
        (json['entryType'] ?? json['type'] ?? '').toString().toLowerCase();
    final rawTxnType = (json['transactionType'] ?? '').toString().toLowerCase();
    final bookingCode = (json['bookingCode'] ?? '').toString().trim();

    String resolvedTitle = json['title']?.toString().trim() ?? '';
    if (resolvedTitle.isEmpty) {
      switch (rawTxnType) {
        case 'commission':
          resolvedTitle = bookingCode.isNotEmpty
              ? 'Platform Commission • $bookingCode'
              : 'Platform Commission';
          break;
        case 'penalty':
          resolvedTitle = bookingCode.isNotEmpty
              ? 'Rejection Penalty • $bookingCode'
              : 'Rejection Penalty';
          break;
        case 'ride_earning':
          resolvedTitle = bookingCode.isNotEmpty
              ? 'Ride Earning • $bookingCode'
              : 'Ride Earning';
          break;
        case 'wallet_recharge':
          resolvedTitle = 'Wallet Recharge';
          break;
        case 'withdrawal':
          resolvedTitle = 'Bank Withdrawal';
          break;
        case 'refund':
          resolvedTitle = 'Refund';
          break;
        case 'adjustment':
          resolvedTitle = 'Balance Adjustment';
          break;
        default:
          resolvedTitle = rawTxnType.isNotEmpty
              ? rawTxnType.replaceAll('_', ' ').toUpperCase()
              : 'Transaction';
      }
    }

    return DriverWalletTransactionModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: resolvedTitle,
      description: json['description']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      timestamp: (json['createdAt'] ?? json['timestamp']) != null
          ? DateTime.tryParse(
                  (json['createdAt'] ?? json['timestamp']).toString(),
                ) ??
                DateTime.now()
          : DateTime.now(),
      type: rawEntryType == 'debit'
          ? DriverTransactionType.debit
          : DriverTransactionType.credit,
      status: json['status']?.toString() ?? 'Completed',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
      'type': type == DriverTransactionType.debit ? 'debit' : 'credit',
      'status': status,
    };
  }
}
