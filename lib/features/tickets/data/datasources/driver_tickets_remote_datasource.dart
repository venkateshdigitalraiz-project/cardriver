import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_logger.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../models/driver_ticket_model.dart';

abstract class DriverTicketsRemoteDataSource {
  Future<List<DriverTicketModel>> getTickets({
    String? token,
    int page = 1,
    int limit = 10,
    String? status,
    String? search,
  });

  Future<DriverTicketModel> createTicket({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
    String? token,
  });

  Future<List<TicketMessageModel>> getTicketMessages({
    required String ticketId,
    String? token,
  });

  Future<TicketMessageModel> replyToTicket({
    required String ticketId,
    required String message,
    String? token,
  });
}

class DriverTicketsRemoteDataSourceImpl
    implements DriverTicketsRemoteDataSource {
  static const String _kCachedTicketsKey = 'driver_tickets_cache_v1';
  final http.Client _client;

  DriverTicketsRemoteDataSourceImpl({http.Client? client})
    : _client = client ?? LoggingHttpClient();

  Future<String> _resolveToken(String? provided) async {
    final clean = (provided ?? '').trim();
    if (clean.isNotEmpty) {
      return LocalStorageService.cleanToken(clean);
    }
    return await LocalStorageService.getOrCollectToken();
  }

  Future<List<DriverTicketModel>> _readCachedTickets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kCachedTicketsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (e) => DriverTicketModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveCachedTickets(List<DriverTicketModel> tickets) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCachedTicketsKey,
        jsonEncode(tickets.map((t) => t.toJson()).toList()),
      );
    } catch (_) {}
  }

  @override
  Future<List<DriverTicketModel>> getTickets({
    String? token,
    int page = 1,
    int limit = 10,
    String? status,
    String? search,
  }) async {
    final effectiveToken = await _resolveToken(token);
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      if (status != null && status.trim().isNotEmpty && status != 'All')
        'status': status.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse(
      ApiEndpoints.driverTickets,
    ).replace(queryParameters: queryParams);
    log('🚀 [DriverTicketsDataSource] GET $uri');

    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $effectiveToken',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      log(
        '📥 [DriverTicketsDataSource] GET status=${response.statusCode} body=${response.body}',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        List<dynamic> rawList = [];
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final data = map['data'];
          if (data is List) {
            rawList = data;
          } else if (data is Map && data['tickets'] is List) {
            rawList = data['tickets'] as List;
          } else if (map['tickets'] is List) {
            rawList = map['tickets'] as List;
          }
        } else if (decoded is List) {
          rawList = decoded;
        }

        final tickets = rawList
            .whereType<Map>()
            .map(
              (e) => DriverTicketModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
        if (page == 1 &&
            (status == null || status == 'All' || status.isEmpty) &&
            (search == null || search.isEmpty)) {
          await _saveCachedTickets(tickets);
        }
        return tickets;
      }

      if (response.statusCode == 404 && page == 1) {
        return await _readCachedTickets();
      }
    } catch (e) {
      log('⚠️ [DriverTicketsDataSource] GET fallback to cache: $e');
      if (page == 1) {
        return await _readCachedTickets();
      }
    }

    if (page == 1) {
      return await _readCachedTickets();
    }
    return [];
  }

  @override
  Future<DriverTicketModel> createTicket({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
    String? token,
  }) async {
    final effectiveToken = await _resolveToken(token);
    final uri = Uri.parse(ApiEndpoints.driverTickets);
    final cleanBookingId = bookingId?.trim();
    log(
      '🚀 [DriverTicketsDataSource] POST $uri | category=$category | priority=$priority | bookingId=$cleanBookingId | subject=$title',
    );

    try {
      final http.Response response;
      if (imagePath != null &&
          imagePath.isNotEmpty &&
          File(imagePath).existsSync()) {
        final request = http.MultipartRequest('POST', uri)
          ..headers['Authorization'] = 'Bearer $effectiveToken'
          ..headers['Accept'] = 'application/json'
          ..fields['category'] = category
          ..fields['priority'] = priority
          ..fields['subject'] = title
          ..fields['message'] = description;
        if (cleanBookingId != null && cleanBookingId.isNotEmpty) {
          request.fields['bookingId'] = cleanBookingId;
        }

        final filename = imagePath.split(Platform.pathSeparator).last;
        request.files.add(
          await http.MultipartFile.fromPath(
            'attachment',
            imagePath,
            filename: filename,
          ),
        );

        final streamed = await _client
            .send(request)
            .timeout(const Duration(seconds: 20));
        response = await http.Response.fromStream(streamed);
      } else {
        final payload = <String, dynamic>{
          'category': category,
          'subject': title,
          'message': description,
          if (cleanBookingId != null && cleanBookingId.isNotEmpty)
            'bookingId': cleanBookingId,
          'priority': priority,
        };
        response = await _client
            .post(
              uri,
              headers: {
                'Authorization': 'Bearer $effectiveToken',
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 15));
      }

      log(
        '📥 [DriverTicketsDataSource] POST status=${response.statusCode} body=${response.body}',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final ticketJson = map['data'] is Map
              ? Map<String, dynamic>.from(map['data'] as Map)
              : (map['ticket'] is Map
                    ? Map<String, dynamic>.from(map['ticket'] as Map)
                    : map);
          final created = DriverTicketModel.fromJson(ticketJson);
          final cached = await _readCachedTickets();
          await _saveCachedTickets([created, ...cached]);
          return created;
        }
      }

      if (response.statusCode == 404) {
        return await _saveLocalTicket(
          title: title,
          description: description,
          category: category,
          bookingId: cleanBookingId,
          priority: priority,
          imagePath: imagePath,
        );
      }

      String msg = 'Failed to submit ticket (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          msg = decoded['message'].toString();
        }
      } catch (_) {}
      throw Exception(msg);
    } catch (e) {
      if (e.toString().contains('404')) {
        return await _saveLocalTicket(
          title: title,
          description: description,
          category: category,
          bookingId: cleanBookingId,
          priority: priority,
          imagePath: imagePath,
        );
      }
      log('❌ [DriverTicketsDataSource] POST error: $e');
      rethrow;
    }
  }

  Future<DriverTicketModel> _saveLocalTicket({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
  }) async {
    final now = DateTime.now();
    final numPart = (1000 + (now.millisecondsSinceEpoch % 9000)).toString();
    final created = DriverTicketModel(
      id: now.millisecondsSinceEpoch.toString(),
      ticketNumber: 'TK-$numPart',
      title: title,
      description: description,
      category: category,
      bookingId: (bookingId != null && bookingId.isNotEmpty) ? bookingId : null,
      priority: priority,
      status: 'Open',
      imagePath: imagePath,
      createdAt: now,
    );
    final cached = await _readCachedTickets();
    await _saveCachedTickets([created, ...cached]);
    return created;
  }

  @override
  Future<List<TicketMessageModel>> getTicketMessages({
    required String ticketId,
    String? token,
  }) async {
    final effectiveToken = await _resolveToken(token);
    final uri = Uri.parse(
      ApiEndpoints.driverSupportMessages,
    ).replace(queryParameters: {'ticketId': ticketId});
    log('🚀 [DriverTicketsDataSource] GET $uri');

    final response = await _client
        .get(
          uri,
          headers: {
            'Authorization': 'Bearer $effectiveToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    log(
      '📥 [DriverTicketsDataSource] GET MESSAGES status=${response.statusCode} body=${response.body}',
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      List<dynamic> rawList = [];
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final data = map['data'];
        if (data is List) {
          rawList = data;
        } else if (data is Map && data['messages'] is List) {
          rawList = data['messages'] as List;
        } else if (map['messages'] is List) {
          rawList = map['messages'] as List;
        }
      } else if (decoded is List) {
        rawList = decoded;
      }

      return rawList
          .whereType<Map>()
          .map((e) => TicketMessageModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    if (response.statusCode == 404) {
      final cached = await _readCachedTickets();
      for (final t in cached) {
        if (t.id == ticketId || t.ticketNumber == ticketId) {
          return t.replies
              .map(
                (r) => TicketMessageModel(
                  id: r.id,
                  ticketId: r.ticketId,
                  ticketMongoId: r.ticketMongoId,
                  senderRole: r.senderRole,
                  senderName: r.senderName,
                  message: r.message,
                  createdAt: r.createdAt,
                ),
              )
              .toList();
        }
      }
      return [];
    }

    String msg = 'Failed to load messages (${response.statusCode})';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        msg = decoded['message'].toString();
      }
    } catch (_) {}
    throw Exception(msg);
  }

  @override
  Future<TicketMessageModel> replyToTicket({
    required String ticketId,
    required String message,
    String? token,
  }) async {
    final effectiveToken = await _resolveToken(token);
    final uri = Uri.parse(ApiEndpoints.driverSupportMessages);
    final payload = {'ticketId': ticketId, 'text': message};
    log('🚀 [DriverTicketsDataSource] POST $uri | body=$payload');

    try {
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
          .timeout(const Duration(seconds: 15));

      log(
        '📥 [DriverTicketsDataSource] POST MESSAGE status=${response.statusCode} body=${response.body}',
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final data = map['data'];
          if (data is Map) {
            final dataMap = Map<String, dynamic>.from(data);
            final inner = dataMap['message'] is Map
                ? Map<String, dynamic>.from(dataMap['message'] as Map)
                : dataMap;
            return TicketMessageModel.fromJson({
              'sender': 'driver',
              'ticketId': ticketId,
              ...inner,
              if (inner['text'] == null && inner['message'] == null)
                'text': message,
            });
          }
        }
        return TicketMessageModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          ticketId: ticketId,
          senderRole: 'driver',
          senderName: 'You',
          message: message,
          createdAt: DateTime.now(),
        );
      }

      String msg = 'Failed to send message (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          msg = decoded['message'].toString();
        }
      } catch (_) {}
      throw Exception(msg);
    } catch (e) {
      log('❌ [DriverTicketsDataSource] POST MESSAGE error: $e');
      rethrow;
    }
  }
}
