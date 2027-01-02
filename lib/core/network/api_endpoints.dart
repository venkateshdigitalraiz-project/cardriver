import '../cache/common_charges_cache.dart';

class ApiEndpoints {
  // Main Application Server
  // current Live Host  http://194.238.19.189:2200
  // current Test Host  http://192.168.0.161:3000
  static const String _host = 'https://drivonix.co.in';
  // static const String _host = 'http://192.168.0.161:3000';
  // static const String _host = 'http://192.168.0.116:3000';
  static const String baseUrl = '$_host/api';

  // Dynamic Google Maps / Places API Key from GET /api/common/charges
  static const String _fallbackGoogleApiKey =
      'AIzaSyDvjufL6vVnwEuCwfwOigSjZXBHL6VbFJc';
  static String get googleApiKey {
    final dynamicKey =
        CommonChargesCache.instance.currentCharges?.googleMapKey.trim() ?? '';
    return dynamicKey.isNotEmpty ? dynamicKey : _fallbackGoogleApiKey;
  }

  // Socket.IO server root (no /api prefix)
  static const String socketUrl = _host;

  // Login & Driver Settings Server (Only for login screen intro banners & assets)
  static const String serverBaseUrl = _host;
  static const String driverSettings = '$baseUrl/driver/settings';
  static const String shareLink =
      'https://play.google.com/store/apps/details?id=com.drivonix.driver';
  static String referralShareLink(String code) => code.isNotEmpty
      ? '$shareLink&referrer=${Uri.encodeComponent(code)}'
      : shareLink;

  // Driver Authentication
  static const String driverLogin = '$baseUrl/driver/login';
  static const String driverVerifyOtp = '$baseUrl/driver/verify-otp';
  static const String driverRegister = '$baseUrl/driver/register';

  // Driver Rides & Bookings
  static const String driverAvailableRides = '$baseUrl/driver/available-rides';
  static String driverAcceptRide(String rideId) =>
      '$driverAvailableRides/$rideId/accept';
  static String driverRejectRide(String rideId) =>
      '$driverAvailableRides/$rideId/reject';
  static String userDriverBookingCancel(String bookingId) =>
      '$baseUrl/user/driver-booking/$bookingId';
  static const String driverBookings = '$baseUrl/driver/bookings';
  static String driverBookingDetails(String bookingId) =>
      '$driverBookings/$bookingId';
  static const String driverTripStatus = '$driverBookings/trip-status';
  static const String driverConfirmPayment = '$driverBookings/confirm-payment';
  static const String driverCheckRadius = '$driverBookings/check-radius';
  static const String driverDtoDBookings = '$baseUrl/driver/d-to-d-bookings';
  static const String verifyDtoDBookingPayment =
      '$driverDtoDBookings/verify-payment';

  // Driver Subscriptions
  static const String driverSubscriptionPlans =
      '$baseUrl/driver/subscription-plans';
  static const String driverSubscription = '$baseUrl/driver/subscription';
  static const String verifyDriverSubscriptionPayment =
      '$driverSubscription/verify-payment';

  // Driver Profile
  static const String driverProfile = '$baseUrl/driver/profile';
  static const String driverDutyStatus = '$baseUrl/driver/duty-status';
  static const String driverWallet = '$baseUrl/driver/wallet';
  static const String driverWalletWithdraw = '$driverWallet/withdraw';
  static const String driverWalletRecharge = '$driverWallet/recharge';

  // Driver Jobs
  static const String driverJobs = '$baseUrl/driver/jobs';
  static String driverAcceptJob(String jobId) => '$driverJobs/$jobId/accept';
  static String driverRejectJob(String jobId) => '$driverJobs/$jobId/reject';

  // Driver Support & Tickets
  static const String driverSupport = '$baseUrl/driver/support';
  static const String driverTickets = '$baseUrl/driver/support';
  static const String driverSupportMessages = '$driverSupport/messages';

  // Common Charges
  static const String commonCharges = '$baseUrl/common/charges';
  static const String charges = '$baseUrl/common/charges';

  /// Helper to convert relative server paths (like /uploads/xyz.jpg) to full URLs
  static String resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return '$serverBaseUrl$cleanPath';
  }
}
