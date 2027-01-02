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
      backgroundColor: AppColors.background,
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

                  // 8. Raise Complaint / Support Ticket Card
                  const SizedBox(height: 16),
                  _buildComplaintTicketCard(context, trip),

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
      statusColor = AppColors.secondary;
      statusBgColor = AppColors.lightGreen;
      statusIcon = Icons.check_circle_rounded;
    } else if (isCancelled) {
      statusColor = AppColors.error;
      statusBgColor = const Color(0xFFFEF2F2);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = AppColors.info;
      statusBgColor = AppColors.lightOrange;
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
                    : const [AppColors.darkGreen, AppColors.secondary],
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
                    color: AppColors.lightGreen,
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
                          color: AppColors.darkGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trip.formattedDriverFee,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.background),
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
                AppColors.background,
                Colors.grey.shade700,
              ),
              if (trip.durationDays > 0)
                _buildMetaTag(
                  Icons.calendar_today_rounded,
                  '${trip.durationDays} ${trip.durationDays == 1 ? 'DAY' : 'DAYS'}',
                  AppColors.lightOrange,
                  AppColors.info,
                )
              else if (trip.durationHours > 0)
                _buildMetaTag(
                  Icons.schedule_rounded,
                  '${trip.durationHours} HOURS',
                  AppColors.lightOrange,
                  AppColors.info,
                ),
              _buildMetaTag(
                Icons.payment_rounded,
                '${trip.paymentMethod.toUpperCase()} (${trip.paymentStatus.toUpperCase()})',
                trip.paymentStatus.toLowerCase() == 'paid'
                    ? AppColors.lightGreen
                    : AppColors.lightOrange,
                trip.paymentStatus.toLowerCase() == 'paid'
                    ? AppColors.darkGreen
                    : AppColors.darkOrange,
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
                    color: AppColors.lightGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.secondary, width: 2),
                  ),
                  child: Center(
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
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
                      color: AppColors.background,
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
              color: AppColors.lightOrange,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map_rounded, size: 16, color: AppColors.info),
                SizedBox(width: 4),
                Text(
                  'Map',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.info,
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
                      ? AppColors.lightOrange
                      : AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Included',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isRapido
                        ? AppColors.darkOrange
                        : AppColors.darkGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isRapido ? AppColors.lightOrange : AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isRapido ? AppColors.premiumGold : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isRapido ? AppColors.lightOrange : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isRapido
                          ? const Color(0xFFFDE68A)
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    returnIcon,
                    size: 22,
                    color: isRapido ? AppColors.darkOrange : AppColors.primary,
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
                                  ? AppColors.darkOrange
                                  : AppColors.hint,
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
                                    ? AppColors.darkOrange
                                    : AppColors.textPrimary,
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
                              ? AppColors.darkOrange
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
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                opt,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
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
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Instructions',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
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
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.format_quote_rounded,
                  size: 20,
                  color: AppColors.hint,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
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
                  color: isD2D ? const Color(0xFFEEF2FF) : AppColors.lightGreen,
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
                    color: isD2D ? AppColors.info : AppColors.darkGreen,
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
                  color: AppColors.hint,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trip.customerAddress,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.hint,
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
        color: AppColors.background,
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
                      ? AppColors.lightGreen
                      : AppColors.lightOrange,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${trip.paymentMethod.toUpperCase()} (${trip.paymentStatus.toUpperCase()})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: trip.paymentStatus.toLowerCase() == 'paid'
                        ? AppColors.darkGreen
                        : AppColors.darkOrange,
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
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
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
                color: AppColors.primary,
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
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Rated',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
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
            style: const TextStyle(fontSize: 13, color: AppColors.hint),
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
                  foregroundColor: AppColors.textPrimary,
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

  Widget _buildComplaintTicketCard(BuildContext context, TripEntity trip) {
    final displayBookingId = trip.bookingId.isNotEmpty
        ? trip.bookingId
        : trip.id;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            AppColors.primaryLight.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.driverPrimaryGradient,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Need Help with this Trip?',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            displayBookingId,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          '',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Facing a payout, fare, or customer issue? Raise a complaint ticket and our team will resolve it quickly.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.driverPrimaryGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: () => _openComplaintTicketSheet(context, trip),
              icon: const Icon(
                Icons.confirmation_number_outlined,
                size: 18,
                color: Colors.white,
              ),
              label: const Text(
                'Raise Complaint Ticket',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openComplaintTicketSheet(BuildContext context, TripEntity trip) {
    final displayBookingId = trip.bookingId.isNotEmpty
        ? trip.bookingId
        : trip.id;
    final tripDetailsBloc = context.read<TripDetailsBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return BlocProvider<TripDetailsBloc>.value(
          value: tripDetailsBloc,
          child: _TripComplaintBottomSheet(
            driverToken: driverToken,
            initialBookingId: displayBookingId,
            onSubmittedSuccess: (message) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: AppColors.secondary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _TripComplaintCategoryOption {
  final String label;
  final IconData icon;

  const _TripComplaintCategoryOption(this.label, this.icon);
}

class _TripComplaintBottomSheet extends StatefulWidget {
  final String? driverToken;
  final String? initialBookingId;
  final ValueChanged<String>? onSubmittedSuccess;

  const _TripComplaintBottomSheet({
    this.driverToken,
    this.initialBookingId,
    this.onSubmittedSuccess,
  });

  @override
  State<_TripComplaintBottomSheet> createState() =>
      _TripComplaintBottomSheetState();
}

class _TripComplaintBottomSheetState extends State<_TripComplaintBottomSheet> {
  static const List<_TripComplaintCategoryOption> _categories = [
    _TripComplaintCategoryOption('Driver Support', Icons.support_agent_rounded),
    _TripComplaintCategoryOption(
      'Trip Fare & Payout',
      Icons.account_balance_wallet_rounded,
    ),
    _TripComplaintCategoryOption(
      'Customer Behavior',
      Icons.person_off_rounded,
    ),
    _TripComplaintCategoryOption(
      'Customer No-Show',
      Icons.timer_off_rounded,
    ),
    _TripComplaintCategoryOption(
      'Pickup / Route Issue',
      Icons.wrong_location_rounded,
    ),
    _TripComplaintCategoryOption('Safety & Emergency', Icons.shield_rounded),
    _TripComplaintCategoryOption('Other', Icons.help_outline_rounded),
  ];

  static const List<String> _priorities = ['Normal', 'High', 'Urgent'];

  String _selectedCategory = 'Driver Support';
  String _selectedPriority = 'Normal';
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  String? _subjectError;
  String? _messageError;
  String? _apiError;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();
    final bookingId = (widget.initialBookingId ?? '').trim();
    setState(() {
      _subjectError = subject.isEmpty ? 'Please enter a subject' : null;
      _messageError = message.isEmpty ? 'Please enter your message' : null;
      _apiError = null;
    });
    if (_subjectError != null || _messageError != null) return;

    context.read<TripDetailsBloc>().add(
      SubmitTripComplaintEvent(
        category: _selectedCategory,
        subject: subject,
        message: message,
        bookingId: bookingId.isEmpty ? null : bookingId,
        priority: _selectedPriority,
        token: widget.driverToken,
      ),
    );
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'normal':
        return AppColors.secondary;
      case 'high':
        return AppColors.error;
      case 'urgent':
        return const Color(0xFF9333EA);
      default:
        return AppColors.primary;
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData prefixIcon,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13.5),
      errorText: errorText,
      prefixIcon: Icon(prefixIcon, color: AppColors.primary, size: 20),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }

  Widget _buildLabel(String text, {bool required = false, String? badge}) {
    return Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        if (badge != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                color: AppColors.hint,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripDetailsBloc, TripDetailsState>(
      listenWhen: (previous, current) {
        if (current is! TripDetailsLoaded) return false;
        final prevLoaded = previous is TripDetailsLoaded ? previous : null;
        return (current.complaintSuccessMessage != null &&
                prevLoaded?.complaintSuccessMessage !=
                    current.complaintSuccessMessage) ||
            (current.complaintErrorMessage != null &&
                prevLoaded?.complaintErrorMessage !=
                    current.complaintErrorMessage);
      },
      listener: (context, state) {
        if (state is! TripDetailsLoaded) return;
        if (state.complaintSuccessMessage != null) {
          Navigator.pop(context);
          widget.onSubmittedSuccess?.call(state.complaintSuccessMessage!);
        } else if (state.complaintErrorMessage != null) {
          setState(() {
            _apiError = state.complaintErrorMessage;
          });
        }
      },
      builder: (context, state) {
        final isSubmitting =
            state is TripDetailsLoaded && state.isSubmittingComplaint;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 10,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryLight,
                        AppColors.primaryLight.withValues(alpha: 0.45),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          gradient: AppColors.driverPrimaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Raise Support Ticket',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Tell us what happened and our team will assist you.',
                              style: TextStyle(
                                color: AppColors.hint,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('Category', required: true),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat.label;
                    return InkWell(
                      onTap: () =>
                          setState(() => _selectedCategory = cat.label),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border.withValues(alpha: 0.9),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.25,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cat.icon,
                              size: 15,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat.label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                _buildLabel('Priority', required: true),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedPriority,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.85),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  items: _priorities.map((priority) {
                    final color = _priorityColor(priority);
                    return DropdownMenuItem<String>(
                      value: priority,
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            priority,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedPriority = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                _buildLabel('Subject', required: true),
                const SizedBox(height: 8),
                TextField(
                  controller: _subjectController,
                  onChanged: (_) {
                    if (_subjectError != null) {
                      setState(() => _subjectError = null);
                    }
                  },
                  decoration: _fieldDecoration(
                    hint: 'e.g. Payout delay',
                    prefixIcon: Icons.subject_rounded,
                    errorText: _subjectError,
                  ),
                ),
                const SizedBox(height: 16),
                _buildLabel('Message', required: true),
                const SizedBox(height: 8),
                TextField(
                  controller: _messageController,
                  maxLines: 4,
                  onChanged: (_) {
                    if (_messageError != null) {
                      setState(() => _messageError = null);
                    }
                  },
                  decoration: InputDecoration(
                    hintText:
                        'Please describe your issue in detail so we can help faster...',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 13.5,
                    ),
                    errorText: _messageError,
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.85),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                if (_apiError != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _apiError!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: isSubmitting
                              ? null
                              : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.9),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: AppColors.driverPrimaryGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.32),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: isSubmitting ? null : _submit,
                          icon: isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                          label: Text(
                            isSubmitting ? 'Submitting...' : 'Submit Ticket',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
