import 'package:equatable/equatable.dart';
import '../../domain/entities/trip_entity.dart';

abstract class TripDetailsState extends Equatable {
  const TripDetailsState();

  @override
  List<Object?> get props => [];
}

class TripDetailsInitial extends TripDetailsState {}

class TripDetailsLoading extends TripDetailsState {
  final TripEntity? cachedTrip;

  const TripDetailsLoading({this.cachedTrip});

  @override
  List<Object?> get props => [cachedTrip];
}

class TripDetailsLoaded extends TripDetailsState {
  final TripEntity trip;
  final bool isRefreshing;
  final bool isSubmittingComplaint;
  final String? complaintSuccessMessage;
  final String? complaintErrorMessage;

  const TripDetailsLoaded({
    required this.trip,
    this.isRefreshing = false,
    this.isSubmittingComplaint = false,
    this.complaintSuccessMessage,
    this.complaintErrorMessage,
  });

  TripDetailsLoaded copyWith({
    TripEntity? trip,
    bool? isRefreshing,
    bool? isSubmittingComplaint,
    String? complaintSuccessMessage,
    bool clearComplaintSuccess = false,
    String? complaintErrorMessage,
    bool clearComplaintError = false,
  }) {
    return TripDetailsLoaded(
      trip: trip ?? this.trip,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmittingComplaint:
          isSubmittingComplaint ?? this.isSubmittingComplaint,
      complaintSuccessMessage: clearComplaintSuccess
          ? null
          : (complaintSuccessMessage ?? this.complaintSuccessMessage),
      complaintErrorMessage: clearComplaintError
          ? null
          : (complaintErrorMessage ?? this.complaintErrorMessage),
    );
  }

  @override
  List<Object?> get props => [
        trip,
        isRefreshing,
        isSubmittingComplaint,
        complaintSuccessMessage,
        complaintErrorMessage,
      ];
}

class TripDetailsError extends TripDetailsState {
  final String message;
  final TripEntity? cachedTrip;

  const TripDetailsError({
    required this.message,
    this.cachedTrip,
  });

  @override
  List<Object?> get props => [message, cachedTrip];
}
