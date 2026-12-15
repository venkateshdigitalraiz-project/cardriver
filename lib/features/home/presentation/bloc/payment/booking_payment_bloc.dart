import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'booking_payment_event.dart';
import 'booking_payment_state.dart';

class BookingPaymentBloc
    extends Bloc<BookingPaymentEvent, BookingPaymentState> {
  final Razorpay _razorpay;

  BookingPaymentBloc({Razorpay? razorpay})
      : _razorpay = razorpay ?? Razorpay(),
        super(const BookingPaymentState()) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    on<StartRazorpayPaymentEvent>(_onStartRazorpayPayment);
    on<RazorpayPaymentSucceededEvent>(_onPaymentSucceeded);
    on<RazorpayPaymentFailedEvent>(_onPaymentFailed);
    on<RazorpayExternalWalletEvent>(_onExternalWallet);
    on<ResetBookingPaymentEvent>(_onReset);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    add(
      RazorpayPaymentSucceededEvent(
        paymentId: response.paymentId ?? '',
        orderId: response.orderId,
        signature: response.signature,
      ),
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    add(
      RazorpayPaymentFailedEvent(
        code: response.code,
        message: response.message?.trim().isNotEmpty == true
            ? response.message!
            : 'Payment cancelled or failed',
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    add(RazorpayExternalWalletEvent(response.walletName ?? ''));
  }

  void _onStartRazorpayPayment(
    StartRazorpayPaymentEvent event,
    Emitter<BookingPaymentState> emit,
  ) {
    if (event.keyId.trim().isEmpty) {
      emit(
        state.copyWith(
          status: BookingPaymentStatus.failure,
          errorMessage: 'Razorpay key is not configured.',
        ),
      );
      return;
    }

    final int amountInPaise = (event.amountInInr * 100).round();
    if (amountInPaise <= 0) {
      emit(
        state.copyWith(
          status: BookingPaymentStatus.failure,
          errorMessage: 'Invalid payment amount.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: BookingPaymentStatus.inProgress,
        bookingId: event.bookingId,
        clearError: true,
      ),
    );

    final Map<String, dynamic> options = {
      'key': event.keyId.trim(),
      'amount': amountInPaise,
      'currency': event.currency.isNotEmpty ? event.currency : 'INR',
      'name': 'Drivonix',
      'description': event.description,
      if (event.customerContact != null &&
          event.customerContact!.trim().isNotEmpty ||
          event.customerEmail != null &&
              event.customerEmail!.trim().isNotEmpty)
        'prefill': {
          if (event.customerContact != null &&
              event.customerContact!.trim().isNotEmpty)
            'contact': event.customerContact!.trim(),
          if (event.customerEmail != null &&
              event.customerEmail!.trim().isNotEmpty)
            'email': event.customerEmail!.trim(),
        },
      'theme': {'color': '#2563EB'},
    };

    try {
      debugPrint(
        '🔑 [DriverBookingPaymentBloc] Razorpay keyId=${event.keyId.trim()}, amountInPaise=$amountInPaise, currency=${options['currency']}',
      );
      _razorpay.open(options);
    } catch (e) {
      debugPrint('❌ [DriverBookingPaymentBloc] Razorpay open error: $e');
      emit(
        state.copyWith(
          status: BookingPaymentStatus.failure,
          errorMessage: 'Unable to open Razorpay checkout: $e',
        ),
      );
    }
  }

  void _onPaymentSucceeded(
    RazorpayPaymentSucceededEvent event,
    Emitter<BookingPaymentState> emit,
  ) {
    emit(
      state.copyWith(
        status: BookingPaymentStatus.success,
        paymentId: event.paymentId,
        orderId: event.orderId,
        signature: event.signature,
        clearError: true,
      ),
    );
  }

  void _onPaymentFailed(
    RazorpayPaymentFailedEvent event,
    Emitter<BookingPaymentState> emit,
  ) {
    emit(
      state.copyWith(
        status: BookingPaymentStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  void _onExternalWallet(
    RazorpayExternalWalletEvent event,
    Emitter<BookingPaymentState> emit,
  ) {
    emit(
      state.copyWith(
        status: BookingPaymentStatus.externalWallet,
        walletName: event.walletName,
      ),
    );
  }

  void _onReset(
    ResetBookingPaymentEvent event,
    Emitter<BookingPaymentState> emit,
  ) {
    emit(const BookingPaymentState());
  }

  @override
  Future<void> close() {
    _razorpay.clear();
    return super.close();
  }
}
