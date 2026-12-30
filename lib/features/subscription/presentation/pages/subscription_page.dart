import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/cache/common_charges_cache.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../injection_container.dart';
import '../../../home/presentation/bloc/payment/booking_payment_bloc.dart';
import '../../../home/presentation/bloc/payment/booking_payment_event.dart';
import '../../../home/presentation/bloc/payment/booking_payment_state.dart';
import '../../../profile/domain/entities/driver_active_subscription_entity.dart';
import '../../domain/entities/subscription_activation_entity.dart';
import '../../domain/entities/subscription_plan_entity.dart';
import '../bloc/subscription_bloc.dart';
import '../bloc/subscription_event.dart';
import '../bloc/subscription_state.dart';

class SubscriptionPage extends StatelessWidget {
  final String? driverToken;
  final bool? hasSubscription;

  const SubscriptionPage({super.key, this.driverToken, this.hasSubscription});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              InjectionContainer.createSubscriptionBloc(
                driverToken: driverToken,
                initialHasSubscription: hasSubscription ?? false,
              )..add(
                LoadSubscriptionPlansEvent(
                  token: driverToken,
                  hasSubscription: hasSubscription,
                ),
              ),
        ),
        BlocProvider(create: (_) => BookingPaymentBloc()),
      ],
      child: _SubscriptionScaffold(driverToken: driverToken),
    );
  }
}

class _SubscriptionScaffold extends StatefulWidget {
  final String? driverToken;

  const _SubscriptionScaffold({this.driverToken});

  @override
  State<_SubscriptionScaffold> createState() => _SubscriptionScaffoldState();
}

class _SubscriptionScaffoldState extends State<_SubscriptionScaffold> {
  SubscriptionPlanEntity? _pendingPlan;
  String? _pendingPaymentMethod;
  bool _awaitingRazorpayPayment = false;
  String? _pendingOrderId;
  SubscriptionActivationEntity? _pendingActivationResult;
  String? _lastSucceededPaymentId;
  String? _lastOrderId;
  String? _lastSignature;
  String? _lastActivatedPlanId;
  String? _lastActivatedMethod;

  String? get driverToken => widget.driverToken;

  void _showVerifySubscriptionPaymentRetryDialog(
    BuildContext context, {
    required String errorMessage,
    required String planId,
    required String orderId,
    required String paymentId,
    required String signature,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Payment Verification Failed',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Razorpay payment succeeded, but verifying it with the server failed:\n\n$errorMessage',
              style: const TextStyle(fontSize: 13.5, height: 1.4),
            ),
            if (paymentId.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Payment ID: $paymentId',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _pendingPlan = null;
              _pendingPaymentMethod = null;
              _awaitingRazorpayPayment = false;
              _pendingOrderId = null;
              _pendingActivationResult = null;
              _lastSucceededPaymentId = null;
              _lastOrderId = null;
              _lastSignature = null;
              _lastActivatedPlanId = null;
              _lastActivatedMethod = null;
              context.read<SubscriptionBloc>().add(
                ClearSubscriptionActivationEvent(),
              );
              context.read<SubscriptionBloc>().add(
                ResetSubscriptionPaymentVerificationEvent(),
              );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<SubscriptionBloc>().add(
                VerifySubscriptionPaymentEvent(
                  planId: planId,
                  razorpayOrderId: orderId,
                  razorpayPaymentId: paymentId,
                  razorpaySignature: signature,
                  token: driverToken,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry Verification'),
          ),
        ],
      ),
    );
  }

  void _showActivationErrorAfterPaymentDialog(
    BuildContext context, {
    required String errorMessage,
    required String paymentId,
    required String planId,
    required String paymentMethod,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Activation Failed',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Razorpay payment was successful, but activating your pass failed:\n\n$errorMessage',
              style: const TextStyle(fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Payment ID: $paymentId',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<SubscriptionBloc>().add(
                ActivateSubscriptionEvent(
                  planId: planId,
                  paymentMethod: paymentMethod,
                  token: driverToken,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry Activation'),
          ),
        ],
      ),
    );
  }

  void _handleConfirmPlan(
    BuildContext context,
    SubscriptionPlanEntity plan,
    String selectedMethod,
  ) {
    final paymentConfig =
        CommonChargesCache.instance.currentCharges?.paymentConfig;
    if (plan.price > 0) {
      if (paymentConfig == null ||
          !paymentConfig.isEnabled ||
          paymentConfig.provider.toLowerCase() != 'razorpay' ||
          paymentConfig.keyId.trim().isEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Razorpay is not configured on this server (/api/common/charges).',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      _pendingPlan = plan;
      _pendingPaymentMethod = selectedMethod;
      _awaitingRazorpayPayment = true;
      _pendingOrderId = null;
      _pendingActivationResult = null;
      _lastSucceededPaymentId = null;
      _lastOrderId = null;
      _lastSignature = null;
      _lastActivatedPlanId = plan.id;
      _lastActivatedMethod = selectedMethod;
    } else {
      _awaitingRazorpayPayment = false;
    }

    context.read<SubscriptionBloc>().add(
      ActivateSubscriptionEvent(
        planId: plan.id,
        paymentMethod: selectedMethod,
        token: driverToken,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 18,
          ),
          onPressed: () => context.safePop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Subscription Plans',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              '0% Commission • Keep 100% Earnings',
              style: TextStyle(
                color: AppColors.hint,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Subscription History',
            icon: const Icon(
              Icons.history_rounded,
              color: Color(0xFF021B45),
              size: 22,
            ),
            onPressed: () {
              context.push(
                AppRoutes.subscriptionHistory,
                extra: driverToken,
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: BlocListener<BookingPaymentBloc, BookingPaymentState>(
        listener: (context, paymentState) {
          if (paymentState.status == BookingPaymentStatus.success) {
            final plan = _pendingPlan;
            final planId = plan?.id ?? _lastActivatedPlanId ?? '';
            final paymentId = paymentState.paymentId ?? '';
            final orderId = (paymentState.orderId?.trim().isNotEmpty ?? false)
                ? paymentState.orderId!.trim()
                : (_pendingOrderId ?? '');
            final signature = paymentState.signature ?? '';

            _lastSucceededPaymentId = paymentId;
            _lastOrderId = orderId;
            _lastSignature = signature;
            _lastActivatedPlanId = planId;

            context.read<BookingPaymentBloc>().add(
              const ResetBookingPaymentEvent(),
            );

            context.read<SubscriptionBloc>().add(
              VerifySubscriptionPaymentEvent(
                planId: planId,
                razorpayOrderId: orderId,
                razorpayPaymentId: paymentId,
                razorpaySignature: signature,
                token: driverToken,
              ),
            );
          } else if (paymentState.status == BookingPaymentStatus.failure) {
            _pendingPlan = null;
            _pendingPaymentMethod = null;
            _awaitingRazorpayPayment = false;
            _pendingOrderId = null;
            _pendingActivationResult = null;
            _lastSucceededPaymentId = null;
            _lastOrderId = null;
            _lastSignature = null;
            context.read<SubscriptionBloc>().add(
              ClearSubscriptionActivationEvent(),
            );
            context.read<SubscriptionBloc>().add(
              ResetSubscriptionPaymentVerificationEvent(),
            );
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  paymentState.errorMessage ??
                      'Payment failed or was cancelled. Please try again.',
                ),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
            context.read<BookingPaymentBloc>().add(
              const ResetBookingPaymentEvent(),
            );
          }
        },
        child: BlocConsumer<SubscriptionBloc, SubscriptionState>(
        listenWhen: (previous, current) =>
            previous.paymentVerified != current.paymentVerified ||
            (current.paymentVerifyError != null &&
                previous.paymentVerifyError != current.paymentVerifyError) ||
            (current.errorMessage != null &&
                previous.errorMessage != current.errorMessage) ||
            (current.activationErrorMessage != null &&
                previous.activationErrorMessage !=
                    current.activationErrorMessage) ||
            (current.activationResult != null &&
                previous.activationResult != current.activationResult),
        listener: (context, state) {
          if (state.paymentVerified) {
            final verifyResp = state.paymentVerifyResponse;
            final bool alreadyPaid = verifyResp?['alreadyPaid'] == true;
            final String? serverMsg = verifyResp?['message']?.toString();
            final activationRes =
                _pendingActivationResult ?? state.activationResult;

            _pendingPlan = null;
            _pendingPaymentMethod = null;
            _awaitingRazorpayPayment = false;
            _pendingOrderId = null;
            _pendingActivationResult = null;
            _lastSucceededPaymentId = null;
            _lastOrderId = null;
            _lastSignature = null;
            _lastActivatedPlanId = null;
            _lastActivatedMethod = null;

            context.read<SubscriptionBloc>().add(
              ResetSubscriptionPaymentVerificationEvent(),
            );

            if (alreadyPaid) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    (serverMsg != null && serverMsg.trim().isNotEmpty)
                        ? serverMsg
                        : 'Payment is already verified',
                  ),
                  backgroundColor: AppColors.secondary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }

            if (activationRes != null) {
              _showActivationSuccessDialog(
                context,
                activationRes,
                driverToken: driverToken,
              );
            }
            return;
          }

          if (state.paymentVerifyError != null &&
              state.paymentVerifyError!.isNotEmpty) {
            _showVerifySubscriptionPaymentRetryDialog(
              context,
              errorMessage: state.paymentVerifyError!,
              planId: _lastActivatedPlanId ?? _pendingPlan?.id ?? '',
              orderId: _lastOrderId ?? _pendingOrderId ?? '',
              paymentId: _lastSucceededPaymentId ?? '',
              signature: _lastSignature ?? '',
            );
            return;
          }

          if (state.errorMessage != null && state.plans.isNotEmpty) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          if (state.activationErrorMessage != null) {
            _awaitingRazorpayPayment = false;
            if (_lastSucceededPaymentId != null &&
                _lastSucceededPaymentId!.isNotEmpty &&
                _lastActivatedPlanId != null) {
              _showActivationErrorAfterPaymentDialog(
                context,
                errorMessage: state.activationErrorMessage!,
                paymentId: _lastSucceededPaymentId!,
                planId: _lastActivatedPlanId!,
                paymentMethod: _lastActivatedMethod ?? 'UPI',
              );
            } else {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(state.activationErrorMessage!)),
                    ],
                  ),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 4),
                ),
              );
            }
          }
          if (state.activationResult != null) {
            if (_awaitingRazorpayPayment &&
                _pendingPlan != null &&
                _pendingPlan!.price > 0) {
              final plan = _pendingPlan!;
              final paymentConfig =
                  CommonChargesCache.instance.currentCharges?.paymentConfig;
              if (paymentConfig != null &&
                  paymentConfig.isEnabled &&
                  paymentConfig.provider.toLowerCase() == 'razorpay' &&
                  paymentConfig.keyId.trim().isNotEmpty) {
                _pendingActivationResult = state.activationResult;
                _pendingOrderId = state.activationResult!.razorpayOrderId;
                context.read<BookingPaymentBloc>().add(
                  StartRazorpayPaymentEvent(
                    keyId: paymentConfig.keyId,
                    amountInInr: plan.price,
                    currency: paymentConfig.currency,
                    bookingId: plan.id,
                    orderId: state.activationResult!.razorpayOrderId,
                    description: '${plan.name} Subscription Pass',
                  ),
                );
                return;
              }
            }

            _awaitingRazorpayPayment = false;
            _pendingPlan = null;
            _pendingPaymentMethod = null;
            _lastSucceededPaymentId = null;
            _lastActivatedPlanId = null;
            _lastActivatedMethod = null;
            _showActivationSuccessDialog(
              context,
              state.activationResult!,
              driverToken: driverToken,
            );
          }
        },
        builder: (context, state) {
          if (state.isLoading && state.plans.isEmpty) {
            return const _SubscriptionSkeletonLoading();
          }

          if (state.errorMessage != null && state.plans.isEmpty) {
            return _SubscriptionErrorView(
              errorMessage: state.errorMessage!,
              onRetry: () {
                context.read<SubscriptionBloc>().add(
                  const LoadSubscriptionPlansEvent(),
                );
              },
            );
          }

          final visiblePlans =
              state.plans.isNotEmpty ? [state.plans.first] : const [];

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  context.read<SubscriptionBloc>().add(
                    const RefreshSubscriptionPlansEvent(),
                  );
                },
                color: const Color(0xFF021B45),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Premium Hero Banner
                      _buildHeroBanner(),
                      const SizedBox(height: 16),

                      // Active Pass Alert (if driver has an active subscription)
                      if (state.hasSubscription) ...[
                        _buildActiveSubscriptionBanner(
                          state.activeSubscription,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 2. Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Choose Driver Pass',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightOrange,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${visiblePlans.length} ${visiblePlans.length == 1 ? 'Pass' : 'Passes'} Available',
                              style: const TextStyle(
                                color: AppColors.info,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 3. Dynamic Plan Cards from API (showing first index only)
                      ...visiblePlans.map((plan) {
                        final isSelected = plan.id == state.selectedPlanId;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _PlanCard(
                            plan: plan,
                            isSelected: isSelected,
                            onTap: () {
                              context.read<SubscriptionBloc>().add(
                                SelectSubscriptionPlanEvent(plan.id),
                              );
                            },
                          ),
                        );
                      }),
                      // ...state.plans.skip(1).map((plan) {
                      //   final isSelected = plan.id == state.selectedPlanId;
                      //   return Padding(
                      //     padding: const EdgeInsets.only(bottom: 14),
                      //     child: _PlanCard(
                      //       plan: plan,
                      //       isSelected: isSelected,
                      //       onTap: () {
                      //         context.read<SubscriptionBloc>().add(
                      //           SelectSubscriptionPlanEvent(plan.id),
                      //         );
                      //       },
                      //     ),
                      //   );
                      // }),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              if (state.isActivating) _buildActivatingOverlay(),
            ],
          );
        },
      ),
      ),
      bottomNavigationBar: _BottomSubscribeBar(
        driverToken: driverToken,
        onConfirmPlan: (plan, method) =>
            _handleConfirmPlan(context, plan, method),
      ),
    );
  }

  // ================= 1. Premium Hero Banner =================
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF021B45), Color(0xFF0B2C6F), Color(0xFF1E3E62)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF021B45).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.warning, AppColors.darkOrange],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'PREMIUM DRIVER PASS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      color: AppColors.secondary,
                      size: 13,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Official Pass',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Keep 100% of Every Ride Fare',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Activate a monthly pass to eliminate platform commission and unlock priority ride dispatch.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildHeroBadge(Icons.money_off_rounded, '0% Fee'),
              const SizedBox(width: 8),
              _buildHeroBadge(Icons.flash_on_rounded, 'Fast Match'),
              const SizedBox(width: 8),
              _buildHeroBadge(Icons.all_inclusive_rounded, '999 Duties'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.premiumGold, size: 13),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ================= Active Subscription Alert Card =================
  Widget _buildActiveSubscriptionBanner(DriverActiveSubscriptionEntity? sub) {
    final planName = sub?.planName.isNotEmpty == true
        ? sub!.planName
        : 'Active Driver Pass';
    final daysLeft = sub?.daysLeft ?? 29;
    final formattedDate = sub?.formattedDateRange ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF0FDF4), AppColors.lightGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            planName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF14532D),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'CURRENTLY ACTIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$daysLeft days remaining ${formattedDate.isNotEmpty ? '• $formattedDate' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Container(
          //   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          //   decoration: BoxDecoration(
          //     color: Colors.white.withValues(alpha: 0.75),
          //     borderRadius: BorderRadius.circular(8),
          //   ),
          //   child: const Row(
          //     children: [
          //       Icon(
          //         Icons.lock_outline_rounded,
          //         size: 14,
          //         color: AppColors.secondary,
          //       ),
          //       SizedBox(width: 6),
          //       Expanded(
          //         child: Text(
          //           'You currently have an active subscription pass. Pass activation is disabled to prevent duplicate charges.',
          //           style: TextStyle(
          //             fontSize: 11,
          //             color: Color(0xFF14532D),
          //             fontWeight: FontWeight.w500,
          //           ),
          //         ),
          //       ),
          //     ],
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _buildActivatingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF021B45)),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Activating Driver Pass...',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Processing payment and issuing active pass...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActivationSuccessDialog(
    BuildContext context,
    SubscriptionActivationEntity activation, {
    String? driverToken,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Pass Activated',
      barrierColor: Colors.black.withValues(alpha: 0.65),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, anim1, anim2) {
        return _ActivationSuccessDialog(
          activation: activation,
          driverToken: driverToken,
          onDismiss: () {
            Navigator.pop(dialogContext);
            context.read<SubscriptionBloc>().add(
              ClearSubscriptionActivationEvent(),
            );
          },
          onViewHistory: () {
            Navigator.pop(dialogContext);
            context.read<SubscriptionBloc>().add(
              ClearSubscriptionActivationEvent(),
            );
            context.push(
              AppRoutes.subscriptionHistory,
              extra: driverToken,
            );
          },
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }
}

// ================= Dynamic Plan Card Widget =================

class _PlanCard extends StatelessWidget {
  final SubscriptionPlanEntity plan;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasGold = plan.isHighTier;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? (hasGold ? const Color(0xFFFFFDF5) : const Color(0xFFF0FDF4))
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? (hasGold ? AppColors.warning : AppColors.secondary)
                : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? (hasGold
                        ? AppColors.warning.withValues(alpha: 0.18)
                        : AppColors.secondary.withValues(alpha: 0.15))
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: isSelected ? 12 : 4,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Plan Name, Tag & Radio selection
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (hasGold
                              ? AppColors.lightOrange
                              : AppColors.lightGreen)
                        : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasGold
                        ? Icons.workspace_premium_rounded
                        : Icons.star_rounded,
                    color: isSelected
                        ? (hasGold
                              ? AppColors.darkOrange
                              : AppColors.secondary)
                        : AppColors.hint,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              plan.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (hasGold) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightOrange,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.premiumGold,
                                ),
                              ),
                              child: const Text(
                                'RECOMMENDED',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.darkOrange,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${plan.formattedDuration} • ${plan.billingCycle.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Radio Indicator
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? (hasGold
                              ? AppColors.warning
                              : AppColors.secondary)
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? (hasGold
                                ? AppColors.warning
                                : AppColors.secondary)
                          : Colors.grey.shade400,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                      : null,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Pricing & Daily Rate
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  plan.formattedPrice,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  ' ${plan.formattedBillingSuffix}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (plan.dailyCostText.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightOrange,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Text(
                      plan.dailyCostText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.info,
                      ),
                    ),
                  ),
              ],
            ),

            if (plan.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                plan.description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  height: 1.3,
                ),
              ),
            ],

            const SizedBox(height: 12),
            Divider(color: Colors.grey.shade200, height: 1),
            const SizedBox(height: 12),

            // Eligibility Badges
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (plan.localEligible)
                  _buildEligibilityChip(
                    Icons.directions_car_rounded,
                    'Local Eligible',
                    const Color(0xFF0284C7),
                    const Color(0xFFE0F2FE),
                  ),
                if (plan.outstationEligible)
                  _buildEligibilityChip(
                    Icons.explore_rounded,
                    'Outstation Eligible',
                    AppColors.secondary,
                    AppColors.lightGreen,
                  ),
                if (plan.maxRequestsPerDay > 0)
                  _buildEligibilityChip(
                    Icons.all_inclusive_rounded,
                    '${plan.maxRequestsPerDay} Requests/Day',
                    AppColors.darkOrange,
                    AppColors.lightOrange,
                  ),
              ],
            ),

            if (plan.features.isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: plan.features.map((feature) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.secondary,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            feature,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEligibilityChip(
    IconData icon,
    String label,
    Color textColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ================= Sticky Bottom Subscription Bar =================

class _BottomSubscribeBar extends StatelessWidget {
  final String? driverToken;
  final void Function(SubscriptionPlanEntity plan, String paymentMethod)
  onConfirmPlan;

  const _BottomSubscribeBar({
    this.driverToken,
    required this.onConfirmPlan,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubscriptionBloc, SubscriptionState>(
      builder: (context, state) {
        final plan = state.selectedPlan;
        final isActivating = state.isActivating;
        final hasActiveSub = state.hasSubscription;
        final canActivate = (plan != null && !isActivating && !hasActiveSub);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // if (hasActiveSub)
                //   Container(
                //     margin: const EdgeInsets.only(bottom: 10),
                //     padding: const EdgeInsets.symmetric(
                //       horizontal: 10,
                //       vertical: 6,
                //     ),
                //     decoration: BoxDecoration(
                //       color: const Color(0xFFF0FDF4),
                //       borderRadius: BorderRadius.circular(8),
                //       border: Border.all(color: const Color(0xFFBBF7D0)),
                //     ),
                //     child: Row(
                //       children: [
                //         const Icon(
                //           Icons.verified_rounded,
                //           size: 14,
                //           color: AppColors.secondary,
                //         ),
                //         const SizedBox(width: 6),
                //         Expanded(
                //           child: Text(
                //             'Active pass in effect (${state.activeSubscription?.planName ?? "Driver Pass"}). New pass activation is disabled.',
                //             style: const TextStyle(
                //               fontSize: 11,
                //               color: AppColors.secondary,
                //               fontWeight: FontWeight.w600,
                //             ),
                //           ),
                //         ),
                //       ],
                //     ),
                //   ),
                Row(
                  children: [
                    // Plan info & Price summary
                    Expanded(
                      flex: 3,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan?.name ?? 'Select Plan',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.hint,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                plan != null ? plan.formattedPrice : '₹0',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF021B45),
                                ),
                              ),
                              if (plan != null)
                                Text(
                                  ' ${plan.formattedBillingSuffix}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Subscribe CTA Button
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: canActivate
                              ? () {
                                  if (!state.isProfileVerified) {
                                    ScaffoldMessenger.of(
                                      context,
                                    ).hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Row(
                                          children: [
                                            Icon(
                                              Icons.hourglass_top_rounded,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                            SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                'Please wait for document approval before activating a pass.',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: Colors.amber.shade800,
                                        behavior: SnackBarBehavior.floating,
                                        duration: const Duration(seconds: 4),
                                      ),
                                    );
                                    return;
                                  }
                                  _showSubscribeConfirmationSheet(
                                    context,
                                    plan,
                                    driverToken: driverToken,
                                  );
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF021B45),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: hasActiveSub
                                ? AppColors.hint
                                : const Color(
                                    0xFF021B45,
                                  ).withValues(alpha: 0.6),
                            disabledForegroundColor: Colors.white.withValues(
                              alpha: 0.9,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isActivating
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Activating...',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              : hasActiveSub
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Pass Active',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Activate Pass',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: 6),
                                    Icon(Icons.arrow_forward_rounded, size: 16),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSubscribeConfirmationSheet(
    BuildContext context,
    SubscriptionPlanEntity plan, {
    String? driverToken,
  }) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _SubscriptionConfirmationSheet(
          plan: plan,
          driverToken: driverToken,
          onConfirm: (selectedMethod) {
            onConfirmPlan(plan, selectedMethod);
          },
        );
      },
    );
  }
}

// ================= Payment Confirmation Modal Sheet =================

class _SubscriptionConfirmationSheet extends StatefulWidget {
  final SubscriptionPlanEntity plan;
  final String? driverToken;
  final Function(String paymentMethod) onConfirm;

  const _SubscriptionConfirmationSheet({
    required this.plan,
    this.driverToken,
    required this.onConfirm,
  });

  @override
  State<_SubscriptionConfirmationSheet> createState() =>
      _SubscriptionConfirmationSheetState();
}

class _SubscriptionConfirmationSheetState
    extends State<_SubscriptionConfirmationSheet> {
  String _selectedPaymentMethod = 'UPI';

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Plan Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: AppColors.lightOrange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.darkOrange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${plan.formattedDuration} Pass • ${plan.billingCycle.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    plan.formattedPrice,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF021B45),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Payment Method Section
              const Text(
                'Select Payment Method',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              // UPI (Default & Recommended)
              _buildPaymentOption(
                method: 'UPI',
                title: 'UPI (GPay, PhonePe, Paytm)',
                subtitle: 'Instant pass activation with zero extra fee',
                icon: Icons.account_balance_wallet_rounded,
                isRecommended: true,
              ),
              const SizedBox(height: 8),

              // Debit / Credit Card
              _buildPaymentOption(
                method: 'Card',
                title: 'Debit / Credit Card',
                subtitle: 'Visa, Mastercard, RuPay',
                icon: Icons.credit_card_rounded,
              ),
              const SizedBox(height: 8),

              // Net Banking
              _buildPaymentOption(
                method: 'NetBanking',
                title: 'Net Banking',
                subtitle: 'All major Indian banks supported',
                icon: Icons.account_balance_rounded,
              ),

              const SizedBox(height: 18),

              // Price Breakdown
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    _buildReceiptRow('Plan Fee', plan.formattedPrice),
                    const SizedBox(height: 8),
                    _buildReceiptRow('Duration', plan.formattedDuration),
                    const SizedBox(height: 8),
                    _buildReceiptRow(
                      'Daily Request Limit',
                      '${plan.maxRequestsPerDay} Requests/Day',
                    ),
                    const SizedBox(height: 8),
                    _buildReceiptRow(
                      'Platform Commission',
                      '0% (Keep 100% Earnings)',
                    ),
                    const SizedBox(height: 8),
                    _buildReceiptRow('Payment Method', _selectedPaymentMethod),
                    const Divider(height: 20),
                    _buildReceiptRow(
                      'Total Payable',
                      plan.formattedPrice,
                      isTotal: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Security notice
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '100% Secure 256-Bit Encrypted Payment',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // CTA Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.pop(context);
                    widget.onConfirm(_selectedPaymentMethod);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF021B45),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Proceed to Pay ${plan.formattedPrice}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String method,
    required String title,
    required String subtitle,
    required IconData icon,
    bool isRecommended = false,
  }) {
    final isSelected = _selectedPaymentMethod == method;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightOrange : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.info : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFDBEAFE)
                    : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected
                    ? AppColors.info
                    : AppColors.hint,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.info
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (isRecommended)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'RECOMMENDED',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: AppColors.darkGreen,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected
                  ? AppColors.info
                  : Colors.grey.shade400,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isTotal = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 14 : 12,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: isTotal ? AppColors.textPrimary : Colors.grey.shade600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 16 : 12,
            fontWeight: FontWeight.bold,
            color: isTotal ? const Color(0xFF021B45) : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

// ================= Activation Success Celebration Dialog =================

class _ActivationSuccessDialog extends StatelessWidget {
  final SubscriptionActivationEntity activation;
  final String? driverToken;
  final VoidCallback onDismiss;
  final VoidCallback onViewHistory;

  const _ActivationSuccessDialog({
    required this.activation,
    this.driverToken,
    required this.onDismiss,
    required this.onViewHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Celebration Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 20,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF021B45),
                          Color(0xFF0B2C6F),
                          AppColors.darkGreen,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF34D399),
                              width: 2,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF34D399),
                              size: 42,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Pass Activated Successfully!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activation.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFA7F3D0),
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Pass Summary Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.lightOrange, AppColors.lightOrange],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: AppColors.darkOrange,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      activation.planName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.darkOrange,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondary,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          activation.subscriptionStatus
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    activation.formattedAmount,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.premiumGold,
                                      ),
                                    ),
                                    child: Text(
                                      '${activation.daysLeft} Days Remaining',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.darkOrange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (activation.formattedDateRange.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 12,
                                      color: AppColors.darkOrange,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      activation.formattedDateRange,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.darkOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 2. Driver & Receipt Details Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Driver Profile Header
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.border,
                                    backgroundImage:
                                        activation.driverAvatar.isNotEmpty
                                        ? NetworkImage(activation.driverAvatar)
                                        : null,
                                    child: activation.driverAvatar.isEmpty
                                        ? const Icon(
                                            Icons.person,
                                            color: AppColors.hint,
                                            size: 20,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          activation.driverName,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          'ID: ${activation.driverId} • ${activation.driverPhone}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const Divider(
                                height: 20,
                                color: AppColors.border,
                              ),

                              _buildDetailRow(
                                'Transaction ID',
                                activation.transactionId,
                                isCopyable: true,
                                context: context,
                              ),
                              const SizedBox(height: 8),
                              _buildDetailRow(
                                'Payment Method',
                                activation.paymentMethod,
                              ),
                              const SizedBox(height: 8),
                              _buildDetailRow(
                                'Payment Status',
                                activation.paymentStatus,
                                valueColor: AppColors.secondary,
                                isBold: true,
                              ),
                              const SizedBox(height: 8),
                              _buildDetailRow(
                                'Platform Commission',
                                '0% (Keep 100% Earnings)',
                                valueColor: const Color(0xFF0284C7),
                              ),
                              const SizedBox(height: 8),
                              _buildDetailRow(
                                'Daily Requests',
                                '${activation.maxRequestsPerDay} Requests/Day',
                              ),
                            ],
                          ),
                        ),

                        if (activation.features.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Active Privileges',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...activation.features.map(
                            (feat) => Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 2.5,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.secondary,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      feat,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // Action Buttons
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: onViewHistory,
                            icon: const Icon(Icons.history_rounded, size: 18),
                            label: const Text(
                              'View Subscription History',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF021B45),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: TextButton(
                            onPressed: onDismiss,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.hint,
                            ),
                            child: const Text(
                              'Done & Close',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
    bool isCopyable = false,
    BuildContext? context,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.hint,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
            if (isCopyable && context != null) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: value));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Copied $value to clipboard!'),
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: AppColors.hint,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ================= Skeleton Loading State =================

class _SubscriptionSkeletonLoading extends StatelessWidget {
  const _SubscriptionSkeletonLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: 24),
        Container(width: 140, height: 20, color: Colors.grey.shade200),
        const SizedBox(height: 16),
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ],
    );
  }
}

// ================= Error State View =================

class _SubscriptionErrorView extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;

  const _SubscriptionErrorView({
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Colors.red.shade600,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to Load Plans',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF021B45),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
