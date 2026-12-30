import 'package:equatable/equatable.dart';
import '../repositories/subscription_repository.dart';

class VerifySubscriptionPaymentParams extends Equatable {
  final String planId;
  final String razorpayOrderId;
  final String razorpayPaymentId;
  final String razorpaySignature;
  final String? token;

  const VerifySubscriptionPaymentParams({
    required this.planId,
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.razorpaySignature,
    this.token,
  });

  @override
  List<Object?> get props => [
        planId,
        razorpayOrderId,
        razorpayPaymentId,
        razorpaySignature,
        token,
      ];
}

class VerifySubscriptionPaymentUseCase {
  final SubscriptionRepository repository;

  VerifySubscriptionPaymentUseCase(this.repository);

  Future<Map<String, dynamic>> call(
    VerifySubscriptionPaymentParams params,
  ) async {
    return await repository.verifySubscriptionPayment(
      planId: params.planId,
      razorpayOrderId: params.razorpayOrderId,
      razorpayPaymentId: params.razorpayPaymentId,
      razorpaySignature: params.razorpaySignature,
      token: params.token,
    );
  }
}
