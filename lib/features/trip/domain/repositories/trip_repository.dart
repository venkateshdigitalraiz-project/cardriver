import '../entities/check_radius_result.dart';
import '../entities/trip_entity.dart';
import '../entities/trip_status_update_result.dart';

abstract class TripRepository {
  /// Fetches driver bookings from GET /api/driver/bookings
  Future<List<TripEntity>> getDriverBookings({
    String? token,
    String? bookingStatus,
  });

  /// Fetches single booking details from GET /api/driver/bookings/{bookingId}
  Future<TripEntity> getDriverBookingDetails({
    required String bookingId,
    String? token,
  });

  /// Updates booking trip status via POST /api/driver/bookings/trip-status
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

  /// Checks driver radius via POST /api/driver/bookings/check-radius
  Future<CheckRadiusResult?> checkRadius({
    required String bookingId,
    required double latitude,
    required double longitude,
    String? token,
  });

  /// Confirms booking payment via POST /api/driver/bookings/confirm-payment
  Future<({bool success, String message})> confirmBookingPayment({
    required String bookingId,
    String paymentMethod = 'cash',
    String? qrCodeId,
    String? token,
  });

  /// Submits a booking complaint/support ticket via POST /api/driver/support
  Future<String> submitSupportTicket({
    required String category,
    required String subject,
    required String message,
    String? bookingId,
    required String priority,
    String? token,
  });
}

