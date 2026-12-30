import '../entities/subscription_activation_entity.dart';
import '../entities/subscription_plan_entity.dart';

abstract class SubscriptionRepository {
  Future<List<SubscriptionPlanEntity>> getSubscriptionPlans({String? token});

  Future<SubscriptionActivationEntity> activateSubscription({
    required String planId,
    required String paymentMethod,
    String? token,
  });

  Future<Map<String, dynamic>> verifySubscriptionPayment({
    required String planId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? token,
  });
}
