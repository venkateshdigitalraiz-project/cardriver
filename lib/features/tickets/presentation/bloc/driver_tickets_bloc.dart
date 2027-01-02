import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/driver_ticket_entity.dart';
import '../../domain/usecases/create_driver_ticket_usecase.dart';
import '../../domain/usecases/get_driver_ticket_messages_usecase.dart';
import '../../domain/usecases/get_driver_tickets_usecase.dart';
import '../../domain/usecases/reply_driver_ticket_usecase.dart';
import 'driver_tickets_event.dart';
import 'driver_tickets_state.dart';

class DriverTicketsBloc extends Bloc<DriverTicketsEvent, DriverTicketsState> {
  static const int _defaultLimit = 10;
  final GetDriverTicketsUseCase getDriverTicketsUseCase;
  final CreateDriverTicketUseCase createDriverTicketUseCase;
  final GetDriverTicketMessagesUseCase? getDriverTicketMessagesUseCase;
  final ReplyDriverTicketUseCase? replyDriverTicketUseCase;
  final String? driverToken;

  DriverTicketsBloc({
    required this.getDriverTicketsUseCase,
    required this.createDriverTicketUseCase,
    this.getDriverTicketMessagesUseCase,
    this.replyDriverTicketUseCase,
    this.driverToken,
  }) : super(const DriverTicketsState(isLoading: true)) {
    on<LoadDriverTicketsEvent>(_onLoadTickets);
    on<RefreshDriverTicketsEvent>(_onRefreshTickets);
    on<LoadMoreDriverTicketsEvent>(_onLoadMoreTickets);
    on<CreateDriverTicketEvent>(_onCreateTicket);
    on<LoadTicketMessagesEvent>(_onLoadTicketMessages);
    on<ReplyDriverTicketEvent>(_onReplyTicket);
  }

  Future<void> _onLoadTickets(
    LoadDriverTicketsEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    final effectiveStatus = event.status ?? state.selectedStatus;
    final effectiveSearch = event.search ?? state.searchQuery;
    emit(
      state.copyWith(
        isLoading: true,
        currentPage: event.page,
        selectedStatus: effectiveStatus,
        searchQuery: effectiveSearch,
        clearError: true,
        clearSubmitSuccess: true,
      ),
    );
    try {
      final tickets = await getDriverTicketsUseCase(
        token: event.token ?? driverToken,
        page: event.page,
        limit: event.limit,
        status: effectiveStatus,
        search: effectiveSearch,
      );
      emit(
        state.copyWith(
          isLoading: false,
          tickets: tickets,
          currentPage: event.page,
          hasMore: tickets.length >= event.limit,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onRefreshTickets(
    RefreshDriverTicketsEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    final effectiveStatus = event.status ?? state.selectedStatus;
    final effectiveSearch = event.search ?? state.searchQuery;
    emit(
      state.copyWith(
        selectedStatus: effectiveStatus,
        searchQuery: effectiveSearch,
        clearError: true,
        clearSubmitSuccess: true,
      ),
    );
    try {
      final tickets = await getDriverTicketsUseCase(
        token: event.token ?? driverToken,
        page: 1,
        limit: _defaultLimit,
        status: effectiveStatus,
        search: effectiveSearch,
      );
      final mergedTickets = tickets.map((t) {
        if (t.replies.isNotEmpty) return t;
        for (final existing in state.tickets) {
          if ((existing.id == t.id ||
                  existing.ticketNumber == t.ticketNumber) &&
              existing.replies.isNotEmpty) {
            return DriverTicketEntity(
              id: t.id,
              ticketNumber: t.ticketNumber,
              title: t.title,
              description: t.description,
              category: t.category,
              bookingId: t.bookingId,
              priority: t.priority,
              status: t.status,
              imagePath: t.imagePath,
              createdAt: t.createdAt,
              replies: existing.replies,
            );
          }
        }
        return t;
      }).toList();
      emit(
        state.copyWith(
          isLoading: false,
          tickets: mergedTickets,
          currentPage: 1,
          hasMore: tickets.length >= _defaultLimit,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onLoadMoreTickets(
    LoadMoreDriverTicketsEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    final nextPage = state.currentPage + 1;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    try {
      final moreTickets = await getDriverTicketsUseCase(
        token: event.token ?? driverToken,
        page: nextPage,
        limit: _defaultLimit,
        status: state.selectedStatus,
        search: state.searchQuery,
      );
      emit(
        state.copyWith(
          isLoadingMore: false,
          currentPage: nextPage,
          tickets: [...state.tickets, ...moreTickets],
          hasMore: moreTickets.length >= _defaultLimit,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingMore: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onCreateTicket(
    CreateDriverTicketEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearSubmitSuccess: true,
      ),
    );
    try {
      final created = await createDriverTicketUseCase(
        title: event.title,
        description: event.description,
        category: event.category,
        bookingId: event.bookingId,
        priority: event.priority,
        imagePath: event.imagePath,
        token: event.token ?? driverToken,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          tickets: [created, ...state.tickets],
          submitSuccessMessage: 'Ticket submitted successfully!',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onLoadTicketMessages(
    LoadTicketMessagesEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    if (getDriverTicketMessagesUseCase == null) return;
    emit(state.copyWith(isLoadingMessages: true, clearError: true));
    try {
      final messages = await getDriverTicketMessagesUseCase!(
        ticketId: event.ticketId,
        token: event.token ?? driverToken,
      );
      final updatedTickets = state.tickets.map((t) {
        if (t.id == event.ticketId || t.ticketNumber == event.ticketId) {
          return DriverTicketEntity(
            id: t.id,
            ticketNumber: t.ticketNumber,
            title: t.title,
            description: t.description,
            category: t.category,
            bookingId: t.bookingId,
            priority: t.priority,
            status: t.status,
            imagePath: t.imagePath,
            createdAt: t.createdAt,
            replies: messages,
          );
        }
        return t;
      }).toList();
      emit(state.copyWith(isLoadingMessages: false, tickets: updatedTickets));
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingMessages: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onReplyTicket(
    ReplyDriverTicketEvent event,
    Emitter<DriverTicketsState> emit,
  ) async {
    if (replyDriverTicketUseCase == null) return;
    emit(state.copyWith(isReplying: true, clearError: true));
    try {
      final reply = await replyDriverTicketUseCase!(
        ticketId: event.ticketId,
        message: event.message,
        token: event.token ?? driverToken,
      );
      final updatedTickets = state.tickets.map((t) {
        if (t.id == event.ticketId || t.ticketNumber == event.ticketId) {
          final alreadyExists = t.replies.any(
            (r) => r.id.isNotEmpty && r.id == reply.id,
          );
          if (alreadyExists) return t;
          return DriverTicketEntity(
            id: t.id,
            ticketNumber: t.ticketNumber,
            title: t.title,
            description: t.description,
            category: t.category,
            bookingId: t.bookingId,
            priority: t.priority,
            status: t.status,
            imagePath: t.imagePath,
            createdAt: t.createdAt,
            replies: [...t.replies, reply],
          );
        }
        return t;
      }).toList();
      emit(state.copyWith(isReplying: false, tickets: updatedTickets));
    } catch (e) {
      emit(
        state.copyWith(
          isReplying: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
