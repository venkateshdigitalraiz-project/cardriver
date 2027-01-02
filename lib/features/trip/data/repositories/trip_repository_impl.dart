import '../../domain/entities/check_radius_result.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/entities/trip_status_update_result.dart';
import '../../domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_data_source.dart';

class TripRepositoryImpl implements TripRepository {
  final TripRemoteDataSource remoteDataSource;

  TripRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<TripEntity>> getDriverBookings({
    String? token,
    String? bookingStatus,
  }) async {
    return await remoteDataSource.getDriverBookings(
      token: token,
      bookingStatus: bookingStatus,
    );
  }

  @override
  Future<TripEntity> getDriverBookingDetails({
    required String bookingId,
    String? token,
  }) async {
    return await remoteDataSource.getDriverBookingDetails(
      bookingId: bookingId,
      token: token,
    );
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
    return await remoteDataSource.updateTripStatus(
      bookingId: bookingId,
      action: action,
      otp: otp,
      actualDistance: actualDistance,
      latitude: latitude,
      longitude: longitude,
      selfiePath: selfiePath,
      token: token,
    );
  }

  @override
  Future<CheckRadiusResult?> checkRadius({
    required String bookingId,
    required double latitude,
    required double longitude,
    String? token,
  }) async {
    return await remoteDataSource.checkRadius(
      bookingId: bookingId,
      latitude: latitude,
      longitude: longitude,
      token: token,
    );
  }

  @override
  Future<({bool success, String message})> confirmBookingPayment({
    required String bookingId,
    String paymentMethod = 'cash',
    String? qrCodeId,
    String? token,
  }) async {
    return await remoteDataSource.confirmBookingPayment(
      bookingId: bookingId,
      paymentMethod: paymentMethod,
      qrCodeId: qrCodeId,
      token: token,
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
    return await remoteDataSource.submitSupportTicket(
      category: category,
      subject: subject,
      message: message,
      bookingId: bookingId,
      priority: priority,
      token: token,
    );
  }
}
