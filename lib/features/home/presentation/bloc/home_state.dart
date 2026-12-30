import 'package:equatable/equatable.dart';
import '../../../../core/cache/common_charges_cache.dart';
import '../../domain/entities/accepted_ride_entity.dart';
import '../../domain/entities/available_ride_entity.dart';
import '../../domain/entities/common_charges_entity.dart';
import '../../domain/entities/d_to_d_booking_entity.dart';
import '../../domain/entities/rejected_ride_entity.dart';

class HomeState extends Equatable {
  final bool isOnline;
  final bool isLoadingRides;
  final List<AvailableRideEntity> availableRides;
  final AvailableRideEntity? newRideAlert;
  final String? errorMessage;
  final double todaysEarnings;
  final int todaysTrips;
  final double rating;
  final String? acceptingRideId;
  final AcceptedRideEntity? acceptedRide;
  final String? decliningRideId;
  final RejectedRideEntity? rejectedRide;

  // D-to-D Booking fields
  final bool isSubmittingDtoDBooking;
  final DtoDBookingEntity? dtoDBookingSuccess;
  final String? dtoDBookingError;
  final bool isVerifyingDtoDPayment;
  final bool dtoDPaymentVerified;
  final String? dtoDPaymentVerifyError;
  final Map<String, dynamic>? dtoDPaymentVerifyResponse;

  // Common Charges fields
  final bool isLoadingCommonCharges;
  final List<CommonChargesEntity> commonChargesList;
  final String? commonChargesError;

  // Subscription & verification status fields
  final bool isCheckingSubscription;
  final bool hasActiveSubscription;
  final bool isVerified;
  final bool isTogglingDutyStatus;
  final String avatarUrl;

  const HomeState({
    this.isOnline = false,
    this.isLoadingRides = false,
    this.availableRides = const [],
    this.newRideAlert,
    this.errorMessage,
    this.todaysEarnings = 0.0,
    this.todaysTrips = 0,
    this.rating = 0.0,
    this.acceptingRideId,
    this.acceptedRide,
    this.decliningRideId,
    this.rejectedRide,
    this.isSubmittingDtoDBooking = false,
    this.dtoDBookingSuccess,
    this.dtoDBookingError,
    this.isVerifyingDtoDPayment = false,
    this.dtoDPaymentVerified = false,
    this.dtoDPaymentVerifyError,
    this.dtoDPaymentVerifyResponse,
    this.isLoadingCommonCharges = false,
    this.commonChargesList = const [],
    this.commonChargesError,
    this.isCheckingSubscription = true,
    this.hasActiveSubscription = false,
    this.isVerified = false,
    this.isTogglingDutyStatus = false,
    this.avatarUrl = '',
  });

  /// Convenience getters for UI compatibility
  bool get hasRideRequest => availableRides.isNotEmpty;
  List<String> get activeRequestIds => availableRides.map((r) => r.id).toList();
  bool get isAcceptingRide => acceptingRideId != null;
  bool get isDecliningRide => decliningRideId != null;
  CommonChargesEntity? get currentCharges => commonChargesList.isNotEmpty
      ? commonChargesList.first
      : CommonChargesCache.instance.currentCharges;

  HomeState copyWith({
    bool? isOnline,
    bool? isLoadingRides,
    List<AvailableRideEntity>? availableRides,
    AvailableRideEntity? newRideAlert,
    bool clearNewRideAlert = false,
    String? errorMessage,
    bool clearError = false,
    double? todaysEarnings,
    int? todaysTrips,
    double? rating,
    String? acceptingRideId,
    bool clearAcceptingRideId = false,
    AcceptedRideEntity? acceptedRide,
    bool clearAcceptedRide = false,
    String? decliningRideId,
    bool clearDecliningRideId = false,
    RejectedRideEntity? rejectedRide,
    bool clearRejectedRide = false,
    bool? isSubmittingDtoDBooking,
    DtoDBookingEntity? dtoDBookingSuccess,
    bool clearDtoDBookingSuccess = false,
    String? dtoDBookingError,
    bool clearDtoDBookingError = false,
    bool? isVerifyingDtoDPayment,
    bool? dtoDPaymentVerified,
    String? dtoDPaymentVerifyError,
    bool clearDtoDPaymentVerifyError = false,
    Map<String, dynamic>? dtoDPaymentVerifyResponse,
    bool clearDtoDPaymentVerifyResponse = false,
    bool? isLoadingCommonCharges,
    List<CommonChargesEntity>? commonChargesList,
    String? commonChargesError,
    bool clearCommonChargesError = false,
    bool? isCheckingSubscription,
    bool? hasActiveSubscription,
    bool? isVerified,
    bool? isTogglingDutyStatus,
    String? avatarUrl,
  }) {
    return HomeState(
      isOnline: isOnline ?? this.isOnline,
      isLoadingRides: isLoadingRides ?? this.isLoadingRides,
      availableRides: availableRides ?? this.availableRides,
      newRideAlert: clearNewRideAlert
          ? null
          : (newRideAlert ?? this.newRideAlert),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      todaysEarnings: todaysEarnings ?? this.todaysEarnings,
      todaysTrips: todaysTrips ?? this.todaysTrips,
      rating: rating ?? this.rating,
      acceptingRideId: clearAcceptingRideId
          ? null
          : (acceptingRideId ?? this.acceptingRideId),
      acceptedRide: clearAcceptedRide
          ? null
          : (acceptedRide ?? this.acceptedRide),
      decliningRideId: clearDecliningRideId
          ? null
          : (decliningRideId ?? this.decliningRideId),
      rejectedRide: clearRejectedRide
          ? null
          : (rejectedRide ?? this.rejectedRide),
      isSubmittingDtoDBooking:
          isSubmittingDtoDBooking ?? this.isSubmittingDtoDBooking,
      dtoDBookingSuccess: clearDtoDBookingSuccess
          ? null
          : (dtoDBookingSuccess ?? this.dtoDBookingSuccess),
      dtoDBookingError: clearDtoDBookingError
          ? null
          : (dtoDBookingError ?? this.dtoDBookingError),
      isVerifyingDtoDPayment:
          isVerifyingDtoDPayment ?? this.isVerifyingDtoDPayment,
      dtoDPaymentVerified: dtoDPaymentVerified ?? this.dtoDPaymentVerified,
      dtoDPaymentVerifyError: clearDtoDPaymentVerifyError
          ? null
          : (dtoDPaymentVerifyError ?? this.dtoDPaymentVerifyError),
      dtoDPaymentVerifyResponse: clearDtoDPaymentVerifyResponse
          ? null
          : (dtoDPaymentVerifyResponse ?? this.dtoDPaymentVerifyResponse),
      isLoadingCommonCharges:
          isLoadingCommonCharges ?? this.isLoadingCommonCharges,
      commonChargesList: commonChargesList ?? this.commonChargesList,
      commonChargesError: clearCommonChargesError
          ? null
          : (commonChargesError ?? this.commonChargesError),
      isCheckingSubscription:
          isCheckingSubscription ?? this.isCheckingSubscription,
      hasActiveSubscription:
          hasActiveSubscription ?? this.hasActiveSubscription,
      isVerified: isVerified ?? this.isVerified,
      isTogglingDutyStatus: isTogglingDutyStatus ?? this.isTogglingDutyStatus,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  List<Object?> get props => [
    isOnline,
    isLoadingRides,
    availableRides,
    newRideAlert,
    errorMessage,
    todaysEarnings,
    todaysTrips,
    rating,
    acceptingRideId,
    acceptedRide,
    decliningRideId,
    rejectedRide,
    isSubmittingDtoDBooking,
    dtoDBookingSuccess,
    dtoDBookingError,
    isVerifyingDtoDPayment,
    dtoDPaymentVerified,
    dtoDPaymentVerifyError,
    dtoDPaymentVerifyResponse,
    isLoadingCommonCharges,
    commonChargesList,
    commonChargesError,
    isCheckingSubscription,
    hasActiveSubscription,
    isVerified,
    isTogglingDutyStatus,
    avatarUrl,
  ];
}
