import '../../domain/entities/driver_ticket_entity.dart';

class DriverTicketModel extends DriverTicketEntity {
  const DriverTicketModel({
    required super.id,
    required super.ticketNumber,
    required super.title,
    required super.description,
    super.category = 'Driver Support',
    super.bookingId,
    super.priority = 'Medium',
    required super.status,
    super.imagePath,
    required super.createdAt,
  });

  factory DriverTicketModel.fromJson(Map<String, dynamic> json) {
    final id = (json['_id'] ?? json['id'] ?? '').toString();
    final ticketNumber =
        (json['ticketId'] ?? json['ticketNumber'] ?? (id.isNotEmpty ? id : ''))
            .toString();
    final createdRaw = json['createdAt']?.toString();
    final createdAt = createdRaw != null
        ? (DateTime.tryParse(createdRaw) ?? DateTime.now())
        : DateTime.now();
    final bookingRaw = json['bookingId']?.toString().trim();

    return DriverTicketModel(
      id: id,
      ticketNumber: ticketNumber.isNotEmpty ? ticketNumber : 'TK-NEW',
      title: (json['subject'] ?? json['title'] ?? '').toString(),
      description: (json['message'] ?? json['description'] ?? '').toString(),
      category: (json['category'] ?? 'Driver Support').toString(),
      bookingId: (bookingRaw != null && bookingRaw.isNotEmpty)
          ? bookingRaw
          : null,
      priority: (json['priority'] ?? 'Medium').toString(),
      status: (json['status'] ?? 'Open').toString(),
      imagePath: (json['attachment'] ?? json['image'] ?? json['imagePath'])
          ?.toString(),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticketNumber': ticketNumber,
      'title': title,
      'subject': title,
      'description': description,
      'message': description,
      'category': category,
      if (bookingId != null && bookingId!.isNotEmpty) 'bookingId': bookingId,
      'priority': priority,
      'status': status,
      if (imagePath != null && imagePath!.isNotEmpty) 'imagePath': imagePath,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
