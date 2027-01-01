import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/create_driver_ticket_usecase.dart';
import '../../domain/usecases/get_driver_tickets_usecase.dart';
import 'driver_tickets_event.dart';
import 'driver_tickets_state.dart';

class DriverTicketsBloc extends Bloc<DriverTicketsEvent, DriverTicketsState> {
  static const int _defaultLimit = 10;
  final GetDriverTicketsUseCase getDriverTicketsUseCase;
  final CreateDriverTicketUseCase createDriverTicketUseCase;
  final String? driverToken;

  DriverTicketsBloc({
    required this.getDriverTicketsUseCase,
    required this.createDriverTicketUseCase,
    this.driverToken,
  }) : super(const DriverTicketsState(isLoading: true)) {
    on<LoadDriverTicketsEvent>(_onLoadTickets);
    on<RefreshDriverTicketsEvent>(_onRefreshTickets);
    on<LoadMoreDriverTicketsEvent>(_onLoadMoreTickets);
    on<CreateDriverTicketEvent>(_onCreateTicket);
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
      emit(
        state.copyWith(
          isLoading: false,
          tickets: tickets,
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
}
