import 'package:equatable/equatable.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/home_repository.dart';

class CancelExpiredBookingParams extends Equatable {
  final String rideId;
  final String token;
  final String reason;

  const CancelExpiredBookingParams({
    required this.rideId,
    required this.token,
    this.reason = 'Auto cancllled',
  });

  @override
  List<Object?> get props => [rideId, token, reason];
}

class CancelExpiredBookingUseCase
    implements UseCase<void, CancelExpiredBookingParams> {
  final HomeRepository repository;

  CancelExpiredBookingUseCase(this.repository);

  @override
  Future<void> call(CancelExpiredBookingParams params) async {
    await repository.cancelExpiredBooking(
      rideId: params.rideId,
      token: params.token,
      reason: params.reason,
    );
  }
}
