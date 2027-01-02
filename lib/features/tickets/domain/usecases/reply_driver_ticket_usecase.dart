import '../entities/driver_ticket_entity.dart';
import '../repositories/driver_tickets_repository.dart';

class ReplyDriverTicketUseCase {
  final DriverTicketsRepository repository;

  ReplyDriverTicketUseCase(this.repository);

  Future<TicketMessageEntity> call({
    required String ticketId,
    required String message,
    String? token,
  }) async {
    return await repository.replyToTicket(
      ticketId: ticketId,
      message: message,
      token: token,
    );
  }
}
