import '../../data/models/d_to_d_booking_model.dart';
import '../entities/accepted_ride_entity.dart';
import '../entities/available_ride_entity.dart';
import '../entities/common_charges_entity.dart';
import '../entities/d_to_d_booking_entity.dart';
import '../entities/rejected_ride_entity.dart';

abstract class HomeRepository {
  Future<List<AvailableRideEntity>> getAvailableRides({String? token});
  Stream<List<AvailableRideEntity>> monitorAvailableRides({
    String? token,
    Duration interval = const Duration(seconds: 4),
  });
  Future<AcceptedRideEntity> acceptRide({
    required String rideId,
    required String token,
  });
  Future<RejectedRideEntity> rejectRide({
    required String rideId,
    required String token,
    String? reason,
  });
  Future<void> cancelExpiredBooking({
    required String rideId,
    required String token,
    String reason = 'Auto cancllled',
  });
  Future<DtoDBookingEntity> createDtoDBooking({
    required DtoDBookingRequestModel request,
    String? token,
  });
  Future<Map<String, dynamic>> verifyDtoDBookingPayment({
    required String bookingId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? token,
  });
  Future<List<CommonChargesEntity>> getCommonCharges({
    String? token,
    bool forceRefresh = false,
  });
  Future<bool> updateDutyStatus({required bool isOnline, String? token});
}
