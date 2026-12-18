import 'package:equatable/equatable.dart';

/// Entity representing the response from POST /api/driver/bookings/trip-status
class TripStatusUpdateResult extends Equatable {
  final bool success;
  final String message;
  final String bookingId;
  final String bookingStatus;
  final String? tripStartedAt;
  final String? tripCompletedAt;
  final double? actualDistance;
  final double? totalAmount;
  final double? payableAmount;
  final double? extraTimeCharge;
  final double? actualHours;
  final int? totalSeconds;
  final int? extraSeconds;
  final bool showQrCode;
  final String? qrCodeId;
  final String? qrCodeUrl;

  const TripStatusUpdateResult({
    required this.success,
    required this.message,
    required this.bookingId,
    required this.bookingStatus,
    this.tripStartedAt,
    this.tripCompletedAt,
    this.actualDistance,
    this.totalAmount,
    this.payableAmount,
    this.extraTimeCharge,
    this.actualHours,
    this.totalSeconds,
    this.extraSeconds,
    this.showQrCode = false,
    this.qrCodeId,
    this.qrCodeUrl,
  });

  factory TripStatusUpdateResult.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] is Map ? json['data'] as Map : json;
    final data =
        rawData['booking'] is Map ? rawData['booking'] as Map : rawData;

    double? toD(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse('$v');
    }

    int? toI(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toInt();
      return int.tryParse('$v');
    }

    final rawShowQr = data['showQrCode'] ?? json['showQrCode'];
    final bool parsedShowQr =
        rawShowQr == true || rawShowQr?.toString().toLowerCase() == 'true';

    return TripStatusUpdateResult(
      success: json['success'] == true,
      message: json['message']?.toString() ?? 'Status updated successfully',
      bookingId: (data['bookingId'] ?? json['bookingId'] ?? '').toString(),
      bookingStatus:
          (data['bookingStatus'] ?? json['bookingStatus'] ?? '').toString(),
      tripStartedAt: data['tripStartedAt']?.toString(),
      tripCompletedAt: data['tripCompletedAt']?.toString(),
      actualDistance: toD(data['actualDistance']),
      totalAmount: toD(data['totalAmount']),
      payableAmount: toD(data['payableAmount'] ?? json['payableAmount']),
      extraTimeCharge: toD(data['extraTimeCharge']),
      actualHours: toD(data['actualHours']),
      totalSeconds: toI(data['totalSeconds']),
      extraSeconds: toI(data['extraSeconds']),
      showQrCode: parsedShowQr,
      qrCodeId: (data['qrCodeId'] ?? json['qrCodeId'])?.toString(),
      qrCodeUrl: (data['qrCodeUrl'] ?? json['qrCodeUrl'])?.toString(),
    );
  }

  @override
  List<Object?> get props => [
        success,
        message,
        bookingId,
        bookingStatus,
        tripStartedAt,
        tripCompletedAt,
        actualDistance,
        totalAmount,
        payableAmount,
        extraTimeCharge,
        actualHours,
        totalSeconds,
        extraSeconds,
        showQrCode,
        qrCodeId,
        qrCodeUrl,
      ];
}
