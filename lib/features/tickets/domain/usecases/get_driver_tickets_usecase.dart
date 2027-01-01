import '../entities/driver_ticket_entity.dart';
import '../repositories/driver_tickets_repository.dart';

class GetDriverTicketsUseCase {
  final DriverTicketsRepository repository;

  GetDriverTicketsUseCase(this.repository);

  Future<List<DriverTicketEntity>> call({
    String? token,
    int page = 1,
    int limit = 10,
    String? status,
    String? search,
  }) async {
    return await repository.getTickets(
      token: token,
      page: page,
      limit: limit,
      status: status,
      search: search,
    );
  }
}
