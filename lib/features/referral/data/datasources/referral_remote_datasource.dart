import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../models/referral_model.dart';

abstract class ReferralRemoteDataSource {
  Future<ReferralModel> getReferralInfo({String? token});
}

class ReferralRemoteDataSourceImpl implements ReferralRemoteDataSource {
  final http.Client _client;

  ReferralRemoteDataSourceImpl({http.Client? client})
      : _client = client ?? LoggingHttpClient();

  Future<String> _resolveCleanToken(String? provided) async {
    final clean = (provided ?? '').trim();
    if (clean.isNotEmpty) {
      return LocalStorageService.cleanToken(clean);
    }
    return await LocalStorageService.getOrCollectToken();
  }

  @override
  Future<ReferralModel> getReferralInfo({String? token}) async {
    final effectiveToken = await _resolveCleanToken(token);
    final authHeaders = {
      'Authorization': 'Bearer $effectiveToken',
      'Cookie': 'driver_token=$effectiveToken',
      'Accept': 'application/json',
    };

    String driverId = '';
    int? profileReferralCount;
    double? profileReferralEarnings;
    try {
      final prefs = await SharedPreferences.getInstance();
      driverId = prefs.getString(LocalStorageService.keyDriverCustomId) ??
          prefs.getString('driver_id') ??
          '';
    } catch (_) {}

    // Fetch latest driverId, referralCount, referralEarnings from /api/driver/profile
    try {
      final profileUri = Uri.parse(ApiEndpoints.driverProfile);
      log('🚀 [ReferralRemoteDataSource] GET $profileUri');
      final profileResponse = await _client.get(
        profileUri,
        headers: authHeaders,
      );
      if (profileResponse.statusCode == 200) {
        final decoded = jsonDecode(profileResponse.body);
        if (decoded is Map<String, dynamic>) {
          final dataMap = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          final driverMap = dataMap['driver'] is Map<String, dynamic>
              ? dataMap['driver'] as Map<String, dynamic>
              : dataMap;
          final fetchedDriverId =
              (driverMap['driverId'] ??
                      dataMap['driverId'] ??
                      decoded['driverId'])
                  ?.toString()
                  .trim() ??
              '';
          final rawCount = driverMap['referralCount'] ??
              dataMap['referralCount'] ??
              decoded['referralCount'];
          if (rawCount is num) {
            profileReferralCount = rawCount.toInt();
          } else if (rawCount != null) {
            profileReferralCount = int.tryParse(rawCount.toString());
          }
          final rawEarnings = driverMap['referralEarnings'] ??
              dataMap['referralEarnings'] ??
              decoded['referralEarnings'];
          if (rawEarnings is num) {
            profileReferralEarnings = rawEarnings.toDouble();
          } else if (rawEarnings != null) {
            profileReferralEarnings = double.tryParse(rawEarnings.toString());
          }
          if (fetchedDriverId.isNotEmpty) {
            driverId = fetchedDriverId;
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(
                LocalStorageService.keyDriverCustomId,
                driverId,
              );
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      log('⚠️ [ReferralRemoteDataSource] Profile fetch notice: $e');
    }

    final fallbackCode = driverId;
    final uri = Uri.parse('${ApiEndpoints.baseUrl}/driver/referral');
    log('🚀 [ReferralRemoteDataSource] GET $uri');

    try {
      final response = await _client.get(
        uri,
        headers: authHeaders,
      );

      log('📥 [ReferralRemoteDataSource] status=${response.statusCode} body=${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          return ReferralModel.fromJson(
            data,
            defaultCode: fallbackCode,
            fallbackReferrals: profileReferralCount,
            fallbackEarned: profileReferralEarnings,
          );
        }
      }
    } catch (e, stack) {
      log('⚠️ [ReferralRemoteDataSource] API error: $e\n$stack');
    }

    return ReferralModel(
      referralCode: fallbackCode,
      shareLink: 'https://cardriver.app/join?ref=$fallbackCode',
      rewardPerReferral: 100.0,
      totalReferrals: profileReferralCount ?? 0,
      totalEarned: profileReferralEarnings ?? 0.0,
      currency: '₹',
    );
  }
}

