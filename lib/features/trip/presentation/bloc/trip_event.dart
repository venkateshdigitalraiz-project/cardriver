import 'package:equatable/equatable.dart';
import '../../domain/entities/check_radius_result.dart';

abstract class TripEvent extends Equatable {
  const TripEvent();

  @override
  List<Object?> get props => [];
}

class LoadTripsEvent extends TripEvent {
  final String? token;
  final bool silent;
  final String? bookingStatus;

  const LoadTripsEvent({
    this.token,
    this.silent = false,
    this.bookingStatus,
  });

  @override
  List<Object?> get props => [token, silent, bookingStatus];
}

class RefreshTripsEvent extends TripEvent {
  final String? token;
  final String? bookingStatus;

  const RefreshTripsEvent({this.token, this.bookingStatus});

  @override
  List<Object?> get props => [token, bookingStatus];
}

class FilterTripsEvent extends TripEvent {
  final String filterType;

  const FilterTripsEvent(this.filterType);

  @override
  List<Object?> get props => [filterType];
}

class SearchTripsEvent extends TripEvent {
  final String query;

  const SearchTripsEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class SocketTripUpdatedEvent extends TripEvent {
  final dynamic payload;

  const SocketTripUpdatedEvent(this.payload);

  @override
  List<Object?> get props => [payload];
}

class UpdateTripStatusEvent extends TripEvent {
  final String bookingId;
  final String action;
  final String? otp;
  final double? actualDistance;
  final double? latitude;
  final double? longitude;
  final String? selfiePath;
  final String? token;

  const UpdateTripStatusEvent({
    required this.bookingId,
    required this.action,
    this.otp,
    this.actualDistance,
    this.latitude,
    this.longitude,
    this.selfiePath,
    this.token,
  });

  @override
  List<Object?> get props => [
    bookingId,
    action,
    otp,
    actualDistance,
    latitude,
    longitude,
    selfiePath,
    token,
  ];
}

class DismissTripCompletionDialogEvent extends TripEvent {
  const DismissTripCompletionDialogEvent();

  @override
  List<Object?> get props => [];
}

class RadiusCrossedEvent extends TripEvent {
  final CheckRadiusResult result;

  const RadiusCrossedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

class DismissRadiusAlertEvent extends TripEvent {
  const DismissRadiusAlertEvent();

  @override
  List<Object?> get props => [];
}

class ConfirmBookingPaymentEvent extends TripEvent {
  final String bookingId;
  final String paymentMethod;
  final String? qrCodeId;
  final String? token;

  const ConfirmBookingPaymentEvent({
    required this.bookingId,
    this.paymentMethod = 'cash',
    this.qrCodeId,
    this.token,
  });

  @override
  List<Object?> get props => [bookingId, paymentMethod, qrCodeId, token];
}

class ResetPaymentConfirmationEvent extends TripEvent {
  const ResetPaymentConfirmationEvent();
}


