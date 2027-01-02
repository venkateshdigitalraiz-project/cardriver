import 'package:equatable/equatable.dart';

abstract class DriverTicketsEvent extends Equatable {
  const DriverTicketsEvent();

  @override
  List<Object?> get props => [];
}

class LoadDriverTicketsEvent extends DriverTicketsEvent {
  final String? token;
  final int page;
  final int limit;
  final String? status;
  final String? search;

  const LoadDriverTicketsEvent({
    this.token,
    this.page = 1,
    this.limit = 10,
    this.status,
    this.search,
  });

  @override
  List<Object?> get props => [token, page, limit, status, search];
}

class RefreshDriverTicketsEvent extends DriverTicketsEvent {
  final String? token;
  final String? status;
  final String? search;

  const RefreshDriverTicketsEvent({this.token, this.status, this.search});

  @override
  List<Object?> get props => [token, status, search];
}

class LoadMoreDriverTicketsEvent extends DriverTicketsEvent {
  final String? token;

  const LoadMoreDriverTicketsEvent({this.token});

  @override
  List<Object?> get props => [token];
}

class CreateDriverTicketEvent extends DriverTicketsEvent {
  final String title;
  final String description;
  final String category;
  final String? bookingId;
  final String priority;
  final String? imagePath;
  final String? token;

  const CreateDriverTicketEvent({
    required this.title,
    required this.description,
    this.category = 'Driver Support',
    this.bookingId,
    this.priority = 'Medium',
    this.imagePath,
    this.token,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    category,
    bookingId,
    priority,
    imagePath,
    token,
  ];
}

class LoadTicketMessagesEvent extends DriverTicketsEvent {
  final String ticketId;
  final String? token;

  const LoadTicketMessagesEvent({
    required this.ticketId,
    this.token,
  });

  @override
  List<Object?> get props => [ticketId, token];
}

class ReplyDriverTicketEvent extends DriverTicketsEvent {
  final String ticketId;
  final String message;
  final String? token;

  const ReplyDriverTicketEvent({
    required this.ticketId,
    required this.message,
    this.token,
  });

  @override
  List<Object?> get props => [ticketId, message, token];
}
