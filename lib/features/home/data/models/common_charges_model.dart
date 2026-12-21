import '../../domain/entities/common_charges_entity.dart';

/// Data model representing Common Charges from the backend API.
class CommonChargesModel extends CommonChargesEntity {
  const CommonChargesModel({
    required super.id,
    super.local,
    super.outstation,
    super.valetParking,
    super.permanentJobs,
    super.chargesLimits,
    super.cancellationPolicy,
    super.paymentConfig,
    super.googleMapKey,
    super.createdAt,
    super.updatedAt,
    super.version,
  });

  factory CommonChargesModel.fromJson(Map<String, dynamic> json) {
    final valetJson =
        json['valletparking'] ?? json['valetParking'] ?? json['valetparking'];
    final limitsJson = json['chargesLimits'];
    final policyJson = json['cancellationPolicy'];
    final paymentJson = json['paymentConfig'];

    return CommonChargesModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      local: json['local'] is Map
          ? LocalChargesModel.fromJson(
              Map<String, dynamic>.from(json['local'] as Map),
            )
          : null,
      outstation: json['outstation'] is Map
          ? OutstationChargesModel.fromJson(
              Map<String, dynamic>.from(json['outstation'] as Map),
            )
          : null,
      valetParking: valetJson is Map
          ? ValetParkingChargesModel.fromJson(
              Map<String, dynamic>.from(valetJson),
            )
          : null,
      permanentJobs: json['permanentJobs'] is List
          ? (json['permanentJobs'] as List)
              .whereType<Map>()
              .map(
                (e) => PermanentJobChargeModel.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      chargesLimits: limitsJson is Map
          ? ChargesLimitsModel.fromJson(Map<String, dynamic>.from(limitsJson))
          : null,
      cancellationPolicy: policyJson is Map
          ? CancellationPolicyModel.fromJson(
              Map<String, dynamic>.from(policyJson),
            )
          : null,
      paymentConfig: paymentJson is Map
          ? PaymentConfigModel.fromJson(Map<String, dynamic>.from(paymentJson))
          : null,
      googleMapKey: json['googleMapKey']?.toString() ?? '',
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      version: _parseNullableInt(json['__v']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      if (local != null && local is LocalChargesModel)
        'local': (local as LocalChargesModel).toJson(),
      if (outstation != null && outstation is OutstationChargesModel)
        'outstation': (outstation as OutstationChargesModel).toJson(),
      if (valetParking != null && valetParking is ValetParkingChargesModel)
        'valletparking': (valetParking as ValetParkingChargesModel).toJson(),
      if (permanentJobs.isNotEmpty)
        'permanentJobs': permanentJobs
            .whereType<PermanentJobChargeModel>()
            .map((e) => e.toJson())
            .toList(),
      if (googleMapKey.isNotEmpty) 'googleMapKey': googleMapKey,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (version != null) '__v': version,
    };
  }
}

class LocalChargesModel extends LocalChargesEntity {
  const LocalChargesModel({super.oneWay, super.roundTrip});

  factory LocalChargesModel.fromJson(Map<String, dynamic> json) {
    return LocalChargesModel(
      oneWay: json['one_way'] is Map
          ? LocalTripChargesModel.fromJson(
              Map<String, dynamic>.from(json['one_way'] as Map),
            )
          : null,
      roundTrip: json['round_trip'] is Map
          ? LocalTripChargesModel.fromJson(
              Map<String, dynamic>.from(json['round_trip'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (oneWay != null && oneWay is LocalTripChargesModel)
        'one_way': (oneWay as LocalTripChargesModel).toJson(),
      if (roundTrip != null && roundTrip is LocalTripChargesModel)
        'round_trip': (roundTrip as LocalTripChargesModel).toJson(),
    };
  }
}

class LocalTripChargesModel extends LocalTripChargesEntity {
  const LocalTripChargesModel({
    super.morningHours,
    super.nightHours,
    super.returnVehicles,
  });

  factory LocalTripChargesModel.fromJson(Map<String, dynamic> json) {
    return LocalTripChargesModel(
      morningHours: json['morningHours'] is Map
          ? HoursChargeModel.fromJson(
              Map<String, dynamic>.from(json['morningHours'] as Map),
            )
          : null,
      nightHours: json['nightHours'] is Map
          ? HoursChargeModel.fromJson(
              Map<String, dynamic>.from(json['nightHours'] as Map),
            )
          : null,
      returnVehicles: _parseStringList(json['returnVehicles']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (morningHours != null && morningHours is HoursChargeModel)
        'morningHours': (morningHours as HoursChargeModel).toJson(),
      if (nightHours != null && nightHours is HoursChargeModel)
        'nightHours': (nightHours as HoursChargeModel).toJson(),
      'returnVehicles': returnVehicles,
    };
  }
}

class HoursChargeModel extends HoursChargeEntity {
  const HoursChargeModel({
    required super.hours,
    required super.timeRange,
    required super.customerPrice,
    required super.driverPrice,
    super.driverPayoutPercentage,
    super.chargeType,
    super.distanceLimit,
    super.perSecondChargeEnabled,
    super.perSecondCharge,
  });

  factory HoursChargeModel.fromJson(Map<String, dynamic> json) {
    return HoursChargeModel(
      hours: _parseInt(json['hours']),
      timeRange: json['timeRange']?.toString() ?? '',
      customerPrice: _parseDouble(json['customerPrice'] ?? json['customerprice']),
      driverPrice: _parseDouble(json['driverPrice'] ?? json['driverprice']),
      driverPayoutPercentage: _parseDouble(json['driverPayoutPercentage']),
      chargeType: json['chargeType']?.toString(),
      distanceLimit: _parseDouble(json['distanceLimit']),
      perSecondChargeEnabled: json['perSecondChargeEnabled'] == true,
      perSecondCharge: _parseDouble(json['perSecondCharge']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hours': hours,
      'timeRange': timeRange,
      'customerPrice': customerPrice,
      'driverPrice': driverPrice,
      'driverPayoutPercentage': driverPayoutPercentage,
      if (chargeType != null) 'chargeType': chargeType,
      'distanceLimit': distanceLimit,
      'perSecondChargeEnabled': perSecondChargeEnabled,
      'perSecondCharge': perSecondCharge,
    };
  }
}

class OutstationChargesModel extends OutstationChargesEntity {
  const OutstationChargesModel({super.oneWay, super.roundTrip});

  factory OutstationChargesModel.fromJson(Map<String, dynamic> json) {
    return OutstationChargesModel(
      oneWay: json['one_way'] is Map
          ? OutstationTripChargesModel.fromJson(
              Map<String, dynamic>.from(json['one_way'] as Map),
            )
          : null,
      roundTrip: json['round_trip'] is Map
          ? OutstationTripChargesModel.fromJson(
              Map<String, dynamic>.from(json['round_trip'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (oneWay != null && oneWay is OutstationTripChargesModel)
        'one_way': (oneWay as OutstationTripChargesModel).toJson(),
      if (roundTrip != null && roundTrip is OutstationTripChargesModel)
        'round_trip': (roundTrip as OutstationTripChargesModel).toJson(),
    };
  }
}

class OutstationTripChargesModel extends OutstationTripChargesEntity {
  const OutstationTripChargesModel({
    required super.day,
    required super.customerPrice,
    required super.driverPrice,
    super.driverPayoutPercentage,
    super.note = '',
    super.discountPercentage,
    super.perSecondChargeEnabled,
    super.perSecondCharge,
    super.morningHours,
    super.nightHours,
    super.returnVehicles,
  });

  factory OutstationTripChargesModel.fromJson(Map<String, dynamic> json) {
    return OutstationTripChargesModel(
      day: _parseInt(json['day']),
      customerPrice: _parseDouble(json['customerPrice'] ?? json['customerprice']),
      driverPrice: _parseDouble(json['driverPrice'] ?? json['driverprice']),
      driverPayoutPercentage: _parseDouble(json['driverPayoutPercentage']),
      note: json['note']?.toString() ?? '',
      discountPercentage: _parseDouble(json['discountPercentage']),
      perSecondChargeEnabled: json['perSecondChargeEnabled'] == true,
      perSecondCharge: _parseDouble(json['perSecondCharge']),
      morningHours: json['morningHours'] is Map
          ? HoursChargeModel.fromJson(
              Map<String, dynamic>.from(json['morningHours'] as Map),
            )
          : null,
      nightHours: json['nightHours'] is Map
          ? HoursChargeModel.fromJson(
              Map<String, dynamic>.from(json['nightHours'] as Map),
            )
          : null,
      returnVehicles: _parseStringList(json['returnVehicles']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'customerPrice': customerPrice,
      'driverPrice': driverPrice,
      'note': note,
      'discountPercentage': discountPercentage,
      'perSecondChargeEnabled': perSecondChargeEnabled,
      'perSecondCharge': perSecondCharge,
      if (morningHours != null && morningHours is HoursChargeModel)
        'morningHours': (morningHours as HoursChargeModel).toJson(),
      if (nightHours != null && nightHours is HoursChargeModel)
        'nightHours': (nightHours as HoursChargeModel).toJson(),
      'returnVehicles': returnVehicles,
    };
  }
}

class ValetParkingChargesModel extends ValetParkingChargesEntity {
  const ValetParkingChargesModel({
    required super.person,
    required super.hours,
    required super.customerPrice,
    required super.driverPrice,
    super.perSecondChargeEnabled,
    super.perSecondCharge,
  });

  factory ValetParkingChargesModel.fromJson(Map<String, dynamic> json) {
    return ValetParkingChargesModel(
      person: _parseInt(json['person']),
      hours: _parseInt(json['hours']),
      customerPrice: _parseDouble(json['customerprice'] ?? json['customerPrice']),
      driverPrice: _parseDouble(json['driverprice'] ?? json['driverPrice']),
      perSecondChargeEnabled: json['perSecondChargeEnabled'] == true,
      perSecondCharge: _parseDouble(json['perSecondCharge']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'person': person,
      'hours': hours,
      'customerprice': customerPrice,
      'driverprice': driverPrice,
      'perSecondChargeEnabled': perSecondChargeEnabled,
      'perSecondCharge': perSecondCharge,
    };
  }
}

class PermanentJobChargeModel extends PermanentJobChargeEntity {
  const PermanentJobChargeModel({
    super.id,
    super.totalHours,
    super.monthlySalary,
    super.status,
    super.createdAt,
  });

  factory PermanentJobChargeModel.fromJson(Map<String, dynamic> json) {
    return PermanentJobChargeModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      totalHours: _parseInt(json['totalHours']),
      monthlySalary: _parseInt(json['monthlySalary']),
      status: json['status']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'totalHours': totalHours,
      'monthlySalary': monthlySalary,
      'status': status,
      'createdAt': createdAt,
    };
  }
}

class ChargesLimitsModel extends ChargesLimitsEntity {
  const ChargesLimitsModel({
    super.id,
    super.userReferConfig,
    super.driverReferConfig,
    super.rejectionConfig,
    super.taxConfig,
    super.jobPostingConfig,
    super.localStationRadiusKm,
  });

  factory ChargesLimitsModel.fromJson(Map<String, dynamic> json) {
    final userRefer = json['userReferConfig'];
    final driverRefer = json['driverReferConfig'];
    final rejection = json['rejectionConfig'];
    final tax = json['taxConfig'];
    final jobPosting = json['jobPostingConfig'];

    return ChargesLimitsModel(
      id: json['_id']?.toString() ?? '',
      userReferConfig: userRefer is Map
          ? UserReferConfigModel.fromJson(Map<String, dynamic>.from(userRefer))
          : const UserReferConfigEntity(),
      driverReferConfig: driverRefer is Map
          ? DriverReferConfigModel.fromJson(
              Map<String, dynamic>.from(driverRefer),
            )
          : const DriverReferConfigEntity(),
      rejectionConfig: rejection is Map
          ? RejectionConfigModel.fromJson(Map<String, dynamic>.from(rejection))
          : const RejectionConfigEntity(),
      taxConfig: tax is Map
          ? TaxConfigModel.fromJson(Map<String, dynamic>.from(tax))
          : const TaxConfigEntity(),
      jobPostingConfig: jobPosting is Map
          ? JobPostingConfigModel.fromJson(
              Map<String, dynamic>.from(jobPosting),
            )
          : const JobPostingConfigEntity(),
      localStationRadiusKm: json['localStationRadiusKm'] != null
          ? _parseDouble(json['localStationRadiusKm'])
          : 30.0,
    );
  }
}

class JobPostingConfigModel extends JobPostingConfigEntity {
  const JobPostingConfigModel({super.postingFee});

  factory JobPostingConfigModel.fromJson(Map<String, dynamic> json) {
    return JobPostingConfigModel(
      postingFee: _parseDouble(json['postingFee']),
    );
  }
}

class UserReferConfigModel extends UserReferConfigEntity {
  const UserReferConfigModel({
    super.referrerReward,
    super.refereeReward,
    super.requiredBookings,
  });

  factory UserReferConfigModel.fromJson(Map<String, dynamic> json) {
    return UserReferConfigModel(
      referrerReward: _parseDouble(json['referrerReward']),
      refereeReward: _parseDouble(json['refereeReward']),
      requiredBookings: _parseInt(json['requiredBookings']),
    );
  }
}

class DriverReferConfigModel extends DriverReferConfigEntity {
  const DriverReferConfigModel({
    super.referrerReward,
    super.refereeReward,
    super.requiredTrips,
  });

  factory DriverReferConfigModel.fromJson(Map<String, dynamic> json) {
    return DriverReferConfigModel(
      referrerReward: _parseDouble(json['referrerReward']),
      refereeReward: _parseDouble(json['refereeReward']),
      requiredTrips: _parseInt(json['requiredTrips']),
    );
  }
}

class RejectionConfigModel extends RejectionConfigEntity {
  const RejectionConfigModel({
    super.rejectionLimit,
    super.deductionPercentage,
  });

  factory RejectionConfigModel.fromJson(Map<String, dynamic> json) {
    return RejectionConfigModel(
      rejectionLimit: _parseInt(json['rejectionLimit']),
      deductionPercentage: _parseDouble(
        json['deductionAmount'] ?? json['deductionPercentage'],
      ),
    );
  }
}

class TaxConfigModel extends TaxConfigEntity {
  const TaxConfigModel({
    super.driverBookingGstEnabled,
    super.driverBookingGstPercentage,
    super.valetParkingGstEnabled,
    super.valetParkingGstPercentage,
  });

  factory TaxConfigModel.fromJson(Map<String, dynamic> json) {
    return TaxConfigModel(
      driverBookingGstEnabled: json['driverBookingGstEnabled'] != false,
      driverBookingGstPercentage: json['driverBookingGstPercentage'] != null
          ? _parseDouble(json['driverBookingGstPercentage'])
          : 5.0,
      valetParkingGstEnabled: json['valetParkingGstEnabled'] != false,
      valetParkingGstPercentage: json['valetParkingGstPercentage'] != null
          ? _parseDouble(json['valetParkingGstPercentage'])
          : 18.0,
    );
  }
}

class CancellationPolicyModel extends CancellationPolicyEntity {
  const CancellationPolicyModel({
    super.id,
    super.customerConfig,
    super.driverConfig,
    super.waitingConfig,
  });

  factory CancellationPolicyModel.fromJson(Map<String, dynamic> json) {
    final customer = json['customerConfig'];
    final driver = json['driverConfig'];
    final waiting = json['waitingConfig'];

    return CancellationPolicyModel(
      id: json['_id']?.toString() ?? '',
      customerConfig: customer is Map
          ? CustomerCancelConfigModel.fromJson(
              Map<String, dynamic>.from(customer),
            )
          : const CustomerCancelConfigEntity(),
      driverConfig: driver is Map
          ? DriverCancelConfigModel.fromJson(Map<String, dynamic>.from(driver))
          : const DriverCancelConfigEntity(),
      waitingConfig: waiting is Map
          ? WaitingConfigModel.fromJson(Map<String, dynamic>.from(waiting))
          : const WaitingConfigEntity(),
    );
  }
}

class CustomerCancelConfigModel extends CustomerCancelConfigEntity {
  const CustomerCancelConfigModel({
    super.freeCancelWindowMinutes,
    super.feeAfterAssigned,
    super.feeAfterArrived,
    super.outstationCancelFee,
    super.driverSharePercent,
    super.maxCancelFeeCap,
  });

  factory CustomerCancelConfigModel.fromJson(Map<String, dynamic> json) {
    return CustomerCancelConfigModel(
      freeCancelWindowMinutes: _parseInt(json['freeCancelWindowMinutes']),
      feeAfterAssigned: _parseDouble(json['feeAfterAssigned']),
      feeAfterArrived: _parseDouble(json['feeAfterArrived']),
      outstationCancelFee: _parseDouble(json['outstationCancelFee']),
      driverSharePercent: _parseDouble(json['driverSharePercent']),
      maxCancelFeeCap: _parseDouble(json['maxCancelFeeCap']),
    );
  }
}

class DriverCancelConfigModel extends DriverCancelConfigEntity {
  const DriverCancelConfigModel({
    super.gracePeriodMinutes,
    super.penaltyAfterAccept,
    super.penaltyAfterArrive,
    super.weeklyFreeCancels,
    super.customerCreditAmount,
  });

  factory DriverCancelConfigModel.fromJson(Map<String, dynamic> json) {
    return DriverCancelConfigModel(
      gracePeriodMinutes: _parseInt(json['gracePeriodMinutes']),
      penaltyAfterAccept: _parseDouble(json['penaltyAfterAccept']),
      penaltyAfterArrive: _parseDouble(json['penaltyAfterArrive']),
      weeklyFreeCancels: _parseInt(json['weeklyFreeCancels']),
      customerCreditAmount: _parseDouble(json['customerCreditAmount']),
    );
  }
}

class WaitingConfigModel extends WaitingConfigEntity {
  const WaitingConfigModel({
    super.freeWaitTimeMinutes,
    super.chargePerMinute,
    super.autoCancelTimeoutMinutes,
  });

  factory WaitingConfigModel.fromJson(Map<String, dynamic> json) {
    return WaitingConfigModel(
      freeWaitTimeMinutes: _parseInt(json['freeWaitTimeMinutes']),
      chargePerMinute: _parseDouble(json['chargePerMinute']),
      autoCancelTimeoutMinutes: _parseInt(json['autoCancelTimeoutMinutes']),
    );
  }
}

class PaymentConfigModel extends PaymentConfigEntity {
  const PaymentConfigModel({
    super.id,
    super.provider,
    super.mode,
    super.keyId,
    super.currency,
    super.isEnabled,
    super.cashfreeAppId,
    super.cashfreeEnabled,
    super.cashfreeMode,
  });

  factory PaymentConfigModel.fromJson(Map<String, dynamic> json) {
    return PaymentConfigModel(
      id: json['_id']?.toString() ?? '',
      provider: json['provider']?.toString() ?? '',
      mode: json['mode']?.toString() ?? '',
      keyId: json['keyId']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'INR',
      isEnabled: json['isEnabled'] == true,
      cashfreeAppId: json['cashfreeAppId']?.toString() ?? '',
      cashfreeEnabled: json['cashfreeEnabled'] == true,
      cashfreeMode: json['cashfreeMode']?.toString() ?? '',
    );
  }
}

// -------------------------------------------------------------
// Parsing Helpers for resilient type safety
// -------------------------------------------------------------

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _parseDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

List<String> _parseStringList(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }
  return const [];
}
