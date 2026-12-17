import 'dart:async';
import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/socket_service.dart';
import '../../data/datasources/trip_remote_data_source.dart';
import '../../domain/entities/check_radius_result.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/entities/trip_status_update_result.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../domain/usecases/check_trip_radius_usecase.dart';
import '../../domain/usecases/get_driver_bookings_usecase.dart';
import '../../domain/usecases/update_trip_status_usecase.dart';
import 'trip_event.dart';
import 'trip_state.dart';

class TripBloc extends Bloc<TripEvent, TripState> {
  final GetDriverBookingsUseCase? getDriverBookingsUseCase;
  final UpdateTripStatusUseCase? updateTripStatusUseCase;
  final CheckTripRadiusUseCase? checkTripRadiusUseCase;
  final TripRepository? tripRepository;
  final TripRemoteDataSource _remoteDataSource;
  final SocketService _socketService;
  final String? driverToken;

  StreamSubscription<void>? _connectedSubscription;
  StreamSubscription<dynamic>? _rideNewAvailableSubscription;
  StreamSubscription<dynamic>? _tripUpdatedSubscription;
  DateTime? _lastSocketRefresh;
  Timer? _checkRadiusTimer;
  bool _isCheckingRadius = false;
  final Set<String> _radiusAlertedBookings = <String>{};

  TripBloc({
    this.getDriverBookingsUseCase,
    this.updateTripStatusUseCase,
    this.checkTripRadiusUseCase,
    this.tripRepository,
    TripRemoteDataSource? remoteDataSource,
    SocketService? socketService,
    this.driverToken,
  })  : _remoteDataSource = remoteDataSource ?? TripRemoteDataSourceImpl(),
        _socketService = socketService ?? SocketService(),
        super(const TripState()) {
    on<LoadTripsEvent>(_onLoadTrips);
    on<RefreshTripsEvent>(_onRefreshTrips);
    on<FilterTripsEvent>(_onFilterTrips);
    on<SearchTripsEvent>(_onSearchTrips);
    on<UpdateTripStatusEvent>(_onUpdateTripStatus);
    on<DismissTripCompletionDialogEvent>(_onDismissTripCompletionDialog);
    on<RadiusCrossedEvent>(_onRadiusCrossed);
    on<DismissRadiusAlertEvent>(_onDismissRadiusAlert);

    _connectedSubscription = _socketService.onConnected.listen((_) {
      _triggerSilentRefresh();
    });
    _rideNewAvailableSubscription = _socketService.onRideNewAvailable.listen((
      _,
    ) {
      _triggerSilentRefresh();
    });
    _tripUpdatedSubscription = _socketService.onTripUpdated.listen((_) {
      _triggerSilentRefresh();
    });
  }

  void _triggerSilentRefresh() {
    final now = DateTime.now();
    if (_lastSocketRefresh != null &&
        now.difference(_lastSocketRefresh!).inMilliseconds < 800) {
      return;
    }
    _lastSocketRefresh = now;
    if (!isClosed) {
      add(LoadTripsEvent(token: driverToken, silent: true));
    }
  }

  @override
  Future<void> close() async {
    _stopCheckRadiusPolling();
    await _connectedSubscription?.cancel();
    await _rideNewAvailableSubscription?.cancel();
    await _tripUpdatedSubscription?.cancel();
    return super.close();
  }

  void _startCheckRadiusPolling({
    required String bookingId,
    String? token,
  }) {
    _stopCheckRadiusPolling();
    _executeCheckRadius(bookingId: bookingId, token: token);
    _checkRadiusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _executeCheckRadius(bookingId: bookingId, token: token),
    );
  }

  void _stopCheckRadiusPolling() {
    _checkRadiusTimer?.cancel();
    _checkRadiusTimer = null;
  }

  void _onRadiusCrossed(
    RadiusCrossedEvent event,
    Emitter<TripState> emit,
  ) {
    emit(state.copyWith(radiusAlertResult: event.result));
  }

  void _onDismissRadiusAlert(
    DismissRadiusAlertEvent event,
    Emitter<TripState> emit,
  ) {
    emit(state.copyWith(clearRadiusAlert: true));
  }

  Future<void> _executeCheckRadius({
    required String bookingId,
    String? token,
  }) async {
    if (isClosed || _isCheckingRadius) return;
    _isCheckingRadius = true;
    try {
      final coords = await _resolveCurrentCoordinates();
      if (coords.latitude == null || coords.longitude == null) return;

      CheckRadiusResult? result;
      if (checkTripRadiusUseCase != null) {
        result = await checkTripRadiusUseCase!(
          CheckTripRadiusParams(
            bookingId: bookingId,
            latitude: coords.latitude!,
            longitude: coords.longitude!,
            token: token,
          ),
        );
      } else if (tripRepository != null) {
        result = await tripRepository!.checkRadius(
          bookingId: bookingId,
          latitude: coords.latitude!,
          longitude: coords.longitude!,
          token: token,
        );
      } else {
        result = await _remoteDataSource.checkRadius(
          bookingId: bookingId,
          latitude: coords.latitude!,
          longitude: coords.longitude!,
          token: token,
        );
      }

      if (result != null &&
          result.crossedRadius &&
          !_radiusAlertedBookings.contains(bookingId) &&
          !isClosed) {
        _radiusAlertedBookings.add(bookingId);
        add(RadiusCrossedEvent(result));
      }
    } catch (e) {
      log('⚠️ [TripBloc] check-radius tick error: $e');
    } finally {
      _isCheckingRadius = false;
    }
  }

  String _bookingStatusForFilter(String filterType) {
    switch (filterType.trim().toLowerCase()) {
      case 'all':
      case '':
        return '';
      case 'upcoming':
        return 'upcoming';
      case 'completed':
        return 'completed';
      case 'cancelled':
        return 'cancelled';
      default:
        return filterType.trim().toLowerCase();
    }
  }

  Future<void> _onLoadTrips(
    LoadTripsEvent event,
    Emitter<TripState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(isLoading: true, clearError: true));
    }

    try {
      final token = event.token ?? driverToken;
      final bookingStatus =
          event.bookingStatus ?? _bookingStatusForFilter(state.filterType);
      final trips = await _fetchBookings(token, bookingStatus: bookingStatus);

      final filtered = bookingStatus.isEmpty
          ? _applyFilter(trips, state.filterType, state.searchQuery)
          : _applyFilter(trips, 'All', state.searchQuery);

      emit(
        state.copyWith(
          isLoading: false,
          trips: trips,
          filteredTrips: filtered,
          clearError: true,
        ),
      );
    } catch (e) {
      log('❌ [TripBloc] Failed to load trips: $e');
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onRefreshTrips(
    RefreshTripsEvent event,
    Emitter<TripState> emit,
  ) async {
    emit(state.copyWith(isRefreshing: true, clearError: true));

    try {
      final token = event.token ?? driverToken;
      final bookingStatus =
          event.bookingStatus ?? _bookingStatusForFilter(state.filterType);
      final trips = await _fetchBookings(token, bookingStatus: bookingStatus);

      final filtered = bookingStatus.isEmpty
          ? _applyFilter(trips, state.filterType, state.searchQuery)
          : _applyFilter(trips, 'All', state.searchQuery);

      emit(
        state.copyWith(
          isRefreshing: false,
          trips: trips,
          filteredTrips: filtered,
          clearError: true,
          clearLastCompletedTripResult: true,
        ),
      );
    } catch (e) {
      log('❌ [TripBloc] Failed to refresh trips: $e');
      emit(
        state.copyWith(
          isRefreshing: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onFilterTrips(
    FilterTripsEvent event,
    Emitter<TripState> emit,
  ) async {
    final bookingStatus = _bookingStatusForFilter(event.filterType);
    emit(
      state.copyWith(
        filterType: event.filterType,
        isLoading: true,
        clearError: true,
        clearLastCompletedTripResult: true,
      ),
    );

    try {
      final results = await Future.wait([
        _fetchBookings(
          driverToken,
          bookingStatus: bookingStatus,
        ),
        Future<void>.delayed(const Duration(seconds: 1)),
      ]);
      final trips = results[0] as List<TripEntity>;
      final filtered = bookingStatus.isEmpty
          ? _applyFilter(trips, event.filterType, state.searchQuery)
          : _applyFilter(trips, 'All', state.searchQuery);

      emit(
        state.copyWith(
          isLoading: false,
          filterType: event.filterType,
          trips: trips,
          filteredTrips: filtered,
          clearError: true,
        ),
      );
    } catch (e) {
      log('❌ [TripBloc] Failed to filter trips (${event.filterType}): $e');
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  void _onDismissTripCompletionDialog(
    DismissTripCompletionDialogEvent event,
    Emitter<TripState> emit,
  ) {
    emit(state.copyWith(clearLastCompletedTripResult: true));
  }

  void _onSearchTrips(
    SearchTripsEvent event,
    Emitter<TripState> emit,
  ) {
    final filtered = _applyFilter(
      state.trips,
      state.filterType,
      event.query,
    );
    emit(
      state.copyWith(
        searchQuery: event.query,
        filteredTrips: filtered,
      ),
    );
  }

  Future<List<TripEntity>> _fetchBookings(
    String? token, {
    String? bookingStatus,
  }) async {
    if (getDriverBookingsUseCase != null) {
      return await getDriverBookingsUseCase!(
        GetDriverBookingsParams(token: token, bookingStatus: bookingStatus),
      );
    }
    if (tripRepository != null) {
      return await tripRepository!.getDriverBookings(
        token: token,
        bookingStatus: bookingStatus,
      );
    }
    return await _remoteDataSource.getDriverBookings(
      token: token,
      bookingStatus: bookingStatus,
    );
  }

  List<TripEntity> _applyFilter(
    List<TripEntity> allTrips,
    String filterType,
    String searchQuery,
  ) {
    var result = allTrips;

    // Filter by tab
    if (filterType != 'All') {
      result = result.where((t) => t.status == filterType).toList();
    }

    // Filter by search query
    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      result = result.where((t) {
        final bookingId = t.bookingId.toLowerCase();
        final customer = t.customerName.toLowerCase();
        final pickup = t.pickupAddress.toLowerCase();
        final drop = t.dropAddress.toLowerCase();
        return bookingId.contains(query) ||
            customer.contains(query) ||
            pickup.contains(query) ||
            drop.contains(query);
      }).toList();
    }

    return result;
  }

  Future<({double? latitude, double? longitude})> _resolveCurrentCoordinates({
    double? providedLat,
    double? providedLng,
  }) async {
    if (providedLat != null && providedLng != null) {
      return (latitude: providedLat, longitude: providedLng);
    }
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        final lastKnown = await Geolocator.getLastKnownPosition();
        return (latitude: lastKnown?.latitude, longitude: lastKnown?.longitude);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        final lastKnown = await Geolocator.getLastKnownPosition();
        return (latitude: lastKnown?.latitude, longitude: lastKnown?.longitude);
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 4),
      );
      return (latitude: pos.latitude, longitude: pos.longitude);
    } catch (e) {
      log('⚠️ [TripBloc] Unable to fetch current GPS, falling back to last known: $e');
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        return (latitude: lastKnown?.latitude, longitude: lastKnown?.longitude);
      } catch (_) {
        return (latitude: null, longitude: null);
      }
    }
  }

  Future<void> _onUpdateTripStatus(
    UpdateTripStatusEvent event,
    Emitter<TripState> emit,
  ) async {
    emit(
      state.copyWith(
        updatingBookingId: event.bookingId,
        updatingAction: event.action,
        clearStatusMessages: true,
      ),
    );

    try {
      final token = event.token ?? driverToken;
      if (event.action == 'end') {
        _stopCheckRadiusPolling();
      }
      final coords = await _resolveCurrentCoordinates(
        providedLat: event.latitude,
        providedLng: event.longitude,
      );
      TripStatusUpdateResult result;
      if (updateTripStatusUseCase != null) {
        result = await updateTripStatusUseCase!(
          UpdateTripStatusParams(
            bookingId: event.bookingId,
            action: event.action,
            otp: event.otp,
            actualDistance: event.actualDistance,
            latitude: coords.latitude,
            longitude: coords.longitude,
            selfiePath: event.selfiePath,
            token: token,
          ),
        );
      } else if (tripRepository != null) {
        result = await tripRepository!.updateTripStatus(
          bookingId: event.bookingId,
          action: event.action,
          otp: event.otp,
          actualDistance: event.actualDistance,
          latitude: coords.latitude,
          longitude: coords.longitude,
          selfiePath: event.selfiePath,
          token: token,
        );
      } else {
        result = await _remoteDataSource.updateTripStatus(
          bookingId: event.bookingId,
          action: event.action,
          otp: event.otp,
          actualDistance: event.actualDistance,
          latitude: coords.latitude,
          longitude: coords.longitude,
          selfiePath: event.selfiePath,
          token: token,
        );
      }

      final newStatus = result.bookingStatus.isNotEmpty
          ? result.bookingStatus
          : (event.action == 'start'
              ? 'trip_started'
              : (event.action == 'end' ? 'trip_completed' : 'driver_arrived'));

      if (event.action == 'end') {
        _stopCheckRadiusPolling();
      } else {
        _startCheckRadiusPolling(bookingId: event.bookingId, token: token);
      }

      // Update the target trip at that index position without altering other items
      final updatedTrips = state.trips.map((trip) {
        final currentId =
            trip.bookingId.isNotEmpty ? trip.bookingId : trip.id;
        if (currentId == event.bookingId ||
            trip.bookingId == event.bookingId ||
            trip.id == event.bookingId) {
          return trip.copyWith(
            bookingStatus: newStatus,
            totalAmount: result.totalAmount ??
                (trip.totalAmount > 0 ? trip.totalAmount : trip.baseAmount),
            actualDistance: result.actualDistance ?? trip.actualDistance,
            tripStartedAt: result.tripStartedAt ?? trip.tripStartedAt,
            tripCompletedAt: result.tripCompletedAt ?? trip.tripCompletedAt,
          );
        }
        return trip;
      }).toList();

      final filtered = _applyFilter(
        updatedTrips,
        state.filterType,
        state.searchQuery,
      );

      emit(
        state.copyWith(
          clearUpdatingBookingId: true,
          trips: updatedTrips,
          filteredTrips: filtered,
          statusSuccessMessage: result.message.isNotEmpty
              ? result.message
              : (event.action == 'start'
                  ? 'OTP validated successfully. Trip started!'
                  : (event.action == 'end'
                      ? 'Trip completed successfully!'
                      : 'Status updated to reached (driver arrived)')),
          lastCompletedTripResult: event.action == 'end' ? result : null,
          clearStatusMessages: false,
        ),
      );
    } catch (e) {
      log('❌ [TripBloc] Failed to update trip status: $e');
      emit(
        state.copyWith(
          clearUpdatingBookingId: true,
          statusErrorMessage: e.toString().replaceFirst('Exception: ', ''),
          clearStatusMessages: false,
        ),
      );
    }
  }
}

