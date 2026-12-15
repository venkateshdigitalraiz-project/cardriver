import 'package:equatable/equatable.dart';

enum BookingPaymentStatus {
  initial,
  inProgress,
  success,
  failure,
  externalWallet,
}

class BookingPaymentState extends Equatable {
  final BookingPaymentStatus status;
  final String? bookingId;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? walletName;
  final String? errorMessage;

  const BookingPaymentState({
    this.status = BookingPaymentStatus.initial,
    this.bookingId,
    this.paymentId,
    this.orderId,
    this.signature,
    this.walletName,
    this.errorMessage,
  });

  BookingPaymentState copyWith({
    BookingPaymentStatus? status,
    String? bookingId,
    String? paymentId,
    String? orderId,
    String? signature,
    String? walletName,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BookingPaymentState(
      status: status ?? this.status,
      bookingId: bookingId ?? this.bookingId,
      paymentId: paymentId ?? this.paymentId,
      orderId: orderId ?? this.orderId,
      signature: signature ?? this.signature,
      walletName: walletName ?? this.walletName,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        bookingId,
        paymentId,
        orderId,
        signature,
        walletName,
        errorMessage,
      ];
}
