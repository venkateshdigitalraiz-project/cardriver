import 'package:equatable/equatable.dart';

/// Entity representing Common Charges configured in the backend system.
/// Endpoint: GET /api/common/charges
class CommonChargesEntity extends Equatable {
  final String id;
  final LocalChargesEntity? local;
  final OutstationChargesEntity? outstation;
  final ValetParkingChargesEntity? valetParking;
  final List<PermanentJobChargeEntity> permanentJobs;
  final ChargesLimitsEntity? chargesLimits;
  final CancellationPolicyEntity? cancellationPolicy;
  final PaymentConfigEntity? paymentConfig;
  final String googleMapKey;
  final String? createdAt;
  final String? updatedAt;
  final int? version;

  const CommonChargesEntity({
    required this.id,
    this.local,
    this.outstation,
    this.valetParking,
    this.permanentJobs = const [],
    this.chargesLimits,
    this.cancellationPolicy,
    this.paymentConfig,
    this.googleMapKey = '',
    this.createdAt,
    this.updatedAt,
    this.version,
  });

  /// Resolves the configured distanceLimit (km) for Local (one_way & round_trip).
  /// Outstation is unrestricted (returns 0.0 to preserve previous logic).
  double resolveDistanceLimitKm({
    required String serviceType,
    required String tripType,
    int? scheduleHour,
  }) {
    final bool isOutstation = serviceType.toLowerCase().contains('outstation');
    if (isOutstation) return 0.0;

    final bool isOneWay = !tripType.toLowerCase().contains('round');
    final int hour = scheduleHour ?? DateTime.now().hour;

    final trip = isOneWay ? local?.oneWay : local?.roundTrip;
    final morning = trip?.morningHours;
    final night = trip?.nightHours;

    final bool isNight = _isHourInRange(hour, night?.timeRange ?? '') ||
        (!_isHourInRange(hour, morning?.timeRange ?? '') &&
            (hour >= 22 || hour < 6));
    final limit = isNight
        ? (night?.distanceLimit ?? 0.0)
        : (morning?.distanceLimit ?? 0.0);
    if (limit > 0) return limit;
    final radius = chargesLimits?.localStationRadiusKm ?? 0.0;
    return radius > 0 ? radius : 0.0;
  }

  static bool _isHourInRange(int hour, String range) {
    final parts = range.split('-');
    if (parts.length != 2) return false;
    final start = int.tryParse(parts[0].split(':').first.trim());
    final end = int.tryParse(parts[1].split(':').first.trim());
    if (start == null || end == null) return false;
    if (start <= end) {
      return hour >= start && hour < end;
    }
    return hour >= start || hour < end;
  }

  @override
  List<Object?> get props => [
    id,
    local,
    outstation,
    valetParking,
    permanentJobs,
    chargesLimits,
    cancellationPolicy,
    paymentConfig,
    googleMapKey,
    createdAt,
    updatedAt,
    version,
  ];
}

/// Local service charges entity
class LocalChargesEntity extends Equatable {
  final LocalTripChargesEntity? oneWay;
  final LocalTripChargesEntity? roundTrip;

  const LocalChargesEntity({this.oneWay, this.roundTrip});

  @override
  List<Object?> get props => [oneWay, roundTrip];
}

/// Trip charges for Local service (one_way or round_trip)
class LocalTripChargesEntity extends Equatable {
  final HoursChargeEntity? morningHours;
  final HoursChargeEntity? nightHours;
  final List<String> returnVehicles;

  const LocalTripChargesEntity({
    this.morningHours,
    this.nightHours,
    this.returnVehicles = const [],
  });

  @override
  List<Object?> get props => [morningHours, nightHours, returnVehicles];
}

/// Time bracket charges (morningHours, nightHours)
class HoursChargeEntity extends Equatable {
  final int hours;
  final String timeRange;
  final double customerPrice;
  final double driverPrice;
  final double driverPayoutPercentage;
  final String? chargeType;
  final double distanceLimit;
  final bool perSecondChargeEnabled;
  final double perSecondCharge;

  const HoursChargeEntity({
    required this.hours,
    required this.timeRange,
    required this.customerPrice,
    required this.driverPrice,
    this.driverPayoutPercentage = 0.0,
    this.chargeType,
    this.distanceLimit = 0.0,
    this.perSecondChargeEnabled = false,
    this.perSecondCharge = 0.0,
  });

  @override
  List<Object?> get props => [
    hours,
    timeRange,
    customerPrice,
    driverPrice,
    driverPayoutPercentage,
    chargeType,
    distanceLimit,
    perSecondChargeEnabled,
    perSecondCharge,
  ];
}

/// Outstation service charges entity
class OutstationChargesEntity extends Equatable {
  final OutstationTripChargesEntity? oneWay;
  final OutstationTripChargesEntity? roundTrip;

  const OutstationChargesEntity({this.oneWay, this.roundTrip});

  @override
  List<Object?> get props => [oneWay, roundTrip];
}

/// Trip charges for Outstation service (one_way or round_trip)
class OutstationTripChargesEntity extends Equatable {
  final int day;
  final double customerPrice;
  final double driverPrice;
  final double driverPayoutPercentage;
  final String note;
  final double discountPercentage;
  final bool perSecondChargeEnabled;
  final double perSecondCharge;
  final HoursChargeEntity? morningHours;
  final HoursChargeEntity? nightHours;
  final List<String> returnVehicles;

  const OutstationTripChargesEntity({
    required this.day,
    required this.customerPrice,
    required this.driverPrice,
    this.driverPayoutPercentage = 0.0,
    this.note = '',
    this.discountPercentage = 0.0,
    this.perSecondChargeEnabled = false,
    this.perSecondCharge = 0.0,
    this.morningHours,
    this.nightHours,
    this.returnVehicles = const [],
  });

  @override
  List<Object?> get props => [
    day,
    customerPrice,
    driverPrice,
    driverPayoutPercentage,
    note,
    discountPercentage,
    perSecondChargeEnabled,
    perSecondCharge,
    morningHours,
    nightHours,
    returnVehicles,
  ];
}

/// Valet parking service charges entity
class ValetParkingChargesEntity extends Equatable {
  final int person;
  final int hours;
  final double customerPrice;
  final double driverPrice;
  final bool perSecondChargeEnabled;
  final double perSecondCharge;

  const ValetParkingChargesEntity({
    required this.person,
    required this.hours,
    required this.customerPrice,
    required this.driverPrice,
    this.perSecondChargeEnabled = false,
    this.perSecondCharge = 0.0,
  });

  @override
  List<Object?> get props => [
    person,
    hours,
    customerPrice,
    driverPrice,
    perSecondChargeEnabled,
    perSecondCharge,
  ];
}

class PermanentJobChargeEntity extends Equatable {
  final String id;
  final int totalHours;
  final int monthlySalary;
  final String status;
  final String createdAt;

  const PermanentJobChargeEntity({
    this.id = '',
    this.totalHours = 0,
    this.monthlySalary = 0,
    this.status = '',
    this.createdAt = '',
  });

  @override
  List<Object?> get props => [id, totalHours, monthlySalary, status, createdAt];
}

class ChargesLimitsEntity extends Equatable {
  final String id;
  final UserReferConfigEntity userReferConfig;
  final DriverReferConfigEntity driverReferConfig;
  final RejectionConfigEntity rejectionConfig;
  final TaxConfigEntity taxConfig;
  final JobPostingConfigEntity jobPostingConfig;
  final double localStationRadiusKm;

  const ChargesLimitsEntity({
    this.id = '',
    this.userReferConfig = const UserReferConfigEntity(),
    this.driverReferConfig = const DriverReferConfigEntity(),
    this.rejectionConfig = const RejectionConfigEntity(),
    this.taxConfig = const TaxConfigEntity(),
    this.jobPostingConfig = const JobPostingConfigEntity(),
    this.localStationRadiusKm = 30.0,
  });

  @override
  List<Object?> get props => [
    id,
    userReferConfig,
    driverReferConfig,
    rejectionConfig,
    taxConfig,
    jobPostingConfig,
    localStationRadiusKm,
  ];
}

class JobPostingConfigEntity extends Equatable {
  final double postingFee;

  const JobPostingConfigEntity({this.postingFee = 0.0});

  @override
  List<Object?> get props => [postingFee];
}

class UserReferConfigEntity extends Equatable {
  final double referrerReward;
  final double refereeReward;
  final int requiredBookings;

  const UserReferConfigEntity({
    this.referrerReward = 0.0,
    this.refereeReward = 0.0,
    this.requiredBookings = 1,
  });

  @override
  List<Object?> get props => [referrerReward, refereeReward, requiredBookings];
}

class DriverReferConfigEntity extends Equatable {
  final double referrerReward;
  final double refereeReward;
  final int requiredTrips;

  const DriverReferConfigEntity({
    this.referrerReward = 0.0,
    this.refereeReward = 0.0,
    this.requiredTrips = 1,
  });

  @override
  List<Object?> get props => [referrerReward, refereeReward, requiredTrips];
}

class RejectionConfigEntity extends Equatable {
  final int rejectionLimit;
  final double deductionPercentage;

  const RejectionConfigEntity({
    this.rejectionLimit = 0,
    this.deductionPercentage = 0.0,
  });

  @override
  List<Object?> get props => [rejectionLimit, deductionPercentage];
}

class TaxConfigEntity extends Equatable {
  final bool driverBookingGstEnabled;
  final double driverBookingGstPercentage;
  final bool valetParkingGstEnabled;
  final double valetParkingGstPercentage;

  const TaxConfigEntity({
    this.driverBookingGstEnabled = true,
    this.driverBookingGstPercentage = 5.0,
    this.valetParkingGstEnabled = true,
    this.valetParkingGstPercentage = 18.0,
  });

  @override
  List<Object?> get props => [
    driverBookingGstEnabled,
    driverBookingGstPercentage,
    valetParkingGstEnabled,
    valetParkingGstPercentage,
  ];
}

class CancellationPolicyEntity extends Equatable {
  final String id;
  final CustomerCancelConfigEntity customerConfig;
  final DriverCancelConfigEntity driverConfig;
  final WaitingConfigEntity waitingConfig;

  const CancellationPolicyEntity({
    this.id = '',
    this.customerConfig = const CustomerCancelConfigEntity(),
    this.driverConfig = const DriverCancelConfigEntity(),
    this.waitingConfig = const WaitingConfigEntity(),
  });

  @override
  List<Object?> get props => [id, customerConfig, driverConfig, waitingConfig];
}

class CustomerCancelConfigEntity extends Equatable {
  final int freeCancelWindowMinutes;
  final double feeAfterAssigned;
  final double feeAfterArrived;
  final double outstationCancelFee;
  final double driverSharePercent;
  final double maxCancelFeeCap;

  const CustomerCancelConfigEntity({
    this.freeCancelWindowMinutes = 0,
    this.feeAfterAssigned = 0.0,
    this.feeAfterArrived = 0.0,
    this.outstationCancelFee = 0.0,
    this.driverSharePercent = 0.0,
    this.maxCancelFeeCap = 0.0,
  });

  @override
  List<Object?> get props => [
    freeCancelWindowMinutes,
    feeAfterAssigned,
    feeAfterArrived,
    outstationCancelFee,
    driverSharePercent,
    maxCancelFeeCap,
  ];
}

class DriverCancelConfigEntity extends Equatable {
  final int gracePeriodMinutes;
  final double penaltyAfterAccept;
  final double penaltyAfterArrive;
  final int weeklyFreeCancels;
  final double customerCreditAmount;

  const DriverCancelConfigEntity({
    this.gracePeriodMinutes = 0,
    this.penaltyAfterAccept = 0.0,
    this.penaltyAfterArrive = 0.0,
    this.weeklyFreeCancels = 0,
    this.customerCreditAmount = 0.0,
  });

  @override
  List<Object?> get props => [
    gracePeriodMinutes,
    penaltyAfterAccept,
    penaltyAfterArrive,
    weeklyFreeCancels,
    customerCreditAmount,
  ];
}

class WaitingConfigEntity extends Equatable {
  final int freeWaitTimeMinutes;
  final double chargePerMinute;
  final int autoCancelTimeoutMinutes;

  const WaitingConfigEntity({
    this.freeWaitTimeMinutes = 0,
    this.chargePerMinute = 0.0,
    this.autoCancelTimeoutMinutes = 0,
  });

  @override
  List<Object?> get props => [
    freeWaitTimeMinutes,
    chargePerMinute,
    autoCancelTimeoutMinutes,
  ];
}

class PaymentConfigEntity extends Equatable {
  final String id;
  final String provider;
  final String mode;
  final String keyId;
  final String currency;
  final bool isEnabled;
  final String cashfreeAppId;
  final bool cashfreeEnabled;
  final String cashfreeMode;

  const PaymentConfigEntity({
    this.id = '',
    this.provider = '',
    this.mode = '',
    this.keyId = '',
    this.currency = 'INR',
    this.isEnabled = false,
    this.cashfreeAppId = '',
    this.cashfreeEnabled = false,
    this.cashfreeMode = '',
  });

  @override
  List<Object?> get props => [
    id,
    provider,
    mode,
    keyId,
    currency,
    isEnabled,
    cashfreeAppId,
    cashfreeEnabled,
    cashfreeMode,
  ];
}
