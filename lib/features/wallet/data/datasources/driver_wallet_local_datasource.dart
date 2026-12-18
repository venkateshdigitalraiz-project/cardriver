import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../domain/entities/driver_wallet_transaction_entity.dart';
import '../models/driver_wallet_model.dart';
import '../models/driver_wallet_transaction_model.dart';

abstract class DriverWalletLocalDataSource {
  Future<DriverWalletModel> getWallet();
  Future<DriverWalletModel> withdrawFunds(double amount, String? bankOrUpi);
  Future<DriverWalletModel> addMoney(double amount, String? method);
  Future<List<DriverWalletTransactionModel>> getTransactions();
}

class DriverWalletLocalDataSourceImpl implements DriverWalletLocalDataSource {
  static const String _kDriverWalletKey = 'driver_wallet_cache_v1';
  final http.Client _client;

  DriverWalletLocalDataSourceImpl({http.Client? client})
      : _client = client ?? LoggingHttpClient();

  @override
  Future<DriverWalletModel> getWallet() async {
    final token = await LocalStorageService.getOrCollectToken();
    final uri = Uri.parse(ApiEndpoints.driverWallet);
    log('🚀 [DriverWalletDataSource] GET $uri');

    final response = await _client.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Cookie': 'driver_token=$token',
        'Accept': 'application/json',
      },
    );

    log(
      '📥 [DriverWalletDataSource] status=${response.statusCode} body=${response.body}',
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final model = DriverWalletModel.fromJson(decoded);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kDriverWalletKey, jsonEncode(model.toJson()));
        return model;
      }
    }

    throw Exception('Failed to load wallet (status: ${response.statusCode})');
  }

  @override
  Future<DriverWalletModel> withdrawFunds(double amount, String? bankOrUpi) async {
    final current = await getWallet();
    final newBalance = current.balance - amount;
    final newWithdrawn = current.totalWithdrawn + amount;
    final newTxn = DriverWalletTransactionModel(
      id: 'TXN${DateTime.now().millisecondsSinceEpoch}',
      title: 'Payout Transfer',
      description: 'Transferred to ${bankOrUpi ?? current.bankAccountInfo}',
      amount: amount,
      timestamp: DateTime.now(),
      type: DriverTransactionType.debit,
      status: 'Completed',
    );

    final updatedTxns = [newTxn, ...current.transactions];
    final updatedWallet = DriverWalletModel(
      balance: newBalance,
      todayEarnings: current.todayEarnings,
      totalWithdrawn: newWithdrawn,
      currency: current.currency,
      bankAccountInfo: current.bankAccountInfo,
      lastUpdated: DateTime.now(),
      transactions: updatedTxns,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDriverWalletKey, jsonEncode(updatedWallet.toJson()));
    return updatedWallet;
  }

  @override
  Future<DriverWalletModel> addMoney(double amount, String? method) async {
    final current = await getWallet();
    final newBalance = current.balance + amount;
    final newTxn = DriverWalletTransactionModel(
      id: 'TXN${DateTime.now().millisecondsSinceEpoch}',
      title: 'Added to Wallet',
      description: 'Payment via ${method ?? 'UPI'}',
      amount: amount,
      timestamp: DateTime.now(),
      type: DriverTransactionType.credit,
      status: 'Completed',
    );

    final updatedTxns = [newTxn, ...current.transactions];
    final updatedWallet = DriverWalletModel(
      balance: newBalance,
      todayEarnings: current.todayEarnings,
      totalWithdrawn: current.totalWithdrawn,
      currency: current.currency,
      bankAccountInfo: current.bankAccountInfo,
      lastUpdated: DateTime.now(),
      transactions: updatedTxns,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDriverWalletKey, jsonEncode(updatedWallet.toJson()));
    return updatedWallet;
  }

  @override
  Future<List<DriverWalletTransactionModel>> getTransactions() async {
    final wallet = await getWallet();
    return wallet.transactions.cast<DriverWalletTransactionModel>();
  }
}
