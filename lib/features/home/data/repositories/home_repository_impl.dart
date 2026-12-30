import 'dart:async';
import '../../../../core/cache/common_charges_cache.dart';
import '../../domain/entities/accepted_ride_entity.dart';
import '../../domain/entities/available_ride_entity.dart';
import '../../domain/entities/common_charges_entity.dart';
import '../../domain/entities/d_to_d_booking_entity.dart';
import '../../domain/entities/rejected_ride_entity.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';
import '../models/d_to_d_booking_model.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remoteDataSource;
  Future<List<AvailableRideEntity>>? _inFlightRequest;

  HomeRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<AvailableRideEntity>> getAvailableRides({String? token}) async {
    // If a request is already in progress, reuse the same future to prevent duplicate hits
    if (_inFlightRequest != null) {
      return await _inFlightRequest!;
    }

    _inFlightRequest = remoteDataSource.getAvailableRides(token: token);
    try {
      final rides = await _inFlightRequest!;
      return rides;
    } finally {
      _inFlightRequest = null;
    }
  }

  @override
  Future<AcceptedRideEntity> acceptRide({
    required String rideId,
    required String token,
  }) async {
    return await remoteDataSource.acceptRide(
      rideId: rideId,
      token: token,
    );
  }

  @override
  Future<RejectedRideEntity> rejectRide({
    required String rideId,
    required String token,
    String? reason,
  }) async {
    return await remoteDataSource.rejectRide(
      rideId: rideId,
      token: token,
      reason: reason,
    );
  }

  @override
  Future<void> cancelExpiredBooking({
    required String rideId,
    required String token,
    String reason = 'Auto cancllled',
  }) async {
    await remoteDataSource.cancelExpiredBooking(
      rideId: rideId,
      token: token,
      reason: reason,
    );
  }

  @override
  Future<DtoDBookingEntity> createDtoDBooking({
    required DtoDBookingRequestModel request,
    String? token,
  }) async {
    return await remoteDataSource.createDtoDBooking(
      request: request,
      token: token,
    );
  }

  @override
  Future<Map<String, dynamic>> verifyDtoDBookingPayment({
    required String bookingId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? token,
  }) async {
    return await remoteDataSource.verifyDtoDBookingPayment(
      bookingId: bookingId,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
      token: token,
    );
  }

  @override
  Stream<List<AvailableRideEntity>> monitorAvailableRides({
    String? token,
    Duration interval = const Duration(seconds: 4),
  }) async* {
    // Fetch once when monitoring starts — do not repeatedly poll in an infinite loop
    try {
      final rides = await getAvailableRides(token: token);
      yield rides;
    } catch (_) {
      yield <AvailableRideEntity>[];
    }
  }

  @override
  Future<List<CommonChargesEntity>> getCommonCharges({
    String? token,
    bool forceRefresh = false,
  }) async {
    final cache = CommonChargesCache.instance;
    if (!forceRefresh && cache.hasData) {
      return cache.charges!;
    }
    if (!forceRefresh && cache.inFlight != null) {
      return await cache.inFlight!;
    }
    final future = remoteDataSource.getCommonCharges(token: token);
    cache.inFlight = future;
    try {
      final charges = await future;
      if (charges.isNotEmpty) {
        cache.setCharges(charges);
      }
      return charges;
    } finally {
      cache.inFlight = null;
    }
  }

  @override
  Future<bool> updateDutyStatus({required bool isOnline, String? token}) async {
    return await remoteDataSource.updateDutyStatus(
      isOnline: isOnline,
      token: token,
    );
  }
}
