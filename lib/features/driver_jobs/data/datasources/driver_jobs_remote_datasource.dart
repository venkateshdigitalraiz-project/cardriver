import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../domain/entities/driver_job_entity.dart';

abstract class DriverJobsRemoteDataSource {
  Future<DriverJobListResponseEntity> getDriverJobs({
    String? token,
    int page = 1,
    int limit = 10,
    String? search,
    String? jobType,
  });

  Future<DriverJobEntity> getDriverJobDetails(String jobId, {String? token});

  Future<bool> acceptDriverJob(String jobId, {String? token});

  Future<bool> rejectDriverJob(String jobId, {String? reason, String? token});
}

class DriverJobsRemoteDataSourceImpl implements DriverJobsRemoteDataSource {
  final http.Client _client;
  final LocalStorageService? storageService;

  DriverJobsRemoteDataSourceImpl({http.Client? client, this.storageService})
    : _client = client ?? LoggingHttpClient();

  Future<String> _resolveCleanToken(String? provided) async {
    String cleanToken = (provided ?? '').trim();
    if (cleanToken.isNotEmpty) {
      return LocalStorageService.cleanToken(cleanToken);
    }
    return await LocalStorageService.getOrCollectToken(storageService);
  }

  @override
  Future<DriverJobListResponseEntity> getDriverJobs({
    String? token,
    int page = 1,
    int limit = 10,
    String? search,
    String? jobType,
  }) async {
    final cleanToken = await _resolveCleanToken(token);

    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (jobType != null &&
        jobType.trim().isNotEmpty &&
        jobType.trim().toLowerCase() != 'all') {
      queryParams['jobType'] = jobType.trim().toLowerCase();
    }

    final baseUri = Uri.parse(ApiEndpoints.driverJobs);
    final uri = baseUri.replace(queryParameters: queryParams);

    log('🚀 [DriverJobsRemoteDataSource] GET $uri');
    log(
      '🔑 [DriverJobsRemoteDataSource] Token: ${cleanToken.substring(0, cleanToken.length > 15 ? 15 : cleanToken.length)}...',
    );

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
      'Cookie': 'driver_token=$cleanToken; token=$cleanToken',
    };

    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              log(
                '⏱️ [DriverJobsRemoteDataSource] Timeout requesting driver jobs',
              );
              throw Exception(
                'Connection timed out while fetching driver jobs.',
              );
            },
          );

      log('📥 [DriverJobsRemoteDataSource] Status: ${response.statusCode}');
      log('📥 [DriverJobsRemoteDataSource] Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return DriverJobListResponseEntity.fromJson(decoded);
        } else if (decoded is List) {
          return DriverJobListResponseEntity.fromJson({
            'success': true,
            'message': 'Driver jobs fetched successfully',
            'data': decoded,
            'total': decoded.length,
            'page': page,
            'limit': limit,
          });
        }
      } else {
        try {
          final dynamic errorJson = jsonDecode(response.body);
          if (errorJson is Map && errorJson['message'] != null) {
            throw Exception(errorJson['message'].toString());
          }
        } catch (e) {
          if (e is! FormatException) rethrow;
        }
        throw Exception(
          'Failed to load driver jobs (status ${response.statusCode})',
        );
      }
    } catch (e) {
      log('⚠️ [DriverJobsRemoteDataSource] Error fetching driver jobs: $e');
      rethrow;
    }

    throw Exception('Failed to load driver jobs.');
  }

  @override
  Future<DriverJobEntity> getDriverJobDetails(
    String jobId, {
    String? token,
  }) async {
    final cleanToken = await _resolveCleanToken(token);
    final url = '${ApiEndpoints.driverJobs}/$jobId';
    final uri = Uri.parse(url);

    log('🚀 [DriverJobsRemoteDataSource] GET $uri');
    log(
      '🔑 [DriverJobsRemoteDataSource] Token: ${cleanToken.substring(0, cleanToken.length > 15 ? 15 : cleanToken.length)}...',
    );

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
      'Cookie': 'driver_token=$cleanToken; token=$cleanToken',
    };

    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              log(
                '⏱️ [DriverJobsRemoteDataSource] Timeout requesting job details',
              );
              throw Exception(
                'Connection timed out while fetching job details.',
              );
            },
          );

      log('📥 [DriverJobsRemoteDataSource] Status: ${response.statusCode}');
      log('📥 [DriverJobsRemoteDataSource] Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final item = decoded['data'] ?? decoded['job'] ?? decoded;
          if (item is Map<String, dynamic>) {
            return DriverJobEntity.fromJson(item);
          }
        }
      } else {
        try {
          final dynamic errorJson = jsonDecode(response.body);
          if (errorJson is Map && errorJson['message'] != null) {
            throw Exception(errorJson['message'].toString());
          }
        } catch (e) {
          if (e is! FormatException) rethrow;
        }
        throw Exception(
          'Failed to load job details (status ${response.statusCode})',
        );
      }
    } catch (e) {
      log('⚠️ [DriverJobsRemoteDataSource] Error fetching job details: $e');
      rethrow;
    }

    throw Exception('Failed to load job details.');
  }

  @override
  Future<bool> acceptDriverJob(String jobId, {String? token}) async {
    final cleanToken = await _resolveCleanToken(token);
    final url = ApiEndpoints.driverAcceptJob(jobId);
    final uri = Uri.parse(url);

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
      'Cookie': 'driver_token=$cleanToken; token=$cleanToken',
    };

    print('════════════════════════════════════════════════════════════════');
    print('🚀 [API ACCEPT JOB REQUEST]');
    print('URL: $url');
    print('Method: POST');
    print(
      'Authorization: Bearer ${cleanToken.substring(0, cleanToken.length > 15 ? 15 : cleanToken.length)}...',
    );
    print('Content-Type: application/json');
    print('Body: {}');
    print('════════════════════════════════════════════════════════════════');

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode({}))
          .timeout(const Duration(seconds: 15));

      print('════════════════════════════════════════════════════════════════');
      print('📥 [API ACCEPT JOB RESPONSE]');
      print('URL: $url');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('════════════════════════════════════════════════════════════════');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      try {
        final dynamic errorJson = jsonDecode(response.body);
        if (errorJson is Map && errorJson['message'] != null) {
          throw Exception(errorJson['message'].toString());
        }
      } catch (e) {
        if (e is! FormatException) rethrow;
      }
      throw Exception('Failed to accept job (status ${response.statusCode})');
    } catch (e) {
      print('❌ [API ACCEPT JOB ERROR]: $e');
      log('⚠️ [DriverJobsRemoteDataSource] Accept job error: $e');
      rethrow;
    }
  }

  @override
  Future<bool> rejectDriverJob(
    String jobId, {
    String? reason,
    String? token,
  }) async {
    final cleanToken = await _resolveCleanToken(token);
    final url = ApiEndpoints.driverRejectJob(jobId);
    final uri = Uri.parse(url);

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
      'Cookie': 'driver_token=$cleanToken; token=$cleanToken',
    };

    final effectiveReason = (reason != null && reason.trim().isNotEmpty)
        ? reason.trim()
        : 'Location too far from current service area';
    final bodyMap = {'reason': effectiveReason};
    final bodyJson = jsonEncode(bodyMap);

    print('════════════════════════════════════════════════════════════════');
    print('🚀 [API REJECT JOB REQUEST]');
    print('URL: $url');
    print('Method: POST');
    print(
      'Authorization: Bearer ${cleanToken.substring(0, cleanToken.length > 15 ? 15 : cleanToken.length)}...',
    );
    print('Content-Type: application/json');
    print('Body: $bodyJson');
    print('════════════════════════════════════════════════════════════════');

    try {
      final response = await _client
          .post(uri, headers: headers, body: bodyJson)
          .timeout(const Duration(seconds: 15));

      print('════════════════════════════════════════════════════════════════');
      print('📥 [API REJECT JOB RESPONSE]');
      print('URL: $url');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('════════════════════════════════════════════════════════════════');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      try {
        final dynamic errorJson = jsonDecode(response.body);
        if (errorJson is Map && errorJson['message'] != null) {
          throw Exception(errorJson['message'].toString());
        }
      } catch (e) {
        if (e is! FormatException) rethrow;
      }
      throw Exception('Failed to reject job (status ${response.statusCode})');
    } catch (e) {
      print('❌ [API REJECT JOB ERROR]: $e');
      log('⚠️ [DriverJobsRemoteDataSource] Reject job error: $e');
      rethrow;
    }
  }
}
