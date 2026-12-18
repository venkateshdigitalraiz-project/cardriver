import 'package:equatable/equatable.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_repository.dart';

class ConfirmBookingPaymentParams extends Equatable {
  final String bookingId;
  final String paymentMethod;
  final String? qrCodeId;
  final String? token;

  const ConfirmBookingPaymentParams({
    required this.bookingId,
    this.paymentMethod = 'cash',
    this.qrCodeId,
    this.token,
  });

  @override
  List<Object?> get props => [bookingId, paymentMethod, qrCodeId, token];
}

class ConfirmBookingPaymentUseCase
    implements
        UseCase<({bool success, String message}), ConfirmBookingPaymentParams> {
  final TripRepository repository;

  ConfirmBookingPaymentUseCase(this.repository);

  @override
  Future<({bool success, String message})> call(
    ConfirmBookingPaymentParams params,
  ) async {
    return await repository.confirmBookingPayment(
      bookingId: params.bookingId,
      paymentMethod: params.paymentMethod,
      qrCodeId: params.qrCodeId,
      token: params.token,
    );
  }
}
