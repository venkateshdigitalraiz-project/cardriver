import 'package:cardriver/features/rating/presentation/pages/rating_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../core/style/app_typography.dart';
import '../../../../core/utils/map_launcher_utils.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/trip_entity.dart';
import '../bloc/trip_details_bloc.dart';
import '../bloc/trip_details_event.dart';
import '../bloc/trip_details_state.dart';

class TripDetailsPage extends StatelessWidget {
  final TripEntity? trip;
  final String? bookingId;
  final String? driverToken;

  const TripDetailsPage({
    super.key,
    required TripEntity this.trip,
    this.bookingId,
    this.driverToken,
  });

  const TripDetailsPage.fromId({
    super.key,
    required String this.bookingId,
    this.driverToken,
  }) : trip = null;

  @override
  Widget build(BuildContext context) {
    final targetId = bookingId ?? trip?.id ?? trip?.bookingId ?? '';

    return BlocProvider(
      create: (_) =>
          InjectionContainer.createTripDetailsBloc(driverToken: driverToken)
            ..add(
              LoadTripDetailsEvent(
                bookingId: targetId,
                trip: trip,
                token: driverToken,
              ),
            ),
      child: _TripDetailsView(bookingId: targetId, driverToken: driverToken),
    );
  }
}

class _TripDetailsView extends StatelessWidget {
  final String bookingId;
  final String? driverToken;

  const _TripDetailsView({required this.bookingId, this.driverToken});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0.5,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimaryLight,
            size: 20,
          ),
          onPressed: () => context.safePop(),
        ),
        title: Text(
          'Booking Details',
          style: AppTypography.headingMedium(color: AppColors.textPrimaryLight),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () {
              context.read<TripDetailsBloc>().add(
                RefreshTripDetailsEvent(
                  bookingId: bookingId,
                  token: driverToken,
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<TripDetailsBloc, TripDetailsState>(
        listener: (context, state) {
          if (state is TripDetailsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          TripEntity? trip;
          bool isInitialLoading = false;
          bool isRefreshing = false;

          if (state is TripDetailsLoading) {
            trip = state.cachedTrip;
            isInitialLoading = trip == null;
          } else if (state is TripDetailsLoaded) {
            trip = state.trip;
            isRefreshing = state.isRefreshing;
          } else if (state is TripDetailsError) {
            trip = state.cachedTrip;
          }

          if (isInitialLoading) {
            return _buildLoadingSkeleton();
          }

          if (trip == null) {
            return _buildErrorState(context);
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context.read<TripDetailsBloc>().add(
                RefreshTripDetailsEvent(
                  bookingId: bookingId,
                  token: driverToken,
                ),
              );
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isRefreshing)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: AppColors.primary,
                      ),
                    ),

                  // 1. Hero Summary Card (Fare, Earnings, Booking ID, Status)
                  _buildHeroSummaryCard(context, trip),

                  const SizedBox(height: 16),

                  // 3. Route & Schedule Card (Pickup, Drop, Coordinates, Timing)
                  _buildRouteCard(context, trip),

                  if (trip.driverReturnOption.isNotEmpty ||
                      trip.packageNote.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    // Driver Return Option / Trip Charges Card (e.g. Intercity Cab / Taxi, Rapido Charges, Inclusive with food and room)
                    _buildDriverReturnOptionCard(trip),
                  ],

                  if (trip.userNotes.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    // Customer Note / Instructions Card
                    _buildUserNotesCard(trip),
                  ],

                  const SizedBox(height: 16),

                  // 4. Passenger Details Card (Name, Phone, Email, Address, CustId)
                  _buildPassengerCard(context, trip),

                  const SizedBox(height: 16),

                  // 5. Vehicle & Service Specifications Card
                  _buildVehicleCard(trip),

                  const SizedBox(height: 16),

                  // 6. Detailed Fare Breakdown Card
                  _buildFareBreakdownCard(trip),

                  // 7. Rate Passenger Section (When completed)
                  if (trip.isTripCompleted) ...[
                    const SizedBox(height: 16),
                    _buildRateCustomerCard(context, trip),
                  ],

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ================= 1. Hero Summary Card =================

  Widget _buildHeroSummaryCard(BuildContext context, TripEntity trip) {
    final isCompleted = trip.status == 'Completed';
    final isCancelled = trip.status == 'Cancelled';

    Color statusColor;
    Color statusBgColor;
    IconData statusIcon;

    if (isCompleted) {
      statusColor = const Color(0xFF10B981);
      statusBgColor = const Color(0xFFECFDF5);
      statusIcon = Icons.check_circle_rounded;
    } else if (isCancelled) {
      statusColor = AppColors.error;
      statusBgColor = const Color(0xFFFEF2F2);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = const Color(0xFF2563EB);
      statusBgColor = const Color(0xFFEFF6FF);
      statusIcon = Icons.access_time_filled_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Distinction Banner
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: trip.isDriverToDriver
                    ? const [Color(0xFF312E81), Color(0xFF4F46E5)]
                    : const [Color(0xFF065F46), Color(0xFF059669)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  trip.isDriverToDriver
                      ? Icons.swap_horizontal_circle_rounded
                      : Icons.person_pin_circle_rounded,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  trip.isDriverToDriver
                      ? 'DRIVER-TO-DRIVER BOOKING (D2D)'
                      : 'CUSTOMER DIRECT BOOKING',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Row 1: Booking ID & Status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  final textToCopy = trip.bookingId.isNotEmpty
                      ? trip.bookingId
                      : trip.id;
                  if (textToCopy.isNotEmpty) {
                    Clipboard.setData(ClipboardData(text: textToCopy));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Copied #$textToCopy to clipboard'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        trip.bookingId.isNotEmpty
                            ? '#${trip.bookingId}'
                            : '#${trip.id}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: Colors.grey.shade600,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      trip.statusBadgeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Row 2: Total Fare & Driver Earnings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (trip.driverFee > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Trip Earnings',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF065F46),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trip.formattedDriverFee,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Row 3: Service Mode, Trip Type, and Payment Badge
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildMetaTag(
                Icons.directions_car_rounded,
                '${trip.serviceType.toUpperCase()} • ${trip.tripType.replaceAll('_', ' ').toUpperCase()}',
                const Color(0xFFF1F5F9),
                Colors.grey.shade700,
              ),
              if (trip.durationDays > 0)
                _buildMetaTag(
                  Icons.calendar_today_rounded,
                  '${trip.durationDays} ${trip.durationDays == 1 ? 'DAY' : 'DAYS'}',
                  const Color(0xFFEFF6FF),
                  const Color(0xFF1D4ED8),
                )
              else if (trip.durationHours > 0)
                _buildMetaTag(
                  Icons.schedule_rounded,
                  '${trip.durationHours} HOURS',
                  const Color(0xFFEFF6FF),
                  const Color(0xFF1D4ED8),
                ),
              _buildMetaTag(
                Icons.payment_rounded,
                '${trip.paymentMethod.toUpperCase()} (${trip.paymentStatus.toUpperCase()})',
                trip.paymentStatus.toLowerCase() == 'paid'
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFEF3C7),
                trip.paymentStatus.toLowerCase() == 'paid'
                    ? const Color(0xFF047857)
                    : const Color(0xFFB45309),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaTag(IconData icon, String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ================= 3. Route Card =================

  Widget _buildRouteCard(BuildContext context, TripEntity trip) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.route_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Route & Schedule',
                  style: AppTypography.headingSmall(
                    color: AppColors.textPrimaryLight,
                  ),
                ),
              ),
              if (trip.stopovers.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF7DD3FC)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.alt_route_rounded,
                        size: 13,
                        color: Color(0xFF0369A1),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${trip.stopovers.length} Stopover${trip.stopovers.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Pickup Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF10B981),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PICKUP LOCATION',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade500,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            trip.date,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkBackground,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            trip.pickupAddress,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildLocationMapButton(
                          context: context,
                          lat: trip.pickupLat,
                          lng: trip.pickupLng,
                          address: trip.pickupAddress,
                          tooltip: 'Open Pickup in Google Maps',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Connecting line + Duration badge
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              children: [
                Container(
                  width: 2,
                  height: (trip.durationDays > 0 || trip.durationHours > 0)
                      ? 34
                      : 18,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(width: 20),
                if (trip.durationDays > 0 || trip.durationHours > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          trip.durationDays > 0
                              ? Icons.calendar_month_rounded
                              : Icons.timer_outlined,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          trip.durationDays > 0
                              ? '${trip.durationDays} ${trip.durationDays == 1 ? 'Day' : 'Days'} Duration'
                              : '${trip.durationHours} Hours Duration',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Stopovers Between Pickup & Drop
          if (trip.stopovers.isNotEmpty) ...[
            for (int i = 0; i < trip.stopovers.length; i++) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 18,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: 2,
                              color: const Color(0xFF7DD3FC),
                            ),
                          ),
                          Container(
                            width: 20,
                            height: 20,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF0284C7,
                                  ).withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              width: 2,
                              color: const Color(0xFF7DD3FC),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F9FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F2FE),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'STOPOVER ${i + 1}',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0369A1),
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    trip.stopovers[i].address,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimaryLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildLocationMapButton(
                              context: context,
                              lat: trip.stopovers[i].lat,
                              lng: trip.stopovers[i].lng,
                              address: trip.stopovers[i].address,
                              tooltip: 'Open Stopover in Google Maps',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Container(
                width: 2,
                height: 12,
                color: Colors.grey.shade300,
              ),
            ),
          ],

          // Dropoff Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DROP DESTINATION',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade500,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (trip.formattedReturnDate.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              trip.formattedReturnDate,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            trip.dropAddress,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildLocationMapButton(
                          context: context,
                          lat: trip.dropLat,
                          lng: trip.dropLng,
                          address: trip.dropAddress,
                          tooltip: 'Open Destination in Google Maps',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationMapButton({
    required BuildContext context,
    required double lat,
    required double lng,
    required String address,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => MapLauncherUtils.openDirections(
            dropLat: lat,
            dropLng: lng,
            dropAddress: address,
            context: context,
          ),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map_rounded, size: 16, color: Color(0xFF2563EB)),
                SizedBox(width: 4),
                Text(
                  'Map',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================= 3.5. Driver Return Option Card =================

  Widget _buildDriverReturnOptionCard(TripEntity trip) {
    final List<String> options = List<String>.from(trip.driverReturnOption);
    if (options.isEmpty && trip.packageNote.trim().isNotEmpty) {
      options.add(trip.packageNote.trim());
    }
    if (options.isEmpty) return const SizedBox.shrink();

    final String optionTitle = options.join(', ');
    final lower = optionTitle.toLowerCase();
    final bool isRapido = lower.contains('rapido') || lower.contains('bike');
    final bool isTrain = lower.contains('train');
    final bool isCab =
        lower.contains('cab') ||
        lower.contains('taxi') ||
        lower.contains('car');
    final bool isBus = lower.contains('bus');
    final bool isOutstationRoundTrip =
        trip.serviceType.toLowerCase().contains('outstation') &&
        trip.tripType.toLowerCase().contains('round');

    IconData returnIcon = Icons.transfer_within_a_station_rounded;
    if (isOutstationRoundTrip ||
        lower.contains('food') ||
        lower.contains('room')) {
      returnIcon = Icons.hotel_rounded;
    } else if (isRapido) {
      returnIcon = Icons.two_wheeler_rounded;
    } else if (isTrain) {
      returnIcon = Icons.train_rounded;
    } else if (isCab) {
      returnIcon = Icons.local_taxi_rounded;
    } else if (isBus) {
      returnIcon = Icons.directions_bus_filled_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOutstationRoundTrip
                    ? Icons.hotel_rounded
                    : Icons.transfer_within_a_station_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                isOutstationRoundTrip ? 'Trip Charges' : 'Driver Return Option',
                style: AppTypography.headingSmall(
                  color: AppColors.textPrimaryLight,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isRapido
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Included',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isRapido
                        ? const Color(0xFFB45309)
                        : const Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isRapido
                  ? const Color(0xFFFFFBEB)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isRapido
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isRapido ? const Color(0xFFFEF3C7) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isRapido
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Icon(
                    returnIcon,
                    size: 22,
                    color: isRapido
                        ? const Color(0xFFD97706)
                        : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            isOutstationRoundTrip
                                ? 'TRIP CHARGES'
                                : 'RETURN TRAVEL CHARGES',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: isRapido
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isRapido
                                  ? const Color(
                                      0xFFD97706,
                                    ).withValues(alpha: 0.15)
                                  : const Color(
                                      0xFF0F172A,
                                    ).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              trip.serviceType.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isRapido
                                    ? const Color(0xFF92400E)
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        optionTitle,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isRapido
                              ? const Color(0xFF78350F)
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      if (options.length > 1) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: options.map((opt) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Text(
                                opt,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= 3.8. Customer Notes Card =================

  Widget _buildUserNotesCard(TripEntity trip) {
    final note = trip.userNotes.trim();
    if (note.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sticky_note_2_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Customer Note',
                style: AppTypography.headingSmall(
                  color: AppColors.textPrimaryLight,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Instructions',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.format_quote_rounded,
                  size: 20,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E293B),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= 4. Passenger Details Card =================

  Widget _buildPassengerCard(BuildContext context, TripEntity trip) {
    final isD2D = trip.isDriverToDriver;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isD2D
              ? const Color(0xFF6366F1).withValues(alpha: 0.35)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isD2D ? Icons.badge_rounded : Icons.person_rounded,
                    size: 18,
                    color: isD2D ? const Color(0xFF4F46E5) : AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isD2D
                        ? 'Driver Referral / Partner'
                        : 'Customer Information',
                    style: AppTypography.headingSmall(
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isD2D
                      ? const Color(0xFFEEF2FF)
                      : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isD2D
                        ? const Color(0xFFC7D2FE)
                        : const Color(0xFFA7F3D0),
                  ),
                ),
                child: Text(
                  isD2D ? 'D2D Booking' : 'Direct User',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isD2D
                        ? const Color(0xFF4338CA)
                        : const Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: isD2D
                    ? const Color(0xFFEEF2FF)
                    : AppColors.primary.withValues(alpha: 0.1),
                child: Icon(
                  isD2D ? Icons.swap_horizontal_circle_rounded : Icons.person,
                  size: 26,
                  color: isD2D ? const Color(0xFF4F46E5) : AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isD2D ? 'Driver Network Referral' : trip.customerName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isD2D && trip.sourceDriverId.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Source Driver ID: #${trip.sourceDriverId}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4F46E5),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ] else if (trip.customerPhone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        trip.customerPhone,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (trip.customerAddress.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.home_outlined,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trip.customerAddress,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ================= 5. Vehicle Specifications Card =================

  Widget _buildVehicleCard(TripEntity trip) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.directions_car_filled_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Vehicle & Driving Specifications',
                style: AppTypography.headingSmall(
                  color: AppColors.textPrimaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _buildSpecTile(
                  icon: Icons.directions_car,
                  label: 'Vehicle Type',
                  value: trip.vehicleType.toUpperCase(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSpecTile(
                  icon: Icons.tune,
                  label: 'Transmission',
                  value: trip.transmission.toUpperCase(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSpecTile(
                  icon: Icons.vpn_key_rounded,
                  label: 'Ownership',
                  value: trip.vehicleOwnership
                      .replaceAll('_', ' ')
                      .toUpperCase(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: (trip.durationDays > 0 || trip.durationHours > 0)
                    ? _buildSpecTile(
                        icon: trip.durationDays > 0
                            ? Icons.calendar_month_rounded
                            : Icons.timer_outlined,
                        label: 'Duration',
                        value: trip.durationDays > 0
                            ? '${trip.durationDays} ${trip.durationDays == 1 ? 'Day' : 'Days'}'
                            : '${trip.durationHours} Hours',
                      )
                    : Container(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpecTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ================= 6. Fare Breakdown Card =================

  Widget _buildFareBreakdownCard(TripEntity trip) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Fare Breakdown',
                    style: AppTypography.headingSmall(
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: trip.paymentStatus.toLowerCase() == 'paid'
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${trip.paymentMethod.toUpperCase()} (${trip.paymentStatus.toUpperCase()})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: trip.paymentStatus.toLowerCase() == 'paid'
                        ? const Color(0xFF047857)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (trip.baseAmount > 0)
            _buildCostRow(
              'Base Fare',
              '₹${trip.baseAmount.toStringAsFixed(0)}',
            ),
          if (trip.taxAmount > 0)
            _buildCostRow(
              'Tax & GST (5%)',
              '₹${trip.taxAmount.toStringAsFixed(0)}',
            ),
          if (trip.extraKmAmount > 0)
            _buildCostRow(
              'Extra Km Charge',
              '₹${trip.extraKmAmount.toStringAsFixed(0)}',
            ),
          // if (trip.platformFee > 0)
          //   _buildCostRow(
          //     'Platform Fee',
          //     '₹${trip.platformFee.toStringAsFixed(0)}',
          //   ),
          if (trip.discountAmount > 0)
            _buildCostRow(
              'Discount',
              '-₹${trip.discountAmount.toStringAsFixed(0)}',
              valueColor: AppColors.error,
            ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
          ),

          _buildCostRow(
            'Total Customer Amount',
            trip.formattedTotalFare,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(
    String title,
    String amount, {
    Color? valueColor,
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: isTotal ? 14 : 13,
                fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
                color: isTotal
                    ? AppColors.textPrimaryLight
                    : Colors.grey.shade600,
              ),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 16 : 13,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
              color:
                  valueColor ??
                  (isTotal ? AppColors.primary : AppColors.textPrimaryLight),
            ),
          ),
        ],
      ),
    );
  }

  // ================= 7. Rate Passenger Card =================

  Widget _buildRateCustomerCard(BuildContext context, TripEntity trip) {
    final bool isAlreadyRated = trip.isDriverRated;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 20,
                color: Color(0xFFFFB800),
              ),
              const SizedBox(width: 8),
              Text(
                isAlreadyRated ? 'Customer Rated' : 'Rate Your Passenger',
                style: AppTypography.headingSmall(
                  color: AppColors.textPrimaryLight,
                ),
              ),
              const Spacer(),
              if (isAlreadyRated)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Rated',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isAlreadyRated
                ? 'Thank you for rating ${trip.customerName}. Your feedback helps our community.'
                : 'Help us recognize great passengers by leaving a rating for ${trip.customerName}.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          if (!isAlreadyRated) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final result = await context.push(
                    AppRoutes.rateTrip,
                    extra: RatingPageArgs(
                      bookingId: trip.bookingId.isNotEmpty
                          ? trip.bookingId
                          : trip.id,
                      customerName: trip.customerName,
                      customerId: trip.userId,
                      pickupAddress: trip.pickupAddress,
                      dropAddress: trip.dropAddress,
                      totalFare: trip.formattedTotalFare,
                      driverToken: driverToken,
                    ),
                  );
                  if (result == true && context.mounted) {
                    context.read<TripDetailsBloc>().add(
                      RefreshTripDetailsEvent(
                        bookingId: bookingId,
                        token: driverToken,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.star_outline_rounded, size: 18),
                label: const Text(
                  'Rate Passenger',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ================= Skeletons & Errors =================

  Widget _buildLoadingSkeleton() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 16),
          Text(
            'Fetching booking details from server...',
            style: AppTypography.bodySmall(color: AppColors.textSecondaryLight),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load booking details',
              style: AppTypography.headingSmall(
                color: AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Could not retrieve the booking from the server. Please check connection and try again.',
              style: AppTypography.bodyMedium(
                color: AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                context.read<TripDetailsBloc>().add(
                  RefreshTripDetailsEvent(
                    bookingId: bookingId,
                    token: driverToken,
                  ),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
