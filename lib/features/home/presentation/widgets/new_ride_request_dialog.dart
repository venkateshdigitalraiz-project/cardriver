import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/style/app_colors.dart';
import '../../domain/entities/available_ride_entity.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

/// Scrollable vertical stack container for one or more [NewRideRequestDialog] cards.
///
/// Dynamically reflects newly arrived Socket.IO requests in the order received
/// without overlapping or hiding them, and closes automatically when no active
/// alert rides remain.
class NewRideRequestsOverlayDialog extends StatefulWidget {
  final ValueNotifier<List<AvailableRideEntity>> ridesNotifier;

  const NewRideRequestsOverlayDialog({
    super.key,
    required this.ridesNotifier,
  });

  @override
  State<NewRideRequestsOverlayDialog> createState() =>
      _NewRideRequestsOverlayDialogState();
}

class _NewRideRequestsOverlayDialogState
    extends State<NewRideRequestsOverlayDialog> {
  bool _isClosing = false;

  void _closeOverlay() {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    Navigator.of(context).pop();
  }

  bool _isSameRide(AvailableRideEntity a, AvailableRideEntity b) {
    if (a.id.isNotEmpty && b.id.isNotEmpty && a.id == b.id) return true;
    if (a.bookingId.isNotEmpty &&
        b.bookingId.isNotEmpty &&
        a.bookingId == b.bookingId) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeBloc, HomeState>(
      listener: (context, state) {
        if (!state.isOnline || state.acceptedRide != null) {
          _closeOverlay();
          return;
        }

        if (!state.isLoadingRides) {
          final currentList = widget.ridesNotifier.value;
          final filtered = currentList.where((ride) {
            final isInFlight =
                state.acceptingRideId == ride.id ||
                state.decliningRideId == ride.id;
            if (isInFlight) return true;
            return state.availableRides.any((r) => _isSameRide(r, ride));
          }).toList();

          if (filtered.length != currentList.length) {
            widget.ridesNotifier.value = filtered;
          }
          if (filtered.isEmpty) {
            _closeOverlay();
          }
        }
      },
      builder: (context, state) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 20,
            ),
            child: ValueListenableBuilder<List<AvailableRideEntity>>(
              valueListenable: widget.ridesNotifier,
              builder: (context, rides, _) {
                if (rides.isEmpty) {
                  return const SizedBox.shrink();
                }

                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 420,
                    maxHeight: MediaQuery.of(context).size.height * 0.86,
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < rides.length; i++) ...[
                          if (i > 0) const SizedBox(height: 14),
                          NewRideRequestDialog(
                            key: ValueKey(
                              rides[i].id.isNotEmpty
                                  ? rides[i].id
                                  : rides[i].bookingId,
                            ),
                            ride: rides[i],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Compact Rapido Captain-style individual new ride request card.
///
/// Displays rider details, pickup/drop locations, distance, fare, and booking
/// metadata with its own Accept and Reject buttons and a 40-second auto-reject
/// countdown timer.
class NewRideRequestDialog extends StatefulWidget {
  final AvailableRideEntity ride;

  const NewRideRequestDialog({super.key, required this.ride});

  @override
  State<NewRideRequestDialog> createState() => _NewRideRequestDialogState();
}

class _NewRideRequestDialogState extends State<NewRideRequestDialog> {
  static const int _autoRejectSeconds = 40;
  Timer? _countdownTimer;
  int _secondsRemaining = _autoRejectSeconds;
  bool _autoRejected = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
        });
        _triggerAutoReject();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  void _triggerAutoReject() {
    if (!mounted || _autoRejected) return;
    final bloc = context.read<HomeBloc>();
    final state = bloc.state;

    if (state.acceptingRideId == widget.ride.id ||
        state.decliningRideId == widget.ride.id) {
      _autoRejected = true;
      return;
    }

    if (state.isAcceptingRide || state.isDecliningRide) {
      Future.delayed(const Duration(milliseconds: 500), _triggerAutoReject);
      return;
    }

    _autoRejected = true;
    final targetBookingId = widget.ride.bookingId.isNotEmpty
        ? widget.ride.bookingId
        : widget.ride.id;
    bloc.add(
      CancelExpiredRideEvent(
        targetBookingId,
        reason: 'Auto cancllled',
      ),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final displayRiderName = ride.isDriverToDriver
        ? ride.sourceDriverName
        : (ride.riderName.isNotEmpty ? ride.riderName : 'Rider');
    final initial = displayRiderName.isNotEmpty
        ? displayRiderName[0].toUpperCase()
        : 'R';

    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final isThisAccepting = state.acceptingRideId == ride.id;
        final isThisDeclining = state.decliningRideId == ride.id;
        final isBusy =
            isThisAccepting ||
            isThisDeclining ||
            state.isAcceptingRide ||
            state.isDecliningRide;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Rapido Captain Header Banner ──
              _buildHeader(ride),
              Container(
                height: 2.5,
                width: double.infinity,
                color: const Color(0xFFF59E0B),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Compact Fare, Distance & Rider Strip ──
                    _buildFareAndRiderRow(
                      ride: ride,
                      displayName: displayRiderName,
                      initial: initial,
                    ),
                    const SizedBox(height: 8),

                    // ── Compact Pickup & Drop Route ──
                    _buildRouteSection(ride),
                    const SizedBox(height: 8),

                    // ── Compact Booking Metadata Chips ──
                    _buildBookingDetailsChips(ride),
                    const SizedBox(height: 10),

                    // ── Individual Accept / Reject Buttons ──
                    Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: OutlinedButton(
                            onPressed: isBusy
                                ? null
                                : () {
                                    _countdownTimer?.cancel();
                                    _autoRejected = true;
                                    context.read<HomeBloc>().add(
                                      DeclineRideRequestEvent(ride.id),
                                    );
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: BorderSide(
                                color: isBusy
                                    ? AppColors.error.withValues(alpha: 0.35)
                                    : AppColors.error,
                                width: 1.4,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isThisDeclining
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.error,
                                    ),
                                  )
                                : const Text(
                                    'Reject',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 6,
                          child: ElevatedButton(
                            onPressed: isBusy
                                ? null
                                : () {
                                    _countdownTimer?.cancel();
                                    _autoRejected = true;
                                    context.read<HomeBloc>().add(
                                      AcceptRideEvent(ride.id),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(
                                0xFF10B981,
                              ).withValues(alpha: 0.55),
                              elevation: 1.5,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isThisAccepting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 17,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Accept Ride',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(AvailableRideEntity ride) {
    final serviceLabel = ride.serviceType.isNotEmpty
        ? ride.serviceType.toUpperCase()
        : 'RIDE';
    final tripLabel = ride.tripType.isNotEmpty
        ? ride.tripType.replaceAll('_', ' ').toUpperCase()
        : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
              ),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Color(0xFFFBBF24),
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ride.isDriverToDriver
                      ? 'NEW PARTNER RIDE'
                      : 'NEW RIDE REQUEST',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  tripLabel.isNotEmpty
                      ? '$serviceLabel • $tripLabel'
                      : serviceLabel,
                  style: const TextStyle(
                    color: Color(0xFFFBBF24),
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (ride.bookingId.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '#${ride.bookingId}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: _secondsRemaining <= 10
                  ? const Color(0xFFEF4444).withValues(alpha: 0.25)
                  : const Color(0xFFF59E0B).withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _secondsRemaining <= 10
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFFBBF24),
              ),
            ),
            child: Text(
              '${_secondsRemaining}s',
              style: TextStyle(
                color: _secondsRemaining <= 10
                    ? const Color(0xFFFCA5A5)
                    : const Color(0xFFFDE68A),
                fontWeight: FontWeight.w800,
                fontSize: 10.5,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, size: 12, color: Color(0xFFFBBF24)),
                SizedBox(width: 2),
                Text(
                  'LIVE',
                  style: TextStyle(
                    color: Color(0xFFFBBF24),
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFareAndRiderRow({
    required AvailableRideEntity ride,
    required String displayName,
    required String initial,
  }) {
    final distanceText = ride.distanceKm > 0
        ? '${ride.distanceKm.toStringAsFixed(1)} km'
        : '-- km';
    final paymentText = ride.paymentMethod.isNotEmpty
        ? ride.paymentMethod.toUpperCase()
        : 'CASH';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF0F172A),
            child: Text(
              initial,
              style: const TextStyle(
                color: Color(0xFFFBBF24),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (ride.riderPhone.isNotEmpty)
                  Text(
                    ride.riderPhone,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                ride.formattedFare,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF14532D),
                ),
              ),
              Text(
                '$distanceText • $paymentText',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF15803D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRouteSection(AvailableRideEntity ride) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.circle,
                  size: 9,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ride.pickupAddress.isNotEmpty
                      ? ride.pickupAddress
                      : 'Pickup location provided',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 12,
                  color: Color(0xFFEF4444),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ride.dropAddress.isNotEmpty
                      ? ride.dropAddress
                      : 'Drop location provided',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingDetailsChips(AvailableRideEntity ride) {
    final chips = <Widget>[
      _infoChip(Icons.access_time_rounded, ride.formattedScheduledTime),
      _infoChip(Icons.schedule_rounded, ride.durationDisplay),
    ];

    if (ride.vehicleType.isNotEmpty) {
      chips.add(_infoChip(Icons.directions_car_rounded, ride.vehicleType));
    }
    if (ride.transmission.isNotEmpty) {
      chips.add(_infoChip(Icons.settings_rounded, ride.transmission));
    }

    return Wrap(spacing: 6, runSpacing: 6, children: chips);
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF475569)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
