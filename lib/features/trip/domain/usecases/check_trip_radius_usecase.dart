import 'package:equatable/equatable.dart';
import '../entities/check_radius_result.dart';
import '../repositories/trip_repository.dart';

class CheckTripRadiusUseCase {
  final TripRepository repository;

  CheckTripRadiusUseCase(this.repository);

  Future<CheckRadiusResult?> call(CheckTripRadiusParams params) async {
    return await repository.checkRadius(
      bookingId: params.bookingId,
      latitude: params.latitude,
      longitude: params.longitude,
      token: params.token,
    );
  }
}

class CheckTripRadiusParams extends Equatable {
  final String bookingId;
  final double latitude;
  final double longitude;
  final String? token;

  const CheckTripRadiusParams({
    required this.bookingId,
    required this.latitude,
    required this.longitude,
    this.token,
  });

  @override
  List<Object?> get props => [bookingId, latitude, longitude, token];
}
