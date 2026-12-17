import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../domain/entities/driver_subscription_entity.dart';
import '../../domain/usecases/get_subscription_history_usecase.dart';
import 'subscription_history_event.dart';
import 'subscription_history_state.dart';

class SubscriptionHistoryBloc
    extends Bloc<SubscriptionHistoryEvent, SubscriptionHistoryState> {
  final GetSubscriptionHistoryUseCase getSubscriptionHistoryUseCase;
  final String? driverToken;

  SubscriptionHistoryBloc({
    required this.getSubscriptionHistoryUseCase,
    this.driverToken,
  }) : super(const SubscriptionHistoryLoading()) {
    on<LoadSubscriptionHistory>(_onLoadSubscriptionHistory);
    on<FilterSubscriptionHistory>(_onFilterSubscriptionHistory);
    on<RefreshSubscriptionHistory>(_onRefreshSubscriptionHistory);
  }

  String _apiStatusForFilter(String filter) {
    final normalized = filter.trim().toLowerCase();
    if (normalized.isEmpty || normalized == 'all') return '';
    return normalized;
  }

  Future<void> _onLoadSubscriptionHistory(
    LoadSubscriptionHistory event,
    Emitter<SubscriptionHistoryState> emit,
  ) async {
    if (!event.silent) {
      emit(const SubscriptionHistoryLoading());
    }

    try {
      final token =
          event.token ??
          driverToken ??
          await LocalStorageService.getOrCollectToken();

      final currentFilter = state is SubscriptionHistoryLoaded
          ? (state as SubscriptionHistoryLoaded).currentFilter
          : 'All';
      final apiStatus = event.status ?? _apiStatusForFilter(currentFilter);

      final response = await getSubscriptionHistoryUseCase(
        GetSubscriptionHistoryParams(token: token, status: apiStatus),
      );

      final filtered = apiStatus.isEmpty
          ? _applyFilter(response.subscriptions, currentFilter)
          : response.subscriptions;

      emit(
        SubscriptionHistoryLoaded(
          hasActiveSubscription: response.hasActiveSubscription,
          activeSubscription: response.activeSubscription,
          allSubscriptions: response.subscriptions,
          filteredSubscriptions: filtered,
          currentFilter: currentFilter,
          isRefreshing: false,
        ),
      );
    } catch (e) {
      log('❌ [SubscriptionHistoryBloc] Error: $e');
      emit(
        SubscriptionHistoryError(e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  Future<void> _onFilterSubscriptionHistory(
    FilterSubscriptionHistory event,
    Emitter<SubscriptionHistoryState> emit,
  ) async {
    emit(const SubscriptionHistoryLoading());

    try {
      final token =
          driverToken ?? await LocalStorageService.getOrCollectToken();
      final apiStatus = _apiStatusForFilter(event.status);

      final responseFuture = getSubscriptionHistoryUseCase(
        GetSubscriptionHistoryParams(token: token, status: apiStatus),
      );
      await Future.wait([
        responseFuture,
        Future<void>.delayed(const Duration(seconds: 1)),
      ]);
      final response = await responseFuture;

      final filtered = apiStatus.isEmpty
          ? _applyFilter(response.subscriptions, event.status)
          : response.subscriptions;

      emit(
        SubscriptionHistoryLoaded(
          hasActiveSubscription: response.hasActiveSubscription,
          activeSubscription: response.activeSubscription,
          allSubscriptions: response.subscriptions,
          filteredSubscriptions: filtered,
          currentFilter: event.status,
          isRefreshing: false,
        ),
      );
    } catch (e) {
      log('❌ [SubscriptionHistoryBloc] Filter error (${event.status}): $e');
      emit(
        SubscriptionHistoryError(e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  Future<void> _onRefreshSubscriptionHistory(
    RefreshSubscriptionHistory event,
    Emitter<SubscriptionHistoryState> emit,
  ) async {
    if (state is SubscriptionHistoryLoaded) {
      emit((state as SubscriptionHistoryLoaded).copyWith(isRefreshing: true));
    }
    add(LoadSubscriptionHistory(token: event.token, silent: true));
  }

  List<DriverSubscriptionEntity> _applyFilter(
    List<DriverSubscriptionEntity> list,
    String status,
  ) {
    if (status == 'All') return list;
    return list.where((item) {
      final itemStatus = item.subscriptionStatus.toLowerCase();
      final target = status.toLowerCase();
      if (target == 'active') {
        return itemStatus == 'active' || itemStatus == 'successful';
      }
      return itemStatus == target;
    }).toList();
  }
}
