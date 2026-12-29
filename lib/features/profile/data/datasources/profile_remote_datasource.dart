import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:dio/dio.dart' show DioMediaType;
import 'package:http/http.dart' as http;
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../models/driver_profile_model.dart';

abstract class ProfileRemoteDataSource {
  Future<DriverProfileModel> getDriverProfile({String? token});
  Future<DriverProfileModel> updateDriverProfile({
    required Map<String, dynamic> body,
    String? token,
  });
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final http.Client _client;
  final LocalStorageService? storageService;

  ProfileRemoteDataSourceImpl({
    http.Client? client,
    this.storageService,
  }) : _client = client ?? LoggingHttpClient();

  Future<String> _resolveCleanToken(String? provided) async {
    String cleanToken = (provided ?? '').trim();
    if (cleanToken.isNotEmpty) {
      return LocalStorageService.cleanToken(cleanToken);
    }
    return await LocalStorageService.getOrCollectToken(storageService);
  }

  @override
  Future<DriverProfileModel> getDriverProfile({String? token}) async {
    final cleanToken = await _resolveCleanToken(token);

    final uri = Uri.parse(ApiEndpoints.driverProfile);
    log('🚀 [ProfileRemoteDataSource] GET $uri');

    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };

    final response = await _client
        .get(uri, headers: headers)
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            log(
              '⏱️ [ProfileRemoteDataSource] Request timed out for driver profile',
            );
            throw Exception(
              'Connection timed out while fetching driver profile.',
            );
          },
        );

    log('📥 [ProfileRemoteDataSource] Status: ${response.statusCode}');
    log('📥 [ProfileRemoteDataSource] Body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final dynamic data = map['data'] ?? map['driver'] ?? map;
        if (data is Map) {
          final merged = Map<String, dynamic>.from(data);
          for (final key in const [
            'hasActiveSub',
            'hasSubscription',
            'hasActiveSubscription',
            'activeSubscription',
            'allSubscriptions',
          ]) {
            if (merged[key] == null && map[key] != null) {
              merged[key] = map[key];
            }
          }
          final model = DriverProfileModel.fromJson(merged);

          // Also optionally persist updated details to local storage
          if (storageService != null) {
            await storageService!.saveLoginData(
              token: cleanToken,
              id: model.id,
              firstName: model.firstName,
              lastName: model.lastName,
              phone: model.phone,
              email: model.email,
              driverId: model.driverId,
            );
          }

          return model;
        }
      }
      throw const ServerException(
        message: 'Unexpected data format received from driver profile API.',
      );
    } else {
      String serverMessage = '';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          serverMessage = decoded['message'].toString().trim();
        }
      } catch (_) {}

      String friendlyMessage = serverMessage;
      if (response.statusCode == 401) {
        if (friendlyMessage.isEmpty ||
            friendlyMessage.toLowerCase().contains('unauthorized') ||
            friendlyMessage.toLowerCase().contains('token') ||
            friendlyMessage.toLowerCase().contains('expired')) {
          friendlyMessage =
              'Your session has expired. Please log in again to continue.';
        }
        if (storageService != null) {
          try {
            await storageService!.clearLoginData();
          } catch (_) {}
        }
      } else if (response.statusCode == 404) {
        if (friendlyMessage.isEmpty ||
            friendlyMessage.toLowerCase().contains('not found') ||
            friendlyMessage.toLowerCase().contains('driver')) {
          friendlyMessage = 'Driver profile not found. Please log in again.';
        }
        if (storageService != null) {
          try {
            await storageService!.clearLoginData();
          } catch (_) {}
        }
      } else if (friendlyMessage.isEmpty) {
        friendlyMessage = 'Failed to fetch driver profile. Please try again.';
      }

      throw ServerException(
        message: friendlyMessage,
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<DriverProfileModel> updateDriverProfile({
    required Map<String, dynamic> body,
    String? token,
  }) async {
    final cleanToken = await _resolveCleanToken(token);
    final uri = Uri.parse(ApiEndpoints.driverProfile);
    log('🚀 [ProfileRemoteDataSource] PUT (multipart/form-data) $uri | body=$body');

    final request = http.MultipartRequest('PUT', uri);
    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    });

    const fileFieldKeys = {
      'selfie',
      'pancard',
      'aadhaarCardFront',
      'aadhaarCardBack',
      'drivingLicense',
      'passport',
    };

    for (final entry in body.entries) {
      final key = entry.key;
      final value = entry.value;
      if (value == null) continue;

      if (fileFieldKeys.contains(key)) {
        final filePath = value.toString().trim();
        if (filePath.isNotEmpty &&
            !filePath.startsWith('http') &&
            File(filePath).existsSync()) {
          final filename = filePath.split(Platform.pathSeparator).last;
          final ext = filename.split('.').last.toLowerCase();
          final subtype = ext == 'png'
              ? 'png'
              : (ext == 'webp' ? 'webp' : 'jpeg');
          request.files.add(
            await http.MultipartFile.fromPath(
              key,
              filePath,
              filename: filename,
              contentType: DioMediaType('image', subtype),
            ),
          );
        }
      } else {
        request.fields[key] = value.toString();
      }
    }

    final streamedResponse = await _client
        .send(request)
        .timeout(
          const Duration(seconds: 25),
          onTimeout: () {
            throw Exception('Connection timed out while updating profile.');
          },
        );
    final response = await http.Response.fromStream(streamedResponse);

    log('📥 [ProfileRemoteDataSource] PUT Status: ${response.statusCode}');
    log('📥 [ProfileRemoteDataSource] PUT Body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final dynamic data = map['data'] ?? map['driver'] ?? map;
        if (data is Map) {
          final merged = Map<String, dynamic>.from(data);
          for (final key in const [
            'hasActiveSub',
            'hasSubscription',
            'hasActiveSubscription',
            'activeSubscription',
            'allSubscriptions',
          ]) {
            if (merged[key] == null && map[key] != null) {
              merged[key] = map[key];
            }
          }
          final model = DriverProfileModel.fromJson(merged);
          if (storageService != null) {
            await storageService!.saveLoginData(
              token: cleanToken,
              id: model.id,
              firstName: model.firstName,
              lastName: model.lastName,
              phone: model.phone,
              email: model.email,
              driverId: model.driverId,
            );
          }
          return model;
        }
      }
      return getDriverProfile(token: cleanToken);
    }

    String serverMessage = 'Failed to update profile.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        serverMessage = decoded['message'].toString().trim();
      }
    } catch (_) {}

    throw ServerException(
      message: serverMessage,
      statusCode: response.statusCode,
    );
  }
}
