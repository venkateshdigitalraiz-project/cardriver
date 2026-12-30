import '../repositories/home_repository.dart';

class VerifyDtoDBookingPaymentUseCase {
  final HomeRepository repository;

  VerifyDtoDBookingPaymentUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String bookingId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? token,
  }) async {
    return await repository.verifyDtoDBookingPayment(
      bookingId: bookingId,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
      token: token,
    );
  }
}
