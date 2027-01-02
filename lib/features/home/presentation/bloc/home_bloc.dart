import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/common_charges_cache.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/services/firebase_messaging_service.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../data/datasources/available_rides_remote_data_source.dart';
import '../../domain/entities/available_ride_entity.dart';
import '../../domain/entities/common_charges_entity.dart';
import '../../domain/entities/d_to_d_booking_entity.dart';
import '../../domain/usecases/accept_ride_usecase.dart';
import '../../domain/usecases/cancel_expired_booking_usecase.dart';
import '../../domain/usecases/create_d_to_d_booking_usecase.dart';
import '../../domain/usecases/create_manual_ride_usecase.dart';
import '../../domain/usecases/get_common_charges_usecase.dart';
import '../../domain/usecases/reject_ride_usecase.dart';
import '../../domain/usecases/update_duty_status_usecase.dart';
import '../../domain/usecases/verify_d_to_d_booking_payment_usecase.dart';
import '../../../profile/domain/usecases/get_driver_profile_usecase.dart';
import '../../../profile/domain/usecases/open_whatsapp_helpline_usecase.dart';
import '../../../subscription/domain/usecases/get_subscription_plans_usecase.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final AvailableRidesRemoteDataSource remoteDataSource;
  final SocketService socketService;
  final String driverToken;
  final AcceptRideUseCase? acceptRideUseCase;
  final RejectRideUseCase? rejectRideUseCase;
  final CancelExpiredBookingUseCase? cancelExpiredBookingUseCase;
  final CreateManualRideUseCase createManualRideUseCase;
  final OpenWhatsAppHelplineUseCase openWhatsAppHelplineUseCase;
  final CreateDtoDBookingUseCase? createDtoDBookingUseCase;
  final VerifyDtoDBookingPaymentUseCase? verifyDtoDBookingPaymentUseCase;
  final GetCommonChargesUseCase? getCommonChargesUseCase;
  final UpdateDutyStatusUseCase? updateDutyStatusUseCase;
  final GetSubscriptionPlansUseCase? getSubscriptionPlansUseCase;
  final GetDriverProfileUseCase? getDriverProfileUseCase;

  StreamSubscription<void>? _connectedSubscription;
  StreamSubscription<dynamic>? _rideNewAvailableSubscription;
  StreamSubscription<List<CommonChargesEntity>>? _chargesChangedSubscription;
  DateTime? _lastRefreshTime;
  String? _lastPayload;
  final Set<String> _assignedRideIds = {};
  final Set<String> _ownCreatedBookingIds = {};
  final Set<String> _ownDriverIdentifiers = {};
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _lastSoundEventRideId;
  String? _activeAlertRideId;
  DateTime? _lastSoundPlayedTime;
  bool _isAudioInitialized = false;

  HomeBloc({
    required this.remoteDataSource,
    required this.socketService,
    required this.driverToken,
    this.acceptRideUseCase,
    this.rejectRideUseCase,
    this.cancelExpiredBookingUseCase,
    CreateManualRideUseCase? createManualRideUseCase,
    OpenWhatsAppHelplineUseCase? openWhatsAppHelplineUseCase,
    this.createDtoDBookingUseCase,
    this.verifyDtoDBookingPaymentUseCase,
    this.getCommonChargesUseCase,
    this.updateDutyStatusUseCase,
    this.getSubscriptionPlansUseCase,
    this.getDriverProfileUseCase,
  }) : createManualRideUseCase =
           createManualRideUseCase ?? const CreateManualRideUseCase(),
       openWhatsAppHelplineUseCase =
           openWhatsAppHelplineUseCase ?? OpenWhatsAppHelplineUseCase(),
       super(const HomeState()) {
    // 1. Register Bloc event handlers
    on<OpenWhatsAppSupportEvent>(_onOpenWhatsAppSupport);

    // 2. Register Bloc event handlers
    on<ToggleOnlineStatusEvent>(_onToggleOnlineStatus);
    on<LoadAvailableRidesEvent>(_onLoadAvailableRides);
    on<NewRideReceivedEvent>(_onNewRideReceived);
    on<RemoveRideEvent>(_onRemoveRide);
    on<ClearNewRideAlertEvent>(_onClearNewRideAlert);
    on<DeclineRideRequestEvent>(_onDeclineRideRequest);
    on<CancelExpiredRideEvent>(_onCancelExpiredRide);
    on<ClearRejectedRideEvent>(_onClearRejectedRide);
    on<AcceptRideEvent>(_onAcceptRide);
    on<ClearAcceptedRideEvent>(_onClearAcceptedRide);
    on<CreateManualRideEvent>(_onCreateManualRide);
    on<CreateDtoDBookingEvent>(_onCreateDtoDBooking);
    on<ClearDtoDBookingStatusEvent>(_onClearDtoDBookingStatus);
    on<VerifyDtoDBookingPaymentEvent>(_onVerifyDtoDBookingPayment);
    on<ResetDtoDBookingPaymentVerificationEvent>(
      _onResetDtoDBookingPaymentVerification,
    );
    on<LoadCommonChargesEvent>(_onLoadCommonCharges);
    on<CommonChargesUpdatedFromCacheEvent>((event, emit) {
      final updated = event.charges.whereType<CommonChargesEntity>().toList();
      if (updated.isNotEmpty) {
        emit(
          state.copyWith(
            commonChargesList: updated,
            clearCommonChargesError: true,
          ),
        );
      }
    });
    on<LoadSubscriptionStatusEvent>(_onLoadSubscriptionStatus);
    on<ClearHomeErrorEvent>(
      (event, emit) => emit(state.copyWith(clearError: true)),
    );

    // 3. Listen to socket connection / reconnection
    _connectedSubscription = socketService.onConnected.listen((_) {
      if (state.isOnline) {
        log(
          '🔄 [HomeBloc] Socket connected/reconnected while online. Refreshing home page.',
        );
        add(const LoadAvailableRidesEvent(silent: true));
      }
    });

    // 4. Listen to onRideNewAvailable stream from SocketService
    _rideNewAvailableSubscription = socketService.onRideNewAvailable.listen((
      data,
    ) {
      if (state.isOnline && state.isVerified && state.hasActiveSubscription) {
        log('🚗 [HomeBloc] "ride:new_available" stream received: $data');
        _handleRideNewAvailable(data);
      }
    });

    // 4b. Listen to live CommonChargesCache updates (triggered via socket)
    _chargesChangedSubscription = CommonChargesCache.instance.onChargesChanged
        .listen((charges) {
          if (!isClosed && charges.isNotEmpty) {
            add(CommonChargesUpdatedFromCacheEvent(charges));
          }
        });

    // 5. Pre-initialize audio player context for immediate foreground playback
    unawaited(_ensureAudioInitialized());
    _populateOwnIdentifiersFromToken(driverToken);
  }

  void _populateOwnIdentifiersFromToken(String token) {
    if (token.trim().isEmpty) return;
    try {
      final clean = token
          .replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '')
          .trim();
      final parts = clean.split('.');
      if (parts.length == 3) {
        final normalized = base64Url.normalize(parts[1]);
        final payloadJson = utf8.decode(base64Url.decode(normalized));
        final decoded = jsonDecode(payloadJson);
        if (decoded is Map) {
          for (final key in const ['id', '_id', 'driverId', 'userId', 'phone']) {
            final v = decoded[key]?.toString().trim() ?? '';
            if (v.isNotEmpty) _ownDriverIdentifiers.add(v);
          }
        }
      }
    } catch (_) {}
  }

  bool _isOwnRideMap(Map<String, dynamic> rideMap) {
    final rideId =
        (rideMap['id'] ?? rideMap['_id'] ?? rideMap['bookingMongoId'] ?? '')
            .toString()
            .trim();
    final bookingId =
        (rideMap['bookingId'] ?? rideMap['booking_id'] ?? '').toString().trim();
    if ((rideId.isNotEmpty && _ownCreatedBookingIds.contains(rideId)) ||
        (bookingId.isNotEmpty && _ownCreatedBookingIds.contains(bookingId))) {
      return true;
    }

    if (_ownDriverIdentifiers.isEmpty) return false;

    final isD2D = rideMap['isDriverToDriver'] == true ||
        rideMap['is_driver_to_driver'] == true ||
        rideMap['sourceDriverDetails'] is Map ||
        rideMap['sourceDriver'] is Map ||
        rideMap['sourceDriverId'] != null;

    for (final key in const ['sourceDriverId', 'createdBy', 'bookedBy']) {
      final v = rideMap[key]?.toString().trim() ?? '';
      if (v.isNotEmpty && _ownDriverIdentifiers.contains(v)) return true;
    }

    for (final nestedKey in const ['sourceDriverDetails', 'sourceDriver']) {
      if (rideMap[nestedKey] is Map) {
        final m = rideMap[nestedKey] as Map;
        for (final k in const ['_id', 'id', 'driverId', 'phone']) {
          final v = m[k]?.toString().trim() ?? '';
          if (v.isNotEmpty && _ownDriverIdentifiers.contains(v)) return true;
        }
      }
    }

    if (isD2D && rideMap['userDetails'] is Map) {
      final m = rideMap['userDetails'] as Map;
      for (final k in const ['_id', 'id', 'driverId', 'phone']) {
        final v = m[k]?.toString().trim() ?? '';
        if (v.isNotEmpty && _ownDriverIdentifiers.contains(v)) return true;
      }
    }
    return false;
  }

  bool _isOwnCreatedRide(AvailableRideEntity ride) {
    if ((ride.id.isNotEmpty && _ownCreatedBookingIds.contains(ride.id)) ||
        (ride.bookingId.isNotEmpty &&
            _ownCreatedBookingIds.contains(ride.bookingId))) {
      return true;
    }
    if (_ownDriverIdentifiers.isEmpty) return false;

    final src = ride.sourceDriverDetails;
    if (src != null) {
      for (final k in const ['_id', 'id', 'driverId', 'phone']) {
        final v = src[k]?.toString().trim() ?? '';
        if (v.isNotEmpty && _ownDriverIdentifiers.contains(v)) return true;
      }
    }

    if (ride.isDriverToDriver) {
      if (ride.riderPhone.isNotEmpty &&
          _ownDriverIdentifiers.contains(ride.riderPhone.trim())) {
        return true;
      }
      if (ride.riderCustId.isNotEmpty &&
          _ownDriverIdentifiers.contains(ride.riderCustId.trim())) {
        return true;
      }
      final u = ride.userDetails;
      if (u != null) {
        for (final k in const ['_id', 'id', 'driverId', 'phone']) {
          final v = u[k]?.toString().trim() ?? '';
          if (v.isNotEmpty && _ownDriverIdentifiers.contains(v)) return true;
        }
      }
    }
    return false;
  }

  void _attachSocketListener() {}

  void _detachSocketListener() {}

  /// Handles incoming 'ride:new_available' socket event.
  /// Refreshes the driver app home page so up-to-date rides are displayed.
  void _handleRideNewAvailable(dynamic data) {
    // 1. Debounce only exact duplicate payloads within 1.5s
    final payloadStr = data?.toString() ?? '';
    final now = DateTime.now();
    if (payloadStr.isNotEmpty &&
        _lastPayload == payloadStr &&
        _lastRefreshTime != null &&
        now.difference(_lastRefreshTime!).inMilliseconds < 1500) {
      log('⏱️ [HomeBloc] Duplicate identical "ride:new_available" ignored');
      return;
    }
    _lastPayload = payloadStr;
    _lastRefreshTime = now;

    log(
      '🚗 [HomeBloc] "ride:new_available" event detected! Refreshing home page...',
    );

    // 2. If payload contains a ride entity or assignment status, process it
    if (data != null) {
      try {
        dynamic parsed = data;
        if (parsed is String) {
          try {
            parsed = jsonDecode(parsed);
          } catch (_) {}
        }

        if (parsed is Map) {
          Map<String, dynamic>? rideMap;
          if (parsed['ride'] is Map) {
            rideMap = Map<String, dynamic>.from(parsed['ride']);
          } else if (parsed['booking'] is Map) {
            rideMap = Map<String, dynamic>.from(parsed['booking']);
          } else if (parsed['data'] is Map) {
            final inner = parsed['data'] as Map;
            if (inner['ride'] is Map) {
              rideMap = Map<String, dynamic>.from(inner['ride']);
            } else if (inner['booking'] is Map) {
              rideMap = Map<String, dynamic>.from(inner['booking']);
            } else {
              rideMap = Map<String, dynamic>.from(inner);
            }
          } else if (parsed['id'] != null ||
              parsed['_id'] != null ||
              parsed['bookingId'] != null ||
              parsed['booking_id'] != null ||
              parsed['rideId'] != null) {
            rideMap = Map<String, dynamic>.from(parsed);
          }

          if (rideMap != null) {
            // Check status: if ride is already assigned, accepted, or completed, remove it!
            final status =
                (rideMap['status'] ??
                        rideMap['bookingStatus'] ??
                        rideMap['booking_status'] ??
                        '')
                    .toString()
                    .toLowerCase();

            final isUnavailable =
                status == 'driver_assigned' ||
                status == 'accepted' ||
                status == 'assigned' ||
                status == 'completed' ||
                status == 'cancelled' ||
                status == 'canceled' ||
                status == 'in_progress' ||
                status == 'started' ||
                status == 'declined' ||
                status == 'rejected';

            final rideId =
                rideMap['id']?.toString() ??
                rideMap['_id']?.toString() ??
                rideMap['bookingMongoId']?.toString() ??
                '';
            final bookingId =
                rideMap['bookingId']?.toString() ??
                rideMap['booking_id']?.toString() ??
                '';

            if (isUnavailable) {
              log(
                '🚫 [HomeBloc] Ride is no longer available ($status). Removing from home: id=$rideId, bookingId=$bookingId',
              );
              if (rideId.isNotEmpty) _assignedRideIds.add(rideId);
              if (bookingId.isNotEmpty) _assignedRideIds.add(bookingId);
              add(RemoveRideEvent(rideId: rideId, bookingId: bookingId));
              return;
            }

            if ((rideId.isNotEmpty && _assignedRideIds.contains(rideId)) ||
                (bookingId.isNotEmpty && _assignedRideIds.contains(bookingId))) {
              log(
                '⏭️ [HomeBloc] Ignoring already-processed ride event: id=$rideId, bookingId=$bookingId',
              );
              return;
            }

            if (_isOwnRideMap(rideMap)) {
              log(
                '🚫 [HomeBloc] Ignoring own D-to-D booking request: id=$rideId, bookingId=$bookingId',
              );
              if (rideId.isNotEmpty) _ownCreatedBookingIds.add(rideId);
              if (bookingId.isNotEmpty) _ownCreatedBookingIds.add(bookingId);
              return;
            }

            // Genuinely available new ride: play sound and add to state
            unawaited(
              _playNotificationSound(
                rideId: rideId.isNotEmpty ? rideId : bookingId,
              ),
            );

            final ride = AvailableRideEntity.fromJson(rideMap);
            if (ride.id.isNotEmpty || ride.bookingId.isNotEmpty) {
              log(
                '✨ [HomeBloc] Instant new ride alert from socket payload: ${ride.id.isNotEmpty ? ride.id : ride.bookingId}',
              );
              add(NewRideReceivedEvent(ride));
              try {
                FirebaseMessagingService().showNotification(
                  title: '🚗 New Ride Available!',
                  body: ride.pickupAddress.isNotEmpty
                      ? 'Pickup: ${ride.pickupAddress}'
                      : 'A new ride request is ready to accept.',
                  payload: 'ride_request',
                );
              } catch (_) {}
            }
          } else {
            // Socket emitted a new-ride signal without full ride payload; still play sound
            unawaited(_playNotificationSound());
          }
        } else {
          unawaited(_playNotificationSound());
        }
      } catch (e) {
        log('ℹ️ [HomeBloc] Non-critical error parsing payload ride: $e');
      }
    } else {
      unawaited(_playNotificationSound());
    }

    // 3. Always refresh available rides from API so the home page is 100% up-to-date
    add(const LoadAvailableRidesEvent(silent: true));
  }

  /// Initializes audio context and loop/volume settings once before playback.
  Future<void> _ensureAudioInitialized() async {
    if (_isAudioInitialized || isClosed) return;
    try {
      await _audioPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.notificationRingtone,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      _isAudioInitialized = true;
    } catch (e) {
      log('ℹ️ [HomeBloc] Audio initialization skipped/failed: $e');
    }
  }

  /// Plays looping notification sound for a new ride until accepted/rejected or timeout.
  Future<void> _playNotificationSound({String? rideId}) async {
    try {
      if (isClosed ||
          !state.isOnline ||
          !state.isVerified ||
          !state.hasActiveSubscription) {
        return;
      }

      final now = DateTime.now();
      // Guard against rapid duplicate playback within 1 second
      if (_lastSoundPlayedTime != null &&
          now.difference(_lastSoundPlayedTime!).inMilliseconds < 1000) {
        return;
      }

      // Prevent duplicate restart for the same ride ID
      if (rideId != null &&
          rideId.isNotEmpty &&
          rideId == _lastSoundEventRideId) {
        return;
      }

      if (rideId != null && rideId.isNotEmpty) {
        _lastSoundEventRideId = rideId;
        _activeAlertRideId = rideId;
      }
      _lastSoundPlayedTime = now;

      await _ensureAudioInitialized();
      if (isClosed ||
          !state.isOnline ||
          !state.isVerified ||
          !state.hasActiveSubscription) {
        return;
      }

      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(AssetSource('sounds/notification.mp3'));
    } catch (e) {
      log('ℹ️ [HomeBloc] Notification sound skipped/failed: $e');
    }
  }

  /// Stops any active ride alert sound.
  Future<void> _stopNotificationSound({String? onlyIfRideId}) async {
    if (onlyIfRideId != null &&
        onlyIfRideId.isNotEmpty &&
        _activeAlertRideId != null &&
        _activeAlertRideId!.isNotEmpty &&
        onlyIfRideId != _activeAlertRideId) {
      return;
    }

    _activeAlertRideId = null;

    if (isClosed) return;
    try {
      await _audioPlayer.stop();
    } catch (e) {
      log('ℹ️ [HomeBloc] Error stopping notification sound: $e');
    }
  }

  /// Returns true if two ride entities represent the same booking.
  bool _isSameRide(AvailableRideEntity a, AvailableRideEntity b) {
    if (a.id.isNotEmpty && b.id.isNotEmpty && a.id == b.id) return true;
    if (a.bookingId.isNotEmpty &&
        b.bookingId.isNotEmpty &&
        a.bookingId == b.bookingId) {
      return true;
    }
    if (a.id.isNotEmpty && b.bookingId.isNotEmpty && a.id == b.bookingId) {
      return true;
    }
    if (a.bookingId.isNotEmpty && b.id.isNotEmpty && a.bookingId == b.id) {
      return true;
    }
    return false;
  }

  /// Checks if a ride matches a given identifier (either id or bookingId).
  bool _matchesRideId(AvailableRideEntity r, String id) {
    if (id.isEmpty) return false;
    return r.id == id || r.bookingId == id;
  }

  /// Removes any duplicate ride entries based on booking and ride IDs.
  List<AvailableRideEntity> _deduplicateRides(List<AvailableRideEntity> rides) {
    final List<AvailableRideEntity> unique = [];
    for (final ride in rides) {
      if (!unique.any((existing) => _isSameRide(existing, ride))) {
        unique.add(ride);
      }
    }
    return unique;
  }

  String _resolveTokenSync([String? token]) {
    final clean = LocalStorageService.cleanToken(token ?? driverToken);
    if (clean.isNotEmpty) return clean;
    return LocalStorageService.currentToken ?? '';
  }

  Future<String> _resolveToken([String? token]) async {
    final clean = LocalStorageService.cleanToken(token ?? driverToken);
    if (clean.isNotEmpty) return clean;
    return await LocalStorageService.getOrCollectToken();
  }

  Future<void> _onToggleOnlineStatus(
    ToggleOnlineStatusEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isTogglingDutyStatus) return;
    final nextOnline = event.forceStatus ?? !state.isOnline;

    emit(state.copyWith(isTogglingDutyStatus: true, clearError: true));

    if (nextOnline) {
      final token = await _resolveToken();

      // Sync duty status with backend
      if (updateDutyStatusUseCase != null) {
        try {
          await updateDutyStatusUseCase!(
            UpdateDutyStatusParams(isOnline: true, token: token),
          );
        } catch (e) {
          log('❌ [HomeBloc] Failed to update duty status (online): $e');
          if (event.forceStatus == null) {
            emit(
              state.copyWith(
                isOnline: false,
                isLoadingRides: false,
                isTogglingDutyStatus: false,
                errorMessage: e.toString().replaceFirst('Exception: ', ''),
              ),
            );
            return;
          }
        }
      }

      emit(
        state.copyWith(
          isOnline: true,
          isLoadingRides: true,
          isTogglingDutyStatus: false,
          clearError: true,
        ),
      );

      // Connect or attach socket listener
      if (socketService.isConnected) {
        _attachSocketListener();
      } else {
        socketService.connectWithToken(token);
        _attachSocketListener();
      }

      // Initial API load & subscription check
      add(const LoadAvailableRidesEvent(silent: false));
      add(LoadSubscriptionStatusEvent(token: token));
    } else {
      final token = await _resolveToken();

      if (updateDutyStatusUseCase != null) {
        try {
          await updateDutyStatusUseCase!(
            UpdateDutyStatusParams(isOnline: false, token: token),
          );
        } catch (e) {
          log('❌ [HomeBloc] Failed to update duty status (offline): $e');
          emit(
            state.copyWith(
              isTogglingDutyStatus: false,
              errorMessage: e.toString().replaceFirst('Exception: ', ''),
            ),
          );
          return;
        }
      }

      _detachSocketListener();
      unawaited(_stopNotificationSound());
      emit(
        state.copyWith(
          isOnline: false,
          isLoadingRides: false,
          isTogglingDutyStatus: false,
          availableRides: const [],
          clearNewRideAlert: true,
        ),
      );
    }
  }

  Future<void> _onLoadAvailableRides(
    LoadAvailableRidesEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (!state.isOnline) return;
    if (!state.isCheckingSubscription && !state.isVerified) {
      unawaited(_stopNotificationSound());
      emit(
        state.copyWith(
          isLoadingRides: false,
          availableRides: const [],
          clearNewRideAlert: true,
        ),
      );
      return;
    }

    if (!event.silent && state.availableRides.isEmpty) {
      emit(state.copyWith(isLoadingRides: true, clearError: true));
    }

    try {
      final token = await _resolveToken();

      final apiRides = await remoteDataSource.fetchAvailableRides(token);

      // Merge API rides with current valid socket rides without duplicates.
      // Filter out any rides that are in _assignedRideIds or marked unavailable.
      final List<AvailableRideEntity> combined = [];

      // 1. Authoritative rides from API
      for (final r in apiRides) {
        final st = r.bookingStatus.toLowerCase();
        final isTaken =
            _isOwnCreatedRide(r) ||
            _assignedRideIds.contains(r.id) ||
            _assignedRideIds.contains(r.bookingId) ||
            st == 'driver_assigned' ||
            st == 'accepted' ||
            st == 'completed' ||
            st == 'cancelled' ||
            st == 'rejected' ||
            st == 'declined';
        if (!isTaken && !combined.any((existing) => _isSameRide(existing, r))) {
          combined.add(r);
        }
      }

      // 2. Keep recently received socket/state rides not yet indexed in API
      for (final r in state.availableRides) {
        final st = r.bookingStatus.toLowerCase();
        final isTaken =
            _isOwnCreatedRide(r) ||
            _assignedRideIds.contains(r.id) ||
            _assignedRideIds.contains(r.bookingId) ||
            st == 'driver_assigned' ||
            st == 'accepted' ||
            st == 'completed' ||
            st == 'cancelled' ||
            st == 'rejected' ||
            st == 'declined';
        if (!isTaken && !combined.any((existing) => _isSameRide(existing, r))) {
          combined.add(r);
        }
      }

      final combinedRides = _deduplicateRides(combined);

      // Check if there are newly added rides compared to previous state
      AvailableRideEntity? newAlert = state.newRideAlert;

      // Find any newly arrived ride to trigger the alert
      for (final ride in combinedRides) {
        final wasPresent = state.availableRides.any(
          (r) => _isSameRide(r, ride),
        );
        if (!wasPresent) {
          newAlert = ride;
          break;
        }
      }

      // If no alert is currently active and rides are available, show the newest
      if (newAlert == null && combinedRides.isNotEmpty) {
        newAlert = combinedRides.first;
      }

      // If the current alert ride is no longer in the list, clear or update it
      if (newAlert != null &&
          !combinedRides.any((r) => _isSameRide(r, newAlert!))) {
        newAlert = combinedRides.isNotEmpty ? combinedRides.first : null;
      }

      emit(
        state.copyWith(
          isLoadingRides: false,
          availableRides: combinedRides,
          newRideAlert: newAlert,
          clearNewRideAlert: newAlert == null,
          clearError: true,
        ),
      );
    } catch (e) {
      log('❌ [HomeBloc] Error loading available rides: $e');
      emit(
        state.copyWith(
          isLoadingRides: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  void _onRemoveRide(RemoveRideEvent event, Emitter<HomeState> emit) {
    log(
      '🗑️ [HomeBloc] Removing ride from available list: id=${event.rideId}, bookingId=${event.bookingId}',
    );
    final updatedList = state.availableRides.where((r) {
      if (event.rideId.isNotEmpty && _matchesRideId(r, event.rideId)) {
        return false;
      }
      if (event.bookingId != null &&
          event.bookingId!.isNotEmpty &&
          _matchesRideId(r, event.bookingId!)) {
        return false;
      }
      return true;
    }).toList();

    final clearAlert =
        (event.rideId.isNotEmpty &&
            state.newRideAlert != null &&
            _matchesRideId(state.newRideAlert!, event.rideId)) ||
        (event.bookingId != null &&
            event.bookingId!.isNotEmpty &&
            state.newRideAlert != null &&
            _matchesRideId(state.newRideAlert!, event.bookingId!));

    if (clearAlert || updatedList.isEmpty) {
      unawaited(_stopNotificationSound());
    } else if (event.rideId.isNotEmpty) {
      unawaited(_stopNotificationSound(onlyIfRideId: event.rideId));
    }

    emit(
      state.copyWith(
        availableRides: _deduplicateRides(updatedList),
        clearNewRideAlert: clearAlert,
        newRideAlert: clearAlert ? null : state.newRideAlert,
      ),
    );
  }

  void _onNewRideReceived(NewRideReceivedEvent event, Emitter<HomeState> emit) {
    if (_isOwnCreatedRide(event.ride)) return;

    final existingIndex = state.availableRides.indexWhere(
      (r) => _isSameRide(r, event.ride),
    );

    if (existingIndex == -1) {
      // New ride: insert at top and trigger alert banner
      final updatedList = _deduplicateRides([
        event.ride,
        ...state.availableRides,
      ]);
      emit(
        state.copyWith(
          isOnline: true,
          availableRides: updatedList,
          newRideAlert: event.ride,
        ),
      );
    } else {
      // Existing ride: replace in place without re-triggering alert
      final updatedList = List<AvailableRideEntity>.from(state.availableRides);
      updatedList[existingIndex] = event.ride;
      final deduplicated = _deduplicateRides(updatedList);
      emit(state.copyWith(isOnline: true, availableRides: deduplicated));
    }
  }

  void _onClearNewRideAlert(
    ClearNewRideAlertEvent event,
    Emitter<HomeState> emit,
  ) {
    unawaited(_stopNotificationSound());
    emit(state.copyWith(clearNewRideAlert: true));
  }

  Future<void> _onDeclineRideRequest(
    DeclineRideRequestEvent event,
    Emitter<HomeState> emit,
  ) async {
    // If an accept or decline is already in-flight, ignore concurrent taps
    if (state.isAcceptingRide || state.isDecliningRide) return;

    unawaited(_stopNotificationSound());

    emit(
      state.copyWith(
        decliningRideId: event.rideId,
        clearError: true,
        clearRejectedRide: true,
      ),
    );

    try {
      final token = await _resolveToken();

      final rejected = rejectRideUseCase != null
          ? await rejectRideUseCase!(
              RejectRideParams(
                rideId: event.rideId,
                token: token,
                reason: event.reason,
              ),
            )
          : await remoteDataSource.rejectRide(
              rideId: event.rideId,
              token: token,
              reason: event.reason,
            );

      // Remove the declined ride from availableRides list
      final updatedList = state.availableRides
          .where((r) => !_matchesRideId(r, event.rideId))
          .toList();
      final clearAlert =
          state.newRideAlert != null &&
          _matchesRideId(state.newRideAlert!, event.rideId);

      emit(
        state.copyWith(
          clearDecliningRideId: true,
          rejectedRide: rejected,
          availableRides: _deduplicateRides(updatedList),
          clearNewRideAlert: clearAlert,
          clearError: true,
        ),
      );
    } catch (e) {
      log('❌ [HomeBloc] Failed to decline ride: $e');
      emit(
        state.copyWith(
          clearDecliningRideId: true,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onCancelExpiredRide(
    CancelExpiredRideEvent event,
    Emitter<HomeState> emit,
  ) async {
    unawaited(_stopNotificationSound());
    try {
      final token = await _resolveToken();
      if (cancelExpiredBookingUseCase != null) {
        await cancelExpiredBookingUseCase!(
          CancelExpiredBookingParams(
            rideId: event.rideId,
            token: token,
            reason: event.reason,
          ),
        );
      } else {
        await remoteDataSource.cancelExpiredBooking(
          rideId: event.rideId,
          token: token,
          reason: event.reason,
        );
      }
    } catch (e) {
      log('⚠️ [HomeBloc] Auto-cancel expired booking failed: $e');
    }

    final updatedList = state.availableRides
        .where((r) => !_matchesRideId(r, event.rideId))
        .toList();
    final clearAlert =
        state.newRideAlert != null &&
        _matchesRideId(state.newRideAlert!, event.rideId);

    emit(
      state.copyWith(
        availableRides: _deduplicateRides(updatedList),
        clearNewRideAlert: clearAlert,
      ),
    );
  }

  void _onClearRejectedRide(
    ClearRejectedRideEvent event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(clearRejectedRide: true));
  }

  Future<void> _onAcceptRide(
    AcceptRideEvent event,
    Emitter<HomeState> emit,
  ) async {
    // If an accept or decline is already in-flight, ignore concurrent taps
    if (state.isAcceptingRide || state.isDecliningRide) return;

    unawaited(_stopNotificationSound());

    emit(state.copyWith(acceptingRideId: event.rideId, clearError: true));

    try {
      final token = await _resolveToken();

      final accepted = acceptRideUseCase != null
          ? await acceptRideUseCase!(
              AcceptRideParams(rideId: event.rideId, token: token),
            )
          : await remoteDataSource.acceptRide(
              rideId: event.rideId,
              token: token,
            );

      // Remove the accepted ride from availableRides list
      final updatedList = state.availableRides
          .where((r) => !_matchesRideId(r, event.rideId))
          .toList();
      final clearAlert =
          state.newRideAlert != null &&
          _matchesRideId(state.newRideAlert!, event.rideId);

      emit(
        state.copyWith(
          clearAcceptingRideId: true,
          acceptedRide: accepted,
          availableRides: _deduplicateRides(updatedList),
          clearNewRideAlert: clearAlert,
          clearError: true,
        ),
      );

      socketService.notifyTripUpdated({
        'rideId': event.rideId,
        'status': 'accepted',
      });
    } catch (e) {
      log('❌ [HomeBloc] Failed to accept ride: $e');
      final updatedList = state.availableRides
          .where((r) => !_matchesRideId(r, event.rideId))
          .toList();
      final clearAlert =
          state.newRideAlert != null &&
          _matchesRideId(state.newRideAlert!, event.rideId);

      final rawMessage = e is ServerException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      final lowerMsg = rawMessage.toLowerCase();
      final isAlreadyTaken =
          lowerMsg.contains('already') || lowerMsg.contains('409');
      final errorMessage = isAlreadyTaken
          ? 'This ride has already been accepted by another driver.'
          : rawMessage;

      emit(
        state.copyWith(
          clearAcceptingRideId: true,
          availableRides: _deduplicateRides(updatedList),
          clearNewRideAlert: clearAlert,
          errorMessage: errorMessage,
        ),
      );

      if (isAlreadyTaken && state.isOnline && !isClosed) {
        add(const LoadAvailableRidesEvent());
      }
    }
  }

  void _onClearAcceptedRide(
    ClearAcceptedRideEvent event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(clearAcceptedRide: true));
  }

  void _onCreateManualRide(
    CreateManualRideEvent event,
    Emitter<HomeState> emit,
  ) {
    final newRide = createManualRideUseCase(
      userName: event.userName,
      mobileNumber: event.mobileNumber,
      fromAddress: event.fromAddress,
      toAddress: event.toAddress,
      price: event.price,
      dateTime: event.dateTime,
      pickupLat: event.pickupLat,
      pickupLng: event.pickupLng,
      dropLat: event.dropLat,
      dropLng: event.dropLng,
      serviceType: event.serviceType,
      tripType: event.tripType,
      duration: event.duration,
      vehicleType: event.vehicleType,
    );

    final updatedRides = _deduplicateRides([newRide, ...state.availableRides]);
    emit(state.copyWith(availableRides: updatedRides, newRideAlert: newRide));
  }

  Future<void> _onCreateDtoDBooking(
    CreateDtoDBookingEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(
      state.copyWith(
        isSubmittingDtoDBooking: true,
        clearDtoDBookingError: true,
        clearDtoDBookingSuccess: true,
      ),
    );

    final effectiveToken = await _resolveToken(event.token);

    try {
      log(
        '🚕 [HomeBloc] Initiating D-to-D booking creation via Clean Architecture...',
      );
      final DtoDBookingEntity result;
      if (createDtoDBookingUseCase != null) {
        result = await createDtoDBookingUseCase!(
          request: event.request,
          token: effectiveToken,
        );
      } else {
        result = await remoteDataSource.createDtoDBooking(
          request: event.request,
          token: effectiveToken,
        );
      }

      if (result.id.isNotEmpty) _ownCreatedBookingIds.add(result.id);
      if (result.bookingId.isNotEmpty) {
        _ownCreatedBookingIds.add(result.bookingId);
      }

      log(
        '✅ [HomeBloc] D-to-D booking successfully created: bookingId=${result.bookingId}, id=${result.id}',
      );

      emit(
        state.copyWith(
          isSubmittingDtoDBooking: false,
          dtoDBookingSuccess: result,
        ),
      );

      event.onSuccess?.call(result);

      // Refresh available rides silently so newly created bookings appear on home feed
      add(const LoadAvailableRidesEvent(silent: true));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      log('❌ [HomeBloc] Failed to create D-to-D booking: $errorMsg');

      emit(
        state.copyWith(
          isSubmittingDtoDBooking: false,
          dtoDBookingError: errorMsg,
        ),
      );

      event.onError?.call(errorMsg);
    }
  }

  Future<void> _onVerifyDtoDBookingPayment(
    VerifyDtoDBookingPaymentEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(
      state.copyWith(
        isVerifyingDtoDPayment: true,
        dtoDPaymentVerified: false,
        clearDtoDPaymentVerifyError: true,
      ),
    );

    final effectiveToken = await _resolveToken(event.token);

    try {
      final Map<String, dynamic> result;
      if (verifyDtoDBookingPaymentUseCase != null) {
        result = await verifyDtoDBookingPaymentUseCase!(
          bookingId: event.bookingId,
          razorpayOrderId: event.razorpayOrderId,
          razorpayPaymentId: event.razorpayPaymentId,
          razorpaySignature: event.razorpaySignature,
          token: effectiveToken,
        );
      } else {
        result = await remoteDataSource.verifyDtoDBookingPayment(
          bookingId: event.bookingId,
          razorpayOrderId: event.razorpayOrderId,
          razorpayPaymentId: event.razorpayPaymentId,
          razorpaySignature: event.razorpaySignature,
          token: effectiveToken,
        );
      }

      emit(
        state.copyWith(
          isVerifyingDtoDPayment: false,
          dtoDPaymentVerified: true,
          dtoDPaymentVerifyResponse: result,
        ),
      );
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      log('❌ [HomeBloc] D-to-D payment verification failed: $errorMsg');
      emit(
        state.copyWith(
          isVerifyingDtoDPayment: false,
          dtoDPaymentVerified: false,
          dtoDPaymentVerifyError: errorMsg,
        ),
      );
    }
  }

  void _onResetDtoDBookingPaymentVerification(
    ResetDtoDBookingPaymentVerificationEvent event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(
        isVerifyingDtoDPayment: false,
        dtoDPaymentVerified: false,
        clearDtoDPaymentVerifyError: true,
        clearDtoDPaymentVerifyResponse: true,
      ),
    );
  }

  void _onClearDtoDBookingStatus(
    ClearDtoDBookingStatusEvent event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(
        clearDtoDBookingError: true,
        clearDtoDBookingSuccess: true,
      ),
    );
  }

  Future<void> _onOpenWhatsAppSupport(
    OpenWhatsAppSupportEvent event,
    Emitter<HomeState> emit,
  ) async {
    try {
      await openWhatsAppHelplineUseCase.execute(message: event.message);
    } catch (e) {
      log('❌ [HomeBloc] Failed to launch WhatsApp helpline: $e');
    }
  }

  Future<void> _onLoadCommonCharges(
    LoadCommonChargesEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (!event.silent) {
      emit(
        state.copyWith(
          isLoadingCommonCharges: true,
          clearCommonChargesError: true,
        ),
      );
    }
    log(
      '🚀 [HomeBloc] Loading common charges from ${ApiEndpoints.commonCharges}',
    );
    try {
      final charges =
          await (getCommonChargesUseCase?.call(
                token: event.token ?? driverToken,
                forceRefresh: event.forceRefresh,
              ) ??
              Future.value(<CommonChargesEntity>[]));

      log(
        '✅ [HomeBloc] Common charges loaded successfully: ${charges.length} record(s) found',
      );
      if (charges.isNotEmpty) {
        final c = charges.first;
        log(
          '📊 [HomeBloc] Local OneWay morning: ₹${c.local?.oneWay?.morningHours?.driverPrice} (driver) / ₹${c.local?.oneWay?.morningHours?.customerPrice} (customer)',
        );
        log(
          '📊 [HomeBloc] Outstation OneWay: ₹${c.outstation?.oneWay?.driverPrice} (driver) / ₹${c.outstation?.oneWay?.customerPrice} (customer)',
        );
        if (c.local?.oneWay?.returnVehicles.isNotEmpty ?? false) {
          log(
            '🚌 [HomeBloc] Local OneWay Return Vehicles: ${c.local?.oneWay?.returnVehicles}',
          );
        }
        if (c.outstation?.oneWay?.returnVehicles.isNotEmpty ?? false) {
          log(
            '🚆 [HomeBloc] Outstation OneWay Return Vehicles: ${c.outstation?.oneWay?.returnVehicles}',
          );
        }
      }

      emit(
        state.copyWith(
          isLoadingCommonCharges: false,
          commonChargesList: charges,
          clearCommonChargesError: true,
        ),
      );
    } catch (e) {
      log('❌ [HomeBloc] Error loading common charges: $e');
      emit(
        state.copyWith(
          isLoadingCommonCharges: false,
          commonChargesError: e.toString(),
        ),
      );
    }
  }

  Future<void> _onLoadSubscriptionStatus(
    LoadSubscriptionStatusEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(isCheckingSubscription: true));
    try {
      final token = await _resolveToken(event.token);

      if (getSubscriptionPlansUseCase != null) {
        try {
          await getSubscriptionPlansUseCase!(
            GetSubscriptionPlansParams(token: token),
          );
        } catch (e) {
          log('⚠️ [HomeBloc] Error fetching subscription plans: $e');
        }
      }

      bool isActive = state.hasActiveSubscription;
      bool isVerified = state.isVerified;
      String avatarUrl = state.avatarUrl;
      if (getDriverProfileUseCase != null) {
        try {
          final profile = await getDriverProfileUseCase!(
            GetDriverProfileParams(token: token),
          );
          if (profile.id.isNotEmpty) _ownDriverIdentifiers.add(profile.id);
          if (profile.driverId.isNotEmpty) {
            _ownDriverIdentifiers.add(profile.driverId);
          }
          if (profile.phone.isNotEmpty) {
            _ownDriverIdentifiers.add(profile.phone);
          }
          final normalizedStatus = profile.status.trim().toLowerCase();
          isVerified = normalizedStatus == 'verified' ||
              (normalizedStatus != 'pending' &&
                  normalizedStatus != 'rejected' &&
                  profile.isVerified);
          isActive = profile.hasSubscription || profile.hasActivePass;
          final rawSelfie = profile.documents?.selfie ?? '';
          if (rawSelfie.trim().isNotEmpty) {
            avatarUrl = ApiEndpoints.resolveImageUrl(
              rawSelfie.replaceAll('\\', '/').trim(),
            );
          }
        } catch (e) {
          log('⚠️ [HomeBloc] Error checking active subscription: $e');
        }
      }

      if (!isVerified || !isActive) {
        unawaited(_stopNotificationSound());
      }
      emit(
        state.copyWith(
          isCheckingSubscription: false,
          hasActiveSubscription: isActive,
          isVerified: isVerified,
          avatarUrl: avatarUrl,
          availableRides: !isVerified ? const [] : null,
          clearNewRideAlert: !isVerified,
        ),
      );
    } catch (e) {
      log('❌ [HomeBloc] Subscription status check failed: $e');
      emit(
        state.copyWith(
          isCheckingSubscription: false,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _detachSocketListener();
    _connectedSubscription?.cancel();
    _rideNewAvailableSubscription?.cancel();
    _chargesChangedSubscription?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    return super.close();
  }
}
