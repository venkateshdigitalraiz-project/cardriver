import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/style/app_colors.dart';
import '../../domain/entities/trip_status_update_result.dart';
import '../bloc/trip_bloc.dart';
import '../bloc/trip_event.dart';
import '../bloc/trip_state.dart';

class TripPaymentQrPage extends StatelessWidget {
  final TripStatusUpdateResult result;
  final String? driverToken;

  const TripPaymentQrPage({super.key, required this.result, this.driverToken});

  String _formatAmount(double? amount) {
    final val = amount ?? 0.0;
    if (val % 1 == 0) {
      return '₹${val.toInt()}';
    }
    return '₹${val.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final double amount = result.payableAmount ?? result.totalAmount ?? 0.0;
    final formattedAmount = _formatAmount(amount);
    final qrData = result.qrCodeUrl ?? '';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context.read<TripBloc>().add(
            const DismissTripCompletionDialogEvent(),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
            onPressed: () {
              context.read<TripBloc>().add(
                const DismissTripCompletionDialogEvent(),
              );
              Navigator.of(context).pop();
            },
          ),
          title: const Text(
            'Collect Payment',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
        ),
        body: BlocConsumer<TripBloc, TripState>(
          listenWhen: (previous, current) =>
              (current.paymentConfirmedSuccess &&
                  !previous.paymentConfirmedSuccess) ||
              (current.statusErrorMessage != null &&
                  previous.statusErrorMessage != current.statusErrorMessage),
          listener: (context, state) {
            if (state.paymentConfirmedSuccess) {
              final tripBloc = context.read<TripBloc>();
              tripBloc.add(const ResetPaymentConfirmationEvent());
              tripBloc.add(const DismissTripCompletionDialogEvent());
              tripBloc.add(RefreshTripsEvent(token: driverToken));
              final bool isWarning =
                  state.statusErrorMessage != null &&
                  state.statusErrorMessage!.isNotEmpty;
              final displayMessage = isWarning
                  ? state.statusErrorMessage!
                  : (state.statusSuccessMessage ??
                        'Payment ($formattedAmount) recorded for #${result.bookingId}');
              Navigator.of(context).pop(true);
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(displayMessage),
                  backgroundColor: isWarning
                      ? AppColors.warning
                      : AppColors.secondary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else if (state.statusErrorMessage != null &&
                state.statusErrorMessage!.isNotEmpty) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.statusErrorMessage!),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            final isSubmitting = state.isConfirmingPayment;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Amount Banner Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Trip Completed • #${result.bookingId}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Payable Amount',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedAmount,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // QR Code Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF0F172A,
                            ).withValues(alpha: 0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Scan UPI QR to Pay',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ask the customer to scan using any UPI app',
                            style: TextStyle(
                              color: AppColors.hint,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.45,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: QrImageView(
                              data: qrData,
                              version: QrVersions.auto,
                              size: 210,
                              backgroundColor: Colors.white,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: AppColors.textPrimary,
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (result.qrCodeId != null &&
                              result.qrCodeId!.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Ref: ${result.qrCodeId}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Trip Fare Summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _summaryRow(
                            'Total Fare',
                            _formatAmount(result.totalAmount),
                          ),
                          if (result.actualDistance != null) ...[
                            const SizedBox(height: 8),
                            _summaryRow(
                              'Distance',
                              '${result.actualDistance!.toStringAsFixed(1)} km',
                            ),
                          ],
                          if ((result.extraTimeCharge ?? 0) > 0) ...[
                            const SizedBox(height: 8),
                            _summaryRow(
                              'Extra Time Charge',
                              _formatAmount(result.extraTimeCharge),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Cash on Pay Button
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () {
                                context.read<TripBloc>().add(
                                  ConfirmBookingPaymentEvent(
                                    bookingId: result.bookingId,
                                    paymentMethod: 'cash',
                                    token: driverToken,
                                  ),
                                );
                              },
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.payments_rounded, size: 20),
                        label: Text(
                          isSubmitting
                              ? 'Confirming...'
                              : 'Cash on Pay ($formattedAmount)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () {
                                context.read<TripBloc>().add(
                                  ConfirmBookingPaymentEvent(
                                    bookingId: result.bookingId,
                                    qrCodeId: result.qrCodeId,
                                    paymentMethod: 'online',
                                    token: driverToken,
                                  ),
                                );
                              },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Payment Done via QR',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.hint,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
