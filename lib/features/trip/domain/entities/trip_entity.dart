import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';
import '../../../home/domain/entities/accepted_ride_entity.dart';
import 'trip_stopover_entity.dart';

/// Represents a driver's booking/trip record from GET /api/driver/bookings.
class TripEntity extends Equatable {
  final String id;
  final String bookingId;
  final String userId;
  final String driverId;
  final String bookingMode;
  final String serviceType;
  final String tripType;
  final String scheduledStartTime;
  final int durationHours;
  final int durationDays;
  final String returnDate;
  final String packageNote;
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;
  final String dropAddress;
  final double dropLat;
  final double dropLng;
  final List<TripStopoverEntity> stopovers;
  final String vehicleType;
  final String transmission;
  final String vehicleOwnership;
  final int numberOfPassengers;
  final double baseAmount;
  final double driverFee;
  final double taxAmount;
  final double totalAmount;
  final String paymentMethod;
  final String paymentStatus;
  final String bookingStatus;
  final String startOtp;
  final String createdAt;
  final String customerFirstName;
  final String customerLastName;
  final String customerPhone;
  final String customerEmail;
  final String customerAddress;
  final String custId;
  final double extraKmAmount;
  final double driverAllowance;
  final double platformFee;
  final double discountAmount;
  final String cancellationReason;
  final String userNotes;
  final String adminNotes;
  final String updatedAt;
  final String vehicleNumber;
  final bool isKmBased;
  final double distanceKm;
  final double actualDistance;
  final String tripStartedAt;
  final String tripCompletedAt;
  final List<String> driverReturnOption;
  final bool isUserRated;
  final bool isDriverRated;
  final bool isDriverToDriver;
  final String bookingType;
  final String sourceDriverId;

  const TripEntity({
    required this.id,
    this.bookingId = '',
    this.userId = '',
    this.driverId = '',
    this.bookingMode = 'scheduled',
    this.serviceType = 'local',
    this.tripType = 'round_trip',
    this.scheduledStartTime = '',
    this.durationHours = 0,
    this.durationDays = 0,
    this.returnDate = '',
    this.packageNote = '',
    required this.pickupAddress,
    this.pickupLat = 0.0,
    this.pickupLng = 0.0,
    required this.dropAddress,
    this.dropLat = 0.0,
    this.dropLng = 0.0,
    this.stopovers = const [],
    this.vehicleType = 'sedan',
    this.transmission = 'manual',
    this.vehicleOwnership = 'user_vehicle',
    this.numberOfPassengers = 1,
    this.baseAmount = 0.0,
    this.driverFee = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.paymentMethod = 'online',
    this.paymentStatus = 'pending',
    this.bookingStatus = 'driver_assigned',
    this.startOtp = '',
    this.createdAt = '',
    this.customerFirstName = '',
    this.customerLastName = '',
    this.customerPhone = '',
    this.customerEmail = '',
    this.customerAddress = '',
    this.custId = '',
    this.extraKmAmount = 0.0,
    this.driverAllowance = 0.0,
    this.platformFee = 0.0,
    this.discountAmount = 0.0,
    this.cancellationReason = '',
    this.userNotes = '',
    this.adminNotes = '',
    this.updatedAt = '',
    this.vehicleNumber = '',
    this.isKmBased = false,
    this.distanceKm = 0.0,
    this.actualDistance = 0.0,
    this.tripStartedAt = '',
    this.tripCompletedAt = '',
    this.driverReturnOption = const [],
    this.isUserRated = false,
    this.isDriverRated = false,
    this.isDriverToDriver = false,
    this.bookingType = 'user',
    this.sourceDriverId = '',
  });

  // ================= Backwards Compatibility Getters =================

  /// Trip fare amount
  double get fare => totalAmount > 0 ? totalAmount : baseAmount;

  /// Formatted scheduled or creation date string
  String get date {
    final rawDate = scheduledStartTime.isNotEmpty ? scheduledStartTime : createdAt;
    if (rawDate.isEmpty) return 'Recent';
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} $month ${dt.year}, $hour:$minute $period';
    } catch (_) {
      return rawDate;
    }
  }

  /// Formatted creation date
  String get formattedCreatedAt {
    if (createdAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} $month ${dt.year}, $hour:$minute $period';
    } catch (_) {
      return createdAt;
    }
  }

  /// Formatted last updated date
  String get formattedUpdatedAt {
    if (updatedAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(updatedAt).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} $month ${dt.year}, $hour:$minute $period';
    } catch (_) {
      return updatedAt;
    }
  }

  /// Full customer display name
  String get customerName {
    final name = '$customerFirstName $customerLastName'.trim();
    if (name.isNotEmpty) return name;
    return isDriverToDriver ? 'Driver Partner' : 'Customer';
  }

  /// Pickup address alias
  String get pickupLocation => pickupAddress;

  /// Drop address alias
  String get destination => dropAddress;

  /// High-level filter status string: 'Upcoming', 'Completed', 'Cancelled', or other
  String get status {
    final s = bookingStatus.toLowerCase();
    if (s == 'driver_assigned' ||
        s == 'assigned' ||
        s == 'accepted' ||
        s == 'reached' ||
        s == 'driver_arrived' ||
        s == 'started' ||
        s == 'in_progress' ||
        s == 'trip_started') {
      return 'Upcoming';
    }
    if (s == 'completed' || s == 'trip_completed') {
      return 'Completed';
    }
    if (s == 'cancelled' || s == 'canceled') {
      return 'Cancelled';
    }
    return 'Upcoming';
  }

  // ================= Rich Display Getters =================

  /// Formatted total fare with currency symbol
  String get formattedTotalFare {
    if (fare <= 0) return '₹0';
    if (fare == fare.roundToDouble()) {
      return '₹${fare.toInt()}';
    }
    return '₹${fare.toStringAsFixed(1)}';
  }

  /// Formatted actual distance in km
  String get formattedActualDistance =>
      actualDistance > 0 ? '${actualDistance.toStringAsFixed(1)} km' : '';

  /// Formatted trip completed time
  String get formattedCompletedAt {
    if (tripCompletedAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(tripCompletedAt).toLocal();
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute $period';
    } catch (_) {
      return tripCompletedAt;
    }
  }

  /// Formatted trip started time
  String get formattedStartedAt {
    if (tripStartedAt.isEmpty) return '';
    try {
      final dt = DateTime.parse(tripStartedAt).toLocal();
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute $period';
    } catch (_) {
      return tripStartedAt;
    }
  }

  /// Formatted duration between tripStartedAt and tripCompletedAt
  String get formattedCompletedDuration {
    if (tripStartedAt.isNotEmpty && tripCompletedAt.isNotEmpty) {
      try {
        final start = DateTime.parse(tripStartedAt);
        final end = DateTime.parse(tripCompletedAt);
        final diff = end.difference(start);
        final mins = diff.inMinutes;
        if (mins < 60) {
          return '$mins min${mins == 1 ? '' : 's'}';
        }
        final hours = mins ~/ 60;
        final remMins = mins % 60;
        return '${hours}h ${remMins}m';
      } catch (_) {}
    }
    if (durationDays > 0) {
      return '$durationDays ${durationDays == 1 ? 'day' : 'days'}';
    }
    return durationHours > 0 ? '$durationHours hrs' : '';
  }

  /// Formatted duration display string (e.g. "2 Days Duration" or "5 Hours Duration")
  String get displayDuration {
    if (durationDays > 0) {
      return '$durationDays ${durationDays == 1 ? 'Day' : 'Days'} Duration';
    }
    if (durationHours > 0) {
      return '$durationHours Hours Duration';
    }
    return '';
  }

  /// Formatted duration badge text (e.g. "2 DAYS" or "5 HOURS")
  String get durationBadgeText {
    if (durationDays > 0) {
      return '$durationDays ${durationDays == 1 ? 'DAY' : 'DAYS'}';
    }
    if (durationHours > 0) {
      return '$durationHours ${durationHours == 1 ? 'HOUR' : 'HOURS'}';
    }
    return '';
  }

  /// Formatted return date string
  String get formattedReturnDate {
    if (returnDate.isEmpty) return '';
    try {
      final dt = DateTime.parse(returnDate).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} $month ${dt.year}, $hour:$minute $period';
    } catch (_) {
      return returnDate;
    }
  }

  /// Whether this trip is outstation round trip
  bool get isOutstationRoundTrip {
    final s = serviceType.toLowerCase();
    final t = tripType.toLowerCase();
    return s.contains('outstation') && t.contains('round');
  }

  /// Formatted driver fee/earnings with currency symbol
  String get formattedDriverFee => '₹${driverFee.toStringAsFixed(0)}';

  /// Displays driverFee when available, otherwise falls back to total fare (e.g. D2D where driverFee is null)
  String get formattedTripEarning =>
      driverFee > 0 ? formattedDriverFee : formattedTotalFare;

  /// True if the driver has already reached / arrived at pickup
  bool get isDriverArrived =>
      bookingStatus.toLowerCase() == 'driver_arrived' ||
      bookingStatus.toLowerCase() == 'reached';

  /// True if the trip has started / is in progress
  bool get isTripStarted =>
      bookingStatus.toLowerCase() == 'trip_started' ||
      bookingStatus.toLowerCase() == 'started' ||
      bookingStatus.toLowerCase() == 'in_progress';

  /// True if the trip is completed
  bool get isTripCompleted =>
      bookingStatus.toLowerCase() == 'completed' ||
      bookingStatus.toLowerCase() == 'trip_completed';

  /// Human-friendly status badge label
  String get statusBadgeLabel {
    switch (bookingStatus.toLowerCase()) {
      case 'driver_assigned':
        return 'Driver Assigned';
      case 'driver_arrived':
      case 'reached':
        return 'Reached';
      case 'started':
      case 'in_progress':
      case 'trip_started':
        return 'Trip In Progress';
      case 'completed':
      case 'trip_completed':
        return 'Completed';
      case 'cancelled':
      case 'canceled':
        return 'Cancelled';
      default:
        return bookingStatus.replaceAll('_', ' ').toUpperCase();
    }
  }

  /// LatLng coordinate for pickup location
  LatLng get pickupCoord => LatLng(
        pickupLat != 0.0 ? pickupLat : 28.6139,
        pickupLng != 0.0 ? pickupLng : 77.2090,
      );

  /// LatLng coordinate for drop location
  LatLng get dropCoord => LatLng(
        dropLat != 0.0 ? dropLat : 28.6239,
        dropLng != 0.0 ? dropLng : 77.2190,
      );

  /// Converts this trip entity directly into an AcceptedRideEntity for navigation
  AcceptedRideEntity toAcceptedRideEntity() {
    return AcceptedRideEntity(
      bookingId: bookingId.isNotEmpty ? bookingId : id,
      bookingStatus: bookingStatus,
      scheduledStartTime: scheduledStartTime,
      pickupAddress: pickupAddress,
      pickupLat: pickupLat,
      pickupLng: pickupLng,
      dropAddress: dropAddress,
      dropLat: dropLat,
      dropLng: dropLng,
      totalAmount: totalAmount,
      message: 'Active trip loaded',
    );
  }

  TripEntity copyWith({
    String? id,
    String? bookingId,
    String? userId,
    String? driverId,
    String? bookingMode,
    String? serviceType,
    String? tripType,
    String? scheduledStartTime,
    int? durationHours,
    int? durationDays,
    String? returnDate,
    String? packageNote,
    String? pickupAddress,
    double? pickupLat,
    double? pickupLng,
    String? dropAddress,
    double? dropLat,
    double? dropLng,
    List<TripStopoverEntity>? stopovers,
    String? vehicleType,
    String? transmission,
    String? vehicleOwnership,
    int? numberOfPassengers,
    double? baseAmount,
    double? driverFee,
    double? taxAmount,
    double? totalAmount,
    String? paymentMethod,
    String? paymentStatus,
    String? bookingStatus,
    String? startOtp,
    String? createdAt,
    String? customerFirstName,
    String? customerLastName,
    String? customerPhone,
    String? customerEmail,
    String? customerAddress,
    String? custId,
    double? extraKmAmount,
    double? driverAllowance,
    double? platformFee,
    double? discountAmount,
    String? cancellationReason,
    String? userNotes,
    String? adminNotes,
    String? updatedAt,
    String? vehicleNumber,
    bool? isKmBased,
    double? distanceKm,
    double? actualDistance,
    String? tripStartedAt,
    String? tripCompletedAt,
    List<String>? driverReturnOption,
    bool? isUserRated,
    bool? isDriverRated,
    bool? isDriverToDriver,
    String? bookingType,
    String? sourceDriverId,
  }) {
    return TripEntity(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      userId: userId ?? this.userId,
      driverId: driverId ?? this.driverId,
      bookingMode: bookingMode ?? this.bookingMode,
      serviceType: serviceType ?? this.serviceType,
      tripType: tripType ?? this.tripType,
      scheduledStartTime: scheduledStartTime ?? this.scheduledStartTime,
      durationHours: durationHours ?? this.durationHours,
      durationDays: durationDays ?? this.durationDays,
      returnDate: returnDate ?? this.returnDate,
      packageNote: packageNote ?? this.packageNote,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      dropAddress: dropAddress ?? this.dropAddress,
      dropLat: dropLat ?? this.dropLat,
      dropLng: dropLng ?? this.dropLng,
      stopovers: stopovers ?? this.stopovers,
      vehicleType: vehicleType ?? this.vehicleType,
      transmission: transmission ?? this.transmission,
      vehicleOwnership: vehicleOwnership ?? this.vehicleOwnership,
      numberOfPassengers: numberOfPassengers ?? this.numberOfPassengers,
      baseAmount: baseAmount ?? this.baseAmount,
      driverFee: driverFee ?? this.driverFee,
      taxAmount: taxAmount ?? this.taxAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      startOtp: startOtp ?? this.startOtp,
      createdAt: createdAt ?? this.createdAt,
      customerFirstName: customerFirstName ?? this.customerFirstName,
      customerLastName: customerLastName ?? this.customerLastName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerAddress: customerAddress ?? this.customerAddress,
      custId: custId ?? this.custId,
      extraKmAmount: extraKmAmount ?? this.extraKmAmount,
      driverAllowance: driverAllowance ?? this.driverAllowance,
      platformFee: platformFee ?? this.platformFee,
      discountAmount: discountAmount ?? this.discountAmount,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      userNotes: userNotes ?? this.userNotes,
      adminNotes: adminNotes ?? this.adminNotes,
      updatedAt: updatedAt ?? this.updatedAt,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      isKmBased: isKmBased ?? this.isKmBased,
      distanceKm: distanceKm ?? this.distanceKm,
      actualDistance: actualDistance ?? this.actualDistance,
      tripStartedAt: tripStartedAt ?? this.tripStartedAt,
      tripCompletedAt: tripCompletedAt ?? this.tripCompletedAt,
      driverReturnOption: driverReturnOption ?? this.driverReturnOption,
      isUserRated: isUserRated ?? this.isUserRated,
      isDriverRated: isDriverRated ?? this.isDriverRated,
      isDriverToDriver: isDriverToDriver ?? this.isDriverToDriver,
      bookingType: bookingType ?? this.bookingType,
      sourceDriverId: sourceDriverId ?? this.sourceDriverId,
    );
  }

  // ================= Factory JSON Deserialization =================

  factory TripEntity.fromJson(Map<String, dynamic> json) {
    double toD(dynamic v) {
      if (v is num) return v.toDouble();
      return double.tryParse('$v') ?? 0.0;
    }

    int toI(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('$v') ?? 0;
    }

    String toS(dynamic v) => v?.toString() ?? '';

    // Pickup location parsing
    final pickup = json['pickupLocation'] ?? json['pickup'] ?? const {};
    final pickupMap = pickup is Map ? pickup : const {};
    final pAddress = toS(pickupMap['address'] ?? json['pickupAddress']);

    double pLat = 0.0;
    double pLng = 0.0;
    final pLoc = pickupMap['location'];
    if (pLoc is Map && pLoc['coordinates'] is List) {
      final coords = pLoc['coordinates'] as List;
      if (coords.length >= 2) {
        // GeoJSON Point: [longitude, latitude]
        pLng = toD(coords[0]);
        pLat = toD(coords[1]);
      }
    } else {
      pLat = toD(pickupMap['lat'] ?? pickupMap['latitude']);
      pLng = toD(pickupMap['lng'] ?? pickupMap['longitude']);
    }

    // Drop location parsing
    final drop = json['dropLocation'] ?? json['drop'] ?? const {};
    final dropMap = drop is Map ? drop : const {};
    final dAddress = toS(dropMap['address'] ?? json['dropAddress']);

    double dLat = 0.0;
    double dLng = 0.0;
    final dLoc = dropMap['location'];
    if (dLoc is Map && dLoc['coordinates'] is List) {
      final coords = dLoc['coordinates'] as List;
      if (coords.length >= 2) {
        // GeoJSON Point: [longitude, latitude]
        dLng = toD(coords[0]);
        dLat = toD(coords[1]);
      }
    } else {
      dLat = toD(dropMap['lat'] ?? dropMap['latitude']);
      dLng = toD(dropMap['lng'] ?? dropMap['longitude']);
    }

    // User details parsing
    final user = json['userDetails'] ?? const {};
    final userMap = user is Map ? user : const {};

    // Driver return option parsing
    List<String> returnOptions = [];
    final rawRetOpt = json['driverReturnOption'] ??
        json['returnOptions'] ??
        json['driver_return_option'] ??
        json['returnVehicle'];
    if (rawRetOpt is List) {
      returnOptions = rawRetOpt.map((e) => e.toString()).toList();
    } else if (rawRetOpt is String && rawRetOpt.trim().isNotEmpty) {
      returnOptions = [rawRetOpt.trim()];
    }

    final String packageNote = toS(json['packageNote']);
    if (packageNote.isNotEmpty && !returnOptions.contains(packageNote)) {
      returnOptions.add(packageNote);
    }

    final rawIsD2D = json['isDriverToDriver'];
    final bType = toS(json['bookingType']).toLowerCase();
    final bId = toS(json['bookingId']).toUpperCase();
    final bool isD2D = (rawIsD2D == true || rawIsD2D == 'true' || rawIsD2D == 1) ||
        bType == 'driver' ||
        bType == 'driver_to_driver' ||
        bType == 'd2d' ||
        bId.startsWith('D2D');

    final String sourceDriverId = toS(json['sourceDriverId']);

    // Stopovers parsing
    final List<TripStopoverEntity> stopoversList = [];
    final rawStopovers = json['stopovers'];
    if (rawStopovers is List) {
      for (final item in rawStopovers) {
        if (item is Map) {
          final parsed = TripStopoverEntity.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.address.isNotEmpty) {
            stopoversList.add(parsed);
          }
        }
      }
    }

    return TripEntity(
      id: toS(json['_id'] ?? json['id'] ?? json['bookingId']),
      bookingId: toS(json['bookingId']),
      userId: toS(json['userId']),
      driverId: toS(json['driverId']),
      bookingMode: toS(json['bookingMode'] ?? 'scheduled'),
      serviceType: toS(json['serviceType'] ?? 'local'),
      tripType: toS(json['tripType'] ?? 'round_trip'),
      scheduledStartTime: toS(json['scheduledStartTime']),
      durationHours: toI(json['durationHours']),
      durationDays: toI(json['durationDays']),
      returnDate: toS(json['returnDate']),
      packageNote: packageNote,
      pickupAddress: pAddress.isNotEmpty ? pAddress : 'Pickup Location',
      pickupLat: pLat,
      pickupLng: pLng,
      dropAddress: dAddress.isNotEmpty ? dAddress : 'Drop Location',
      dropLat: dLat,
      dropLng: dLng,
      stopovers: stopoversList,
      vehicleType: toS(json['vehicleType'] ?? 'sedan'),
      transmission: toS(json['transmission'] ?? 'manual'),
      vehicleOwnership: toS(json['vehicleOwnership'] ?? 'user_vehicle'),
      numberOfPassengers: toI(json['numberOfPassengers'] ?? 1),
      baseAmount: toD(json['baseAmount']),
      driverFee: toD(json['driverFee']),
      taxAmount: toD(json['taxAmount']),
      totalAmount: toD(json['totalAmount']),
      paymentMethod: toS(json['paymentMethod'] ?? 'online'),
      paymentStatus: toS(json['paymentStatus'] ?? 'pending'),
      bookingStatus: toS(json['bookingStatus'] ?? 'driver_assigned'),
      startOtp: toS(json['startOtp']),
      createdAt: toS(json['createdAt']),
      customerFirstName: toS(userMap['firstName']),
      customerLastName: toS(userMap['lastName']),
      customerPhone: toS(userMap['phone']),
      customerEmail: toS(userMap['email']),
      customerAddress: toS(userMap['address']),
      custId: toS(userMap['custId']),
      extraKmAmount: toD(json['extraKmAmount']),
      driverAllowance: toD(json['driverAllowance']),
      platformFee: toD(json['platformFee']),
      discountAmount: toD(json['discountAmount']),
      cancellationReason: toS(json['cancellationReason']),
      userNotes: toS(json['userNotes']),
      adminNotes: toS(json['adminNotes']),
      updatedAt: toS(json['updatedAt']),
      vehicleNumber: toS(json['vehicleNumber']),
      isKmBased: json['isKmBased'] == true,
      distanceKm: toD(json['distanceKm']),
      actualDistance: toD(json['actualDistance']),
      tripStartedAt: toS(json['tripStartedAt']),
      tripCompletedAt: toS(json['tripCompletedAt']),
      driverReturnOption: returnOptions,
      isUserRated: json['isUserRated'] == true,
      isDriverRated: json['isDriverRated'] == true,
      isDriverToDriver: isD2D,
      bookingType: bType.isNotEmpty ? bType : (isD2D ? 'driver' : 'user'),
      sourceDriverId: sourceDriverId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookingId,
        userId,
        driverId,
        bookingMode,
        serviceType,
        tripType,
        scheduledStartTime,
        durationHours,
        durationDays,
        returnDate,
        packageNote,
        pickupAddress,
        pickupLat,
        pickupLng,
        dropAddress,
        dropLat,
        dropLng,
        stopovers,
        vehicleType,
        transmission,
        vehicleOwnership,
        numberOfPassengers,
        baseAmount,
        driverFee,
        taxAmount,
        totalAmount,
        paymentMethod,
        paymentStatus,
        bookingStatus,
        startOtp,
        createdAt,
        customerFirstName,
        customerLastName,
        customerPhone,
        customerEmail,
        customerAddress,
        custId,
        extraKmAmount,
        driverAllowance,
        platformFee,
        discountAmount,
        cancellationReason,
        userNotes,
        adminNotes,
        updatedAt,
        vehicleNumber,
        isKmBased,
        distanceKm,
        actualDistance,
        tripStartedAt,
        tripCompletedAt,
        driverReturnOption,
        isUserRated,
        isDriverRated,
        isDriverToDriver,
        bookingType,
        sourceDriverId,
      ];
}
