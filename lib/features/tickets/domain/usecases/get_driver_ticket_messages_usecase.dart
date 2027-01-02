import '../entities/driver_ticket_entity.dart';
import '../repositories/driver_tickets_repository.dart';

class GetDriverTicketMessagesUseCase {
  final DriverTicketsRepository repository;

  GetDriverTicketMessagesUseCase(this.repository);

  Future<List<TicketMessageEntity>> call({
    required String ticketId,
    String? token,
  }) async {
    return await repository.getTicketMessages(
      ticketId: ticketId,
      token: token,
    );
  }
}
