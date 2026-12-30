import 'package:equatable/equatable.dart';

/// Clean Architecture Entity representing a Driver-to-Driver (D-to-D) Booking.
class DtoDBookingEntity extends Equatable {
  final String id;
  final String bookingId;
  final String serviceType;
  final String tripType;
  final String bookingMode;
  final String scheduledStartTime;
  final int? durationDays;
  final int? durationHours;
  final String? returnDate;
  final String pickupAddress;
  final List<double> pickupCoordinates;
  final String dropAddress;
  final List<double> dropCoordinates;
  final String vehicleType;
  final String transmission;
  final String vehicleNumber;
  final int numberOfPassengers;
  final List<String> driverReturnOption;
  final String baseAmount;
  final String driverFee;
  final String taxAmount;
  final dynamic totalAmount;
  final String estimatedDistance;
  final String userNotes;
  final String status;
  final String message;
  final String? createdAt;
  final Map<String, dynamic>? rawData;

  String? get razorpayOrderId {
    final raw = rawData;
    if (raw == null) return null;
    String? pick(Map? m) {
      if (m == null) return null;
      return m['razorpayOrderId']?.toString() ??
          m['orderId']?.toString() ??
          (m['razorpayOrder'] is Map
              ? m['razorpayOrder']['id']?.toString()
              : null) ??
          (m['order'] is Map ? m['order']['id']?.toString() : null);
    }

    final dataMap = raw['data'] is Map ? raw['data'] as Map : null;
    final bookingMap = dataMap?['booking'] is Map
        ? dataMap!['booking'] as Map
        : (raw['booking'] is Map ? raw['booking'] as Map : null);
    return pick(bookingMap) ?? pick(dataMap) ?? pick(raw);
  }

  const DtoDBookingEntity({
    this.id = '',
    this.bookingId = '',
    required this.serviceType,
    required this.tripType,
    this.bookingMode = 'scheduled',
    required this.scheduledStartTime,
    this.durationDays,
    this.durationHours,
    this.returnDate,
    required this.pickupAddress,
    this.pickupCoordinates = const [],
    required this.dropAddress,
    this.dropCoordinates = const [],
    this.vehicleType = '',
    this.transmission = '',
    this.vehicleNumber = '',
    this.numberOfPassengers = 4,
    this.driverReturnOption = const [],
    this.baseAmount = '',
    this.driverFee = '',
    this.taxAmount = '',
    required this.totalAmount,
    this.estimatedDistance = '',
    this.userNotes = '',
    this.status = 'confirmed',
    this.message = '',
    this.createdAt,
    this.rawData,
  });

  DtoDBookingEntity copyWith({
    String? status,
    String? message,
  }) {
    return DtoDBookingEntity(
      id: id,
      bookingId: bookingId,
      serviceType: serviceType,
      tripType: tripType,
      bookingMode: bookingMode,
      scheduledStartTime: scheduledStartTime,
      durationDays: durationDays,
      durationHours: durationHours,
      returnDate: returnDate,
      pickupAddress: pickupAddress,
      pickupCoordinates: pickupCoordinates,
      dropAddress: dropAddress,
      dropCoordinates: dropCoordinates,
      vehicleType: vehicleType,
      transmission: transmission,
      vehicleNumber: vehicleNumber,
      numberOfPassengers: numberOfPassengers,
      driverReturnOption: driverReturnOption,
      baseAmount: baseAmount,
      driverFee: driverFee,
      taxAmount: taxAmount,
      totalAmount: totalAmount,
      estimatedDistance: estimatedDistance,
      userNotes: userNotes,
      status: status ?? this.status,
      message: message ?? this.message,
      createdAt: createdAt,
      rawData: rawData,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookingId,
        serviceType,
        tripType,
        bookingMode,
        scheduledStartTime,
        durationDays,
        durationHours,
        returnDate,
        pickupAddress,
        pickupCoordinates,
        dropAddress,
        dropCoordinates,
        vehicleType,
        transmission,
        vehicleNumber,
        numberOfPassengers,
        driverReturnOption,
        baseAmount,
        driverFee,
        taxAmount,
        totalAmount,
        estimatedDistance,
        userNotes,
        status,
        message,
        createdAt,
      ];
}

