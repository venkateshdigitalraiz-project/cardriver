import '../entities/driver_ticket_entity.dart';
import '../repositories/driver_tickets_repository.dart';

class CreateDriverTicketUseCase {
  final DriverTicketsRepository repository;

  CreateDriverTicketUseCase(this.repository);

  Future<DriverTicketEntity> call({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
    String? token,
  }) async {
    return await repository.createTicket(
      title: title,
      description: description,
      category: category,
      bookingId: bookingId,
      priority: priority,
      imagePath: imagePath,
      token: token,
    );
  }
}
