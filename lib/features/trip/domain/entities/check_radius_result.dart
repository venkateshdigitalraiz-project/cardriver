import 'package:equatable/equatable.dart';

class CheckRadiusResult extends Equatable {
  final bool success;
  final String message;
  final String bookingId;
  final String serviceType;
  final double distanceMeters;
  final double distanceKm;
  final double localStationRadiusMeters;
  final bool crossedRadius;
  final bool convertedNow;

  const CheckRadiusResult({
    this.success = false,
    this.message = '',
    this.bookingId = '',
    this.serviceType = '',
    this.distanceMeters = 0.0,
    this.distanceKm = 0.0,
    this.localStationRadiusMeters = 0.0,
    this.crossedRadius = false,
    this.convertedNow = false,
  });

  factory CheckRadiusResult.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : <String, dynamic>{};

    return CheckRadiusResult(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      bookingId: dataMap['bookingId']?.toString() ?? '',
      serviceType: dataMap['serviceType']?.toString() ?? '',
      distanceMeters: _toDouble(dataMap['distanceMeters']),
      distanceKm: _toDouble(dataMap['distanceKm']),
      localStationRadiusMeters: _toDouble(dataMap['localStationRadiusMeters']),
      crossedRadius: dataMap['crossedRadius'] == true,
      convertedNow: dataMap['convertedNow'] == true,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  List<Object?> get props => [
    success,
    message,
    bookingId,
    serviceType,
    distanceMeters,
    distanceKm,
    localStationRadiusMeters,
    crossedRadius,
    convertedNow,
  ];
}
