import 'package:equatable/equatable.dart';

class TicketMessageEntity extends Equatable {
  final String id;
  final String? ticketId;
  final String? ticketMongoId;
  final String senderRole;
  final String senderName;
  final String message;
  final DateTime createdAt;

  const TicketMessageEntity({
    required this.id,
    this.ticketId,
    this.ticketMongoId,
    required this.senderRole,
    this.senderName = '',
    required this.message,
    required this.createdAt,
  });

  bool get isDriver {
    final role = senderRole.trim().toLowerCase();
    return role == 'driver' || role == 'user' || role == 'me';
  }

  @override
  List<Object?> get props => [
        id,
        ticketId,
        ticketMongoId,
        senderRole,
        senderName,
        message,
        createdAt,
      ];
}

class DriverTicketEntity extends Equatable {
  final String id;
  final String ticketNumber;
  final String title;
  final String description;
  final String category;
  final String? bookingId;
  final String priority;
  final String status;
  final String? imagePath;
  final DateTime createdAt;
  final List<TicketMessageEntity> replies;

  const DriverTicketEntity({
    required this.id,
    required this.ticketNumber,
    required this.title,
    required this.description,
    this.category = 'Driver Support',
    this.bookingId,
    this.priority = 'Medium',
    required this.status,
    this.imagePath,
    required this.createdAt,
    this.replies = const [],
  });

  @override
  List<Object?> get props => [
        id,
        ticketNumber,
        title,
        description,
        category,
        bookingId,
        priority,
        status,
        imagePath,
        createdAt,
        replies,
      ];
}
