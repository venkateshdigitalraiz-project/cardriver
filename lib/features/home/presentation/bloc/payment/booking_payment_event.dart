import 'package:equatable/equatable.dart';

abstract class BookingPaymentEvent extends Equatable {
  const BookingPaymentEvent();

  @override
  List<Object?> get props => [];
}

class StartRazorpayPaymentEvent extends BookingPaymentEvent {
  final String keyId;
  final double amountInInr;
  final String currency;
  final String bookingId;
  final String? orderId;
  final String description;
  final String? customerContact;
  final String? customerEmail;

  const StartRazorpayPaymentEvent({
    required this.keyId,
    required this.amountInInr,
    this.currency = 'INR',
    this.bookingId = '',
    this.orderId,
    this.description = 'Driver Booking Payment',
    this.customerContact,
    this.customerEmail,
  });

  @override
  List<Object?> get props => [
        keyId,
        amountInInr,
        currency,
        bookingId,
        orderId,
        description,
        customerContact,
        customerEmail,
      ];
}

class RazorpayPaymentSucceededEvent extends BookingPaymentEvent {
  final String paymentId;
  final String? orderId;
  final String? signature;

  const RazorpayPaymentSucceededEvent({
    required this.paymentId,
    this.orderId,
    this.signature,
  });

  @override
  List<Object?> get props => [paymentId, orderId, signature];
}

class RazorpayPaymentFailedEvent extends BookingPaymentEvent {
  final int? code;
  final String message;

  const RazorpayPaymentFailedEvent({
    this.code,
    required this.message,
  });

  @override
  List<Object?> get props => [code, message];
}

class RazorpayExternalWalletEvent extends BookingPaymentEvent {
  final String walletName;

  const RazorpayExternalWalletEvent(this.walletName);

  @override
  List<Object?> get props => [walletName];
}

class ResetBookingPaymentEvent extends BookingPaymentEvent {
  const ResetBookingPaymentEvent();
}
