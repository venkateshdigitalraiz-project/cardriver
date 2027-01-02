import '../entities/driver_ticket_entity.dart';

abstract class DriverTicketsRepository {
  Future<List<DriverTicketEntity>> getTickets({
    String? token,
    int page = 1,
    int limit = 10,
    String? status,
    String? search,
  });

  Future<DriverTicketEntity> createTicket({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
    String? token,
  });

  Future<List<TicketMessageEntity>> getTicketMessages({
    required String ticketId,
    String? token,
  });

  Future<TicketMessageEntity> replyToTicket({
    required String ticketId,
    required String message,
    String? token,
  });
}
