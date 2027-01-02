import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:dio/dio.dart' show DioMediaType;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../domain/entities/check_radius_result.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/entities/trip_status_update_result.dart';

abstract class TripRemoteDataSource {
  Future<List<TripEntity>> getDriverBookings({
    String? token,
    String? bookingStatus,
  });
  Future<TripEntity> getDriverBookingDetails({
    required String bookingId,
    String? token,
  });
  Future<TripStatusUpdateResult> updateTripStatus({
    required String bookingId,
    required String action,
    String? otp,
    double? actualDistance,
    double? latitude,
    double? longitude,
    String? selfiePath,
    String? token,
  });
  Future<CheckRadiusResult?> checkRadius({
    required String bookingId,
    required double latitude,
    required double longitude,
    String? token,
  });
  Future<({bool success, String message})> confirmBookingPayment({
    required String bookingId,
    String paymentMethod = 'cash',
    String? qrCodeId,
    String? token,
  });
  Future<String> submitSupportTicket({
    required String category,
    required String subject,
    required String message,
    String? bookingId,
    required String priority,
    String? token,
  });
}

class TripRemoteDataSourceImpl implements TripRemoteDataSource {
  final http.Client _client;

  TripRemoteDataSourceImpl({http.Client? client})
    : _client = client ?? LoggingHttpClient();

  Future<String> _resolveCleanToken(String? provided) async {
    final clean = (provided ?? '').trim();
    if (clean.isNotEmpty) {
      return LocalStorageService.cleanToken(clean);
    }
    return await LocalStorageService.getOrCollectToken();
  }

  @override
  Future<List<TripEntity>> getDriverBookings({
    String? token,
    String? bookingStatus,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);

    final baseUri = Uri.parse(ApiEndpoints.driverBookings);
    final trimmedStatus = bookingStatus?.trim() ?? '';
    final uri = trimmedStatus.isNotEmpty
        ? baseUri.replace(
            queryParameters: {
              ...baseUri.queryParameters,
              'bookingStatus': trimmedStatus,
            },
          )
        : baseUri;
    log('🚀 [TripRemoteDataSource] GET $uri with Bearer token');

    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $effectiveToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              log(
                '⏱️ [TripRemoteDataSource] Request timed out after 15 seconds',
              );
              throw Exception('Connection timed out while fetching bookings.');
            },
          );

      log('📥 [TripRemoteDataSource] Status: ${response.statusCode}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        List<dynamic> bookingListJson = [];

        if (decoded is Map) {
          final data = decoded['data'];
          if (data is Map && data['bookings'] is List) {
            bookingListJson = data['bookings'] as List;
          } else if (decoded['bookings'] is List) {
            bookingListJson = decoded['bookings'] as List;
          } else if (data is List) {
            bookingListJson = data;
          }
        } else if (decoded is List) {
          bookingListJson = decoded;
        }

        final bookings = bookingListJson
            .whereType<Map>()
            .map((item) => TripEntity.fromJson(Map<String, dynamic>.from(item)))
            .toList();

        log(
          '✅ [TripRemoteDataSource] Successfully parsed ${bookings.length} bookings',
        );
        return bookings;
      } else {
        String errorMessage =
            'Failed to load bookings (${response.statusCode})';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errorMessage = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMessage);
      }
    } catch (e) {
      log('❌ [TripRemoteDataSource] Error fetching bookings: $e');
      rethrow;
    }
  }

  @override
  Future<TripEntity> getDriverBookingDetails({
    required String bookingId,
    String? token,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);

    final uri = Uri.parse(ApiEndpoints.driverBookingDetails(bookingId));
    log('🚀 [TripRemoteDataSource] GET $uri with Bearer token');

    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $effectiveToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              log(
                '⏱️ [TripRemoteDataSource] Booking details request timed out',
              );
              throw Exception(
                'Connection timed out while fetching booking details.',
              );
            },
          );

      log(
        '📥 [TripRemoteDataSource] Booking Details Status: ${response.statusCode}',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final data = decoded['data'];
          if (data is Map && data['booking'] != null) {
            return TripEntity.fromJson(
              Map<String, dynamic>.from(data['booking']),
            );
          }
          if (decoded['booking'] != null) {
            return TripEntity.fromJson(
              Map<String, dynamic>.from(decoded['booking']),
            );
          }
          if (data is Map) {
            return TripEntity.fromJson(Map<String, dynamic>.from(data));
          }
        }
        throw Exception('Invalid booking details response format.');
      } else {
        String errorMessage =
            'Failed to load booking details (${response.statusCode})';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errorMessage = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMessage);
      }
    } catch (e) {
      log('❌ [TripRemoteDataSource] Error fetching booking details: $e');
      rethrow;
    }
  }

  @override
  Future<TripStatusUpdateResult> updateTripStatus({
    required String bookingId,
    required String action,
    String? otp,
    double? actualDistance,
    double? latitude,
    double? longitude,
    String? selfiePath,
    String? token,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);
    if (selfiePath != null && selfiePath.isNotEmpty) {
      log('📸 [TripRemoteDataSource] Verified driver selfie path: $selfiePath');
    }

    final uri = Uri.parse(ApiEndpoints.driverTripStatus);
    final Map<String, dynamic> requestBody = {
      'bookingId': bookingId,
      'action': action,
      if (otp != null && otp.isNotEmpty) 'otp': otp,
      if (actualDistance != null) 'actualDistance': actualDistance,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
    debugPrint(
      '════════════════════════════════════════════════════════════════',
    );
    debugPrint('🚀 [TRIP STATUS REQUEST] action="$action" -> POST $uri');
    debugPrint('📦 [TRIP STATUS BODY] ${jsonEncode(requestBody)}');
    if (selfiePath != null && selfiePath.isNotEmpty) {
      debugPrint('📸 [TRIP STATUS FILE] startTripPhoto=$selfiePath');
    }
    debugPrint(
      '════════════════════════════════════════════════════════════════',
    );

    try {
      final http.Response response;
      if (selfiePath != null && selfiePath.isNotEmpty) {
        final multipartRequest = http.MultipartRequest('POST', uri)
          ..headers['Authorization'] = 'Bearer $effectiveToken'
          ..headers['Accept'] = 'application/json'
          ..fields['bookingId'] = bookingId
          ..fields['action'] = action;

        if (otp != null && otp.isNotEmpty) {
          multipartRequest.fields['otp'] = otp;
        }
        if (actualDistance != null) {
          multipartRequest.fields['actualDistance'] = actualDistance.toString();
        }
        if (latitude != null) {
          multipartRequest.fields['latitude'] = latitude.toString();
        }
        if (longitude != null) {
          multipartRequest.fields['longitude'] = longitude.toString();
        }

        final filename = selfiePath.split(Platform.pathSeparator).last;
        final ext = filename.split('.').last.toLowerCase();
        final subtype = ext == 'png'
            ? 'png'
            : (ext == 'webp' ? 'webp' : 'jpeg');

        multipartRequest.files.add(
          await http.MultipartFile.fromPath(
            'startTripPhoto',
            selfiePath,
            filename: filename,
            contentType: DioMediaType('image', subtype),
          ),
        );

        log(
          '📸 [TripRemoteDataSource] Sending multipart POST $uri with startTripPhoto=$selfiePath, fields=${multipartRequest.fields}',
        );

        final streamedResponse = await _client
            .send(multipartRequest)
            .timeout(
              const Duration(seconds: 20),
              onTimeout: () {
                log(
                  '⏱️ [TripRemoteDataSource] Multipart trip status timed out',
                );
                throw Exception(
                  'Connection timed out while uploading start trip photo.',
                );
              },
            );
        response = await http.Response.fromStream(streamedResponse);
      } else {
        response = await _client
            .post(
              uri,
              headers: {
                'Authorization': 'Bearer $effectiveToken',
                'Content-Type': 'application/json',
              },
              body: jsonEncode(requestBody),
            )
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () {
                log('⏱️ [TripRemoteDataSource] Trip status update timed out');
                throw Exception(
                  'Connection timed out while updating trip status.',
                );
              },
            );
      }

      debugPrint(
        '════════════════════════════════════════════════════════════════',
      );
      debugPrint(
        '📥 [TRIP STATUS RESPONSE] action="$action" | Status: ${response.statusCode}',
      );
      debugPrint('📄 [TRIP STATUS RESPONSE BODY] ${response.body}');
      debugPrint(
        '════════════════════════════════════════════════════════════════',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map) {
          return TripStatusUpdateResult.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
        throw Exception('Invalid response format from trip status API.');
      } else {
        String errorMessage =
            'Failed to update trip status (${response.statusCode})';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errorMessage = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMessage);
      }
    } catch (e) {
      log('❌ [TripRemoteDataSource] Error updating trip status: $e');
      rethrow;
    }
  }

  @override
  Future<CheckRadiusResult?> checkRadius({
    required String bookingId,
    required double latitude,
    required double longitude,
    String? token,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);
    final uri = Uri.parse(ApiEndpoints.driverCheckRadius);
    final Map<String, dynamic> requestBody = {
      'bookingId': bookingId,
      'latitude': latitude,
      'longitude': longitude,
    };
    log('📡 [TripRemoteDataSource] POST $uri body=${jsonEncode(requestBody)}');

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $effectiveToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 10));

      log(
        '📥 [TripRemoteDataSource] check-radius response (${response.statusCode}): ${response.body}',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          return CheckRadiusResult.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (e) {
      log('⚠️ [TripRemoteDataSource] check-radius error: $e');
    }
    return null;
  }

  @override
  Future<({bool success, String message})> confirmBookingPayment({
    required String bookingId,
    String paymentMethod = 'cash',
    String? qrCodeId,
    String? token,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);
    final uri = Uri.parse(ApiEndpoints.driverConfirmPayment);
    final body = <String, dynamic>{
      'bookingId': bookingId,
      if (qrCodeId != null && qrCodeId.isNotEmpty) 'qrCodeId': qrCodeId,
      'paymentMethod': paymentMethod,
    };

    log('🚀 [TripRemoteDataSource] POST $uri body=${jsonEncode(body)}');

    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    log(
      '📥 [TripRemoteDataSource] confirm-payment (${response.statusCode}): ${response.body}',
    );

    String? parsedMessage;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        parsedMessage = decoded['message'].toString();
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return (
        success: true,
        message: parsedMessage ?? 'Payment confirmed and ride completed!',
      );
    }

    if (response.statusCode == 400) {
      return (
        success: false,
        message: parsedMessage ?? 'QR payment not received yet',
      );
    }

    throw Exception(
      parsedMessage ?? 'Failed to confirm payment (${response.statusCode})',
    );
  }

  @override
  Future<String> submitSupportTicket({
    required String category,
    required String subject,
    required String message,
    String? bookingId,
    required String priority,
    String? token,
  }) async {
    final effectiveToken = await _resolveCleanToken(token);
    final uri = Uri.parse(ApiEndpoints.driverTickets);
    final cleanBookingId = bookingId?.trim();
    final payload = <String, dynamic>{
      'category': category,
      'subject': subject,
      'message': message,
      if (cleanBookingId != null && cleanBookingId.isNotEmpty)
        'bookingId': cleanBookingId,
      'priority': priority,
    };

    log('🚀 [TripRemoteDataSource] POST $uri | body=$payload');

    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));

    log(
      '📥 [TripRemoteDataSource] POST support (${response.statusCode}): ${response.body}',
    );

    String? parsedMessage;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        parsedMessage = decoded['message'].toString();
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return parsedMessage ?? 'Ticket submitted successfully!';
    }

    throw Exception(
      parsedMessage ?? 'Failed to submit ticket (${response.statusCode})',
    );
  }
}
