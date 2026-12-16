import 'package:equatable/equatable.dart';
import '../entities/trip_status_update_result.dart';
import '../repositories/trip_repository.dart';

class UpdateTripStatusUseCase {
  final TripRepository repository;

  UpdateTripStatusUseCase(this.repository);

  Future<TripStatusUpdateResult> call(UpdateTripStatusParams params) async {
    return await repository.updateTripStatus(
      bookingId: params.bookingId,
      action: params.action,
      otp: params.otp,
      actualDistance: params.actualDistance,
      latitude: params.latitude,
      longitude: params.longitude,
      selfiePath: params.selfiePath,
      token: params.token,
    );
  }
}

class UpdateTripStatusParams extends Equatable {
  final String bookingId;
  final String action;
  final String? otp;
  final double? actualDistance;
  final double? latitude;
  final double? longitude;
  final String? selfiePath;
  final String? token;

  const UpdateTripStatusParams({
    required this.bookingId,
    required this.action,
    this.otp,
    this.actualDistance,
    this.latitude,
    this.longitude,
    this.selfiePath,
    this.token,
  });

  @override
  List<Object?> get props => [
    bookingId,
    action,
    otp,
    actualDistance,
    latitude,
    longitude,
    selfiePath,
    token,
  ];
}
