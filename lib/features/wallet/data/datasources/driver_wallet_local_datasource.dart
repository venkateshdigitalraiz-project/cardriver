import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../models/driver_wallet_model.dart';
import '../models/driver_wallet_transaction_model.dart';

abstract class DriverWalletLocalDataSource {
  Future<DriverWalletModel> getWallet({int page = 1, int limit = 20});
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
  Future<DriverWalletModel> getWallet({int page = 1, int limit = 20}) async {
    final token = await LocalStorageService.getOrCollectToken();
    final uri = Uri.parse(
      ApiEndpoints.driverWallet,
    ).replace(queryParameters: {'page': '$page', 'limit': '$limit'});
    log('🚀 [DriverWalletDataSource] GET $uri');

    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
    );

    log(
      '📥 [DriverWalletDataSource] status=${response.statusCode} body=${response.body}',
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final model = DriverWalletModel.fromJson(
          decoded,
          requestedPage: page,
          requestedLimit: limit,
        );
        if (page == 1) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kDriverWalletKey, jsonEncode(model.toJson()));
        }
        return model;
      }
    }

    throw Exception('Failed to load wallet (status: ${response.statusCode})');
  }

  @override
  Future<DriverWalletModel> withdrawFunds(
    double amount,
    String? bankOrUpi,
  ) async {
    final token = await LocalStorageService.getOrCollectToken();
    final uri = Uri.parse(ApiEndpoints.driverWalletWithdraw);
    final payload = {'amount': amount % 1 == 0 ? amount.toInt() : amount};
    log('🚀 [DriverWalletDataSource] POST $uri | body=${jsonEncode(payload)}');

    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () =>
              throw Exception('Connection timed out during withdrawal.'),
        );

    log(
      '📥 [DriverWalletDataSource] withdraw status=${response.statusCode} body=${response.body}',
    );

    final dynamic decoded = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};
    final Map<String, dynamic> dataMap = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        dataMap['success'] != false) {
      return await getWallet();
    }

    final msg =
        dataMap['message']?.toString() ??
        'Withdrawal failed (status: ${response.statusCode})';
    throw Exception(msg);
  }

  @override
  Future<DriverWalletModel> addMoney(double amount, String? method) async {
    final token = await LocalStorageService.getOrCollectToken();
    final uri = Uri.parse(ApiEndpoints.driverWalletRecharge);
    final payload = {
      'amount': amount % 1 == 0 ? amount.toInt() : amount,
      'paymentMethod': (method != null && method.trim().isNotEmpty)
          ? method.trim()
          : 'razorpay',
    };
    log('🚀 [DriverWalletDataSource] POST $uri | body=${jsonEncode(payload)}');

    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () =>
              throw Exception('Connection timed out while recharging wallet.'),
        );

    log(
      '📥 [DriverWalletDataSource] recharge status=${response.statusCode} body=${response.body}',
    );

    final dynamic decoded = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};
    final Map<String, dynamic> dataMap = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        dataMap['success'] != false) {
      return await getWallet();
    }

    final msg =
        dataMap['message']?.toString() ??
        'Wallet recharge failed (status: ${response.statusCode})';
    throw Exception(msg);
  }

  @override
  Future<List<DriverWalletTransactionModel>> getTransactions() async {
    final wallet = await getWallet();
    return wallet.transactions.cast<DriverWalletTransactionModel>();
  }
}
