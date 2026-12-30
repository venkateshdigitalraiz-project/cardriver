import 'package:equatable/equatable.dart';
import '../../../profile/domain/entities/driver_active_subscription_entity.dart';
import '../../domain/entities/subscription_activation_entity.dart';
import '../../domain/entities/subscription_plan_entity.dart';

class SubscriptionState extends Equatable {
  final bool isLoading;
  final bool isRefreshing;
  final List<SubscriptionPlanEntity> plans;
  final String? selectedPlanId;
  final String? currentPlanId;
  final String? errorMessage;
  final bool isActivating;
  final SubscriptionActivationEntity? activationResult;
  final String? activationErrorMessage;
  final bool hasSubscription;
  final DriverActiveSubscriptionEntity? activeSubscription;
  final bool isProfileVerified;
  final bool isVerifyingPayment;
  final bool paymentVerified;
  final String? paymentVerifyError;
  final Map<String, dynamic>? paymentVerifyResponse;

  const SubscriptionState({
    this.isLoading = false,
    this.isRefreshing = false,
    this.plans = const [],
    this.selectedPlanId,
    this.currentPlanId,
    this.errorMessage,
    this.isActivating = false,
    this.activationResult,
    this.activationErrorMessage,
    this.hasSubscription = false,
    this.activeSubscription,
    this.isProfileVerified = false,
    this.isVerifyingPayment = false,
    this.paymentVerified = false,
    this.paymentVerifyError,
    this.paymentVerifyResponse,
  });

  /// Returns the currently selected plan object, or the first plan if available
  SubscriptionPlanEntity? get selectedPlan {
    if (plans.isEmpty) return null;
    return plans.firstWhere(
      (p) => p.id == selectedPlanId,
      orElse: () => plans.first,
    );
  }

  /// Checks if any plans were loaded
  bool get hasPlans => plans.isNotEmpty;

  SubscriptionState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    List<SubscriptionPlanEntity>? plans,
    String? selectedPlanId,
    String? currentPlanId,
    String? errorMessage,
    bool clearError = false,
    bool? isActivating,
    bool clearIsActivating = false,
    SubscriptionActivationEntity? activationResult,
    bool clearActivationResult = false,
    String? activationErrorMessage,
    bool clearActivationError = false,
    bool? hasSubscription,
    DriverActiveSubscriptionEntity? activeSubscription,
    bool clearActiveSubscription = false,
    bool? isProfileVerified,
    bool? isVerifyingPayment,
    bool? paymentVerified,
    String? paymentVerifyError,
    bool clearPaymentVerifyError = false,
    Map<String, dynamic>? paymentVerifyResponse,
    bool clearPaymentVerifyResponse = false,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      plans: plans ?? this.plans,
      selectedPlanId: selectedPlanId ?? this.selectedPlanId,
      currentPlanId: currentPlanId ?? this.currentPlanId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isActivating:
          clearIsActivating ? false : (isActivating ?? this.isActivating),
      activationResult: clearActivationResult
          ? null
          : (activationResult ?? this.activationResult),
      activationErrorMessage: clearActivationError
          ? null
          : (activationErrorMessage ?? this.activationErrorMessage),
      hasSubscription: hasSubscription ?? this.hasSubscription,
      activeSubscription: clearActiveSubscription
          ? null
          : (activeSubscription ?? this.activeSubscription),
      isProfileVerified: isProfileVerified ?? this.isProfileVerified,
      isVerifyingPayment: isVerifyingPayment ?? this.isVerifyingPayment,
      paymentVerified: paymentVerified ?? this.paymentVerified,
      paymentVerifyError: clearPaymentVerifyError
          ? null
          : (paymentVerifyError ?? this.paymentVerifyError),
      paymentVerifyResponse: clearPaymentVerifyResponse
          ? null
          : (paymentVerifyResponse ?? this.paymentVerifyResponse),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isRefreshing,
        plans,
        selectedPlanId,
        currentPlanId,
        errorMessage,
        isActivating,
        activationResult,
        activationErrorMessage,
        hasSubscription,
        activeSubscription,
        isProfileVerified,
        isVerifyingPayment,
        paymentVerified,
        paymentVerifyError,
        paymentVerifyResponse,
      ];
}
