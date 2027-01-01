import 'package:equatable/equatable.dart';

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
      ];
}
