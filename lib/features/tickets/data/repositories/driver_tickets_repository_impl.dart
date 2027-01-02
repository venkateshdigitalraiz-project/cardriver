import '../../domain/entities/driver_ticket_entity.dart';
import '../../domain/repositories/driver_tickets_repository.dart';
import '../datasources/driver_tickets_remote_datasource.dart';

class DriverTicketsRepositoryImpl implements DriverTicketsRepository {
  final DriverTicketsRemoteDataSource remoteDataSource;

  DriverTicketsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<DriverTicketEntity>> getTickets({
    String? token,
    int page = 1,
    int limit = 10,
    String? status,
    String? search,
  }) async {
    return await remoteDataSource.getTickets(
      token: token,
      page: page,
      limit: limit,
      status: status,
      search: search,
    );
  }

  @override
  Future<DriverTicketEntity> createTicket({
    required String title,
    required String description,
    String category = 'Driver Support',
    String? bookingId,
    String priority = 'Medium',
    String? imagePath,
    String? token,
  }) async {
    return await remoteDataSource.createTicket(
      title: title,
      description: description,
      category: category,
      bookingId: bookingId,
      priority: priority,
      imagePath: imagePath,
      token: token,
    );
  }

  @override
  Future<List<TicketMessageEntity>> getTicketMessages({
    required String ticketId,
    String? token,
  }) async {
    return await remoteDataSource.getTicketMessages(
      ticketId: ticketId,
      token: token,
    );
  }

  @override
  Future<TicketMessageEntity> replyToTicket({
    required String ticketId,
    required String message,
    String? token,
  }) async {
    return await remoteDataSource.replyToTicket(
      ticketId: ticketId,
      message: message,
      token: token,
    );
  }
}
