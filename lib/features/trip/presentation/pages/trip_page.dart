import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../core/style/app_typography.dart';
import '../../../../injection_container.dart';
import '../../../navigation/presentation/bloc/navigation_bloc.dart';
import '../../../navigation/presentation/bloc/navigation_event.dart';
import '../../domain/entities/check_radius_result.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/entities/trip_status_update_result.dart';
import '../bloc/trip_bloc.dart';
import '../bloc/trip_event.dart';
import '../bloc/trip_state.dart';
import 'front_camera_selfie_page.dart';
import 'trip_payment_qr_page.dart';

class TripPage extends StatelessWidget {
  final String? driverToken;

  const TripPage({super.key, this.driverToken});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          InjectionContainer.createTripBloc(driverToken: driverToken)
            ..add(LoadTripsEvent(token: driverToken)),
      child: _TripView(driverToken: driverToken),
    );
  }
}

class _TripView extends StatefulWidget {
  final String? driverToken;

  const _TripView({this.driverToken});

  @override
  State<_TripView> createState() => _TripViewState();
}

class _TripViewState extends State<_TripView> {
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  String? _shownCompletedBookingId;
  String? _shownQrBookingId;
  bool _isCompletionSheetOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryTextColor = AppColors.textPrimaryLight;
    final secondaryTextColor = AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0.5,
        backgroundColor: Colors.white,
        title: _isSearchOpen
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search by booking ID, customer, address...',
                  hintStyle: AppTypography.bodySmall(
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primary,
                  ),
                ),
                onChanged: (query) {
                  context.read<TripBloc>().add(SearchTripsEvent(query));
                },
              )
            : Text(
                'My Trips & Bookings',
                style: AppTypography.headingMedium(color: primaryTextColor),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearchOpen ? Icons.close : Icons.search,
              color: primaryTextColor,
            ),
            onPressed: () {
              setState(() {
                if (_isSearchOpen) {
                  _searchController.clear();
                  context.read<TripBloc>().add(const SearchTripsEvent(''));
                }
                _isSearchOpen = !_isSearchOpen;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () {
              context.read<TripBloc>().add(
                RefreshTripsEvent(token: widget.driverToken),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<TripBloc, TripState>(
        listenWhen: (previous, current) =>
            (current.errorMessage != null &&
                previous.errorMessage != current.errorMessage) ||
            (current.statusErrorMessage != null &&
                previous.statusErrorMessage != current.statusErrorMessage) ||
            (current.statusSuccessMessage != null &&
                previous.statusSuccessMessage != current.statusSuccessMessage) ||
            (current.lastCompletedTripResult != null &&
                previous.lastCompletedTripResult !=
                    current.lastCompletedTripResult) ||
            (current.radiusAlertResult != null &&
                previous.radiusAlertResult != current.radiusAlertResult),
        listener: (context, state) {
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          if (state.statusErrorMessage != null &&
              state.statusErrorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.statusErrorMessage!),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          if (state.statusSuccessMessage != null &&
              state.statusSuccessMessage!.isNotEmpty &&
              state.lastCompletedTripResult == null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.statusSuccessMessage!),
                backgroundColor: AppColors.secondary,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          if (state.lastCompletedTripResult != null) {
            final result = state.lastCompletedTripResult!;
            if (result.showQrCode) {
              if (_shownQrBookingId != result.bookingId &&
                  (result.qrCodeUrl ?? '').isNotEmpty) {
                _shownQrBookingId = result.bookingId;
                _shownCompletedBookingId = result.bookingId;
                if (_isCompletionSheetOpen && Navigator.of(context).canPop()) {
                  _isCompletionSheetOpen = false;
                  Navigator.of(context).pop();
                }
                Navigator.of(context)
                    .push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => BlocProvider.value(
                          value: context.read<TripBloc>(),
                          child: TripPaymentQrPage(
                            result: result,
                            driverToken: widget.driverToken,
                          ),
                        ),
                      ),
                    )
                    .then((confirmed) {
                      if (confirmed == true && context.mounted) {
                        try {
                          context.read<NavigationBloc>().add(
                            const NavigationTabChanged(0),
                          );
                        } catch (_) {
                          context.go(AppRoutes.customerHome);
                        }
                      }
                    });
              }
            } else if (_shownCompletedBookingId != result.bookingId) {
              _shownCompletedBookingId = result.bookingId;
              _showTripCompletionDialog(context, result);
            }
          }
          if (state.radiusAlertResult != null &&
              state.radiusAlertResult!.crossedRadius) {
            _showRadiusCrossedDialog(context, state.radiusAlertResult!);
          }
        },
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context.read<TripBloc>().add(
                RefreshTripsEvent(token: widget.driverToken),
              );
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. Metrics summary bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: _buildMetricsBar(state),
                  ),
                ),

                // 2. Filter Category Pills
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: _buildFilterChipsRow(context, state),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // 3. Body Content
                if (state.isLoading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildLoadingSkeleton(),
                  )
                else if (state.filteredTrips.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(state, secondaryTextColor),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final trip = state.filteredTrips[index];
                        return _buildTripCard(context, trip, state);
                      }, childCount: state.filteredTrips.length),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= Trip Completed Summary Dialog =================

  void _showRadiusCrossedDialog(
    BuildContext context,
    CheckRadiusResult result,
  ) {
    final tripBloc = context.read<TripBloc>();
    final String detailsMsg = result.message.isNotEmpty
        ? result.message
        : 'You have crossed the local station radius (${result.distanceKm.toStringAsFixed(2)} km).';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.lightOrange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.darkOrange,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Radius Crossed Alert',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Driver crossed the local radius (${result.distanceKm.toStringAsFixed(2)} km). $detailsMsg',
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              tripBloc.add(const DismissRadiusAlertEvent());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text(
              'OK',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _showTripCompletionDialog(
    BuildContext context,
    TripStatusUpdateResult result,
  ) {
    final tripBloc = context.read<TripBloc>();
    final amountStr = result.totalAmount != null
        ? (result.totalAmount! % 1 == 0
              ? '₹${result.totalAmount!.toInt()}'
              : '₹${result.totalAmount!.toStringAsFixed(1)}')
        : '₹0';
    final distStr = result.actualDistance != null
        ? '${result.actualDistance!.toStringAsFixed(1)} km'
        : '';

    String formatTime(String? raw) {
      if (raw == null || raw.isEmpty) return '';
      try {
        final dt = DateTime.parse(raw).toLocal();
        final hour = dt.hour == 0
            ? 12
            : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
        final period = dt.hour >= 12 ? 'PM' : 'AM';
        final minute = dt.minute.toString().padLeft(2, '0');
        return '$hour:$minute $period';
      } catch (_) {
        return raw;
      }
    }

    final startedStr = formatTime(result.tripStartedAt);
    final completedStr = formatTime(result.tripCompletedAt);

    String durationStr = '';
    if (result.tripStartedAt != null && result.tripCompletedAt != null) {
      try {
        final start = DateTime.parse(result.tripStartedAt!);
        final end = DateTime.parse(result.tripCompletedAt!);
        final mins = end.difference(start).inMinutes;
        if (mins < 60) {
          durationStr = '$mins min${mins == 1 ? '' : 's'}';
        } else {
          durationStr = '${mins ~/ 60}h ${mins % 60}m';
        }
      } catch (_) {}
    }

    _isCompletionSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return PopScope(
          canPop: false,
          child: SafeArea(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Success Gradient Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.secondary, AppColors.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      result.bookingId.isNotEmpty
                                          ? '#${result.bookingId}'
                                          : 'TRIP COMPLETED',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  Navigator.of(sheetCtx).pop();
                                  tripBloc.add(
                                    const DismissTripCompletionDialogEvent(),
                                  );
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: AppColors.secondary,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            result.message.isNotEmpty
                                ? result.message
                                : 'Trip Completed Successfully!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            amountStr,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            'Total Fare',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Trip Metrics Card
                    if (distStr.isNotEmpty ||
                        durationStr.isNotEmpty ||
                        startedStr.isNotEmpty ||
                        completedStr.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            if (distStr.isNotEmpty) ...[
                              _buildSummaryItem(
                                icon: Icons.straighten_rounded,
                                label: 'Actual Distance',
                                value: distStr,
                              ),
                              if (durationStr.isNotEmpty ||
                                  startedStr.isNotEmpty ||
                                  completedStr.isNotEmpty)
                                const Divider(height: 14, thickness: 0.5),
                            ],
                            if (durationStr.isNotEmpty) ...[
                              _buildSummaryItem(
                                icon: Icons.timer_outlined,
                                label: 'Trip Duration',
                                value: durationStr,
                              ),
                              if (startedStr.isNotEmpty ||
                                  completedStr.isNotEmpty)
                                const Divider(height: 14, thickness: 0.5),
                            ],
                            if (startedStr.isNotEmpty) ...[
                              _buildSummaryItem(
                                icon: Icons.play_arrow_outlined,
                                label: 'Started At',
                                value: startedStr,
                              ),
                              if (completedStr.isNotEmpty)
                                const Divider(height: 14, thickness: 0.5),
                            ],
                            if (completedStr.isNotEmpty)
                              _buildSummaryItem(
                                icon: Icons.flag_outlined,
                                label: 'Completed At',
                                value: completedStr,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // View in Completed Bookings button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          tripBloc.add(
                            const DismissTripCompletionDialogEvent(),
                          );
                          tripBloc.add(
                            const FilterTripsEvent('Completed'),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'View in Completed Bookings',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          tripBloc.add(
                            const DismissTripCompletionDialogEvent(),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }

  // ================= Metrics Strip =================

  Widget _buildMetricsBar(TripState state) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            title: 'Upcoming',
            count: state.upcomingCount,
            icon: Icons.schedule_rounded,
            color: AppColors.info,
            bgColor: AppColors.lightOrange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMetricTile(
            title: 'Completed',
            count: state.completedCount,
            icon: Icons.check_circle_rounded,
            color: AppColors.secondary,
            bgColor: AppColors.lightGreen,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMetricTile(
            title: 'Total',
            count: state.totalCount,
            icon: Icons.format_list_bulleted_rounded,
            color: const Color(0xFF6B21A8),
            bgColor: const Color(0xFFFAF5FF),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ================= Filter Chips =================

  Widget _buildFilterChipsRow(BuildContext context, TripState state) {
    final filters = [
      {'label': 'All', 'count': state.totalCount},
      {'label': 'Upcoming', 'count': state.upcomingCount},
      {'label': 'Completed', 'count': state.completedCount},
      {'label': 'Cancelled', 'count': state.cancelledCount},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((f) {
          final label = f['label'] as String;
          final count = f['count'] as int;
          final isSelected = state.filterType == label;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                context.read<TripBloc>().add(FilterTripsEvent(label));
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : Colors.grey.shade300,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.25)
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ================= Trip Card =================

  Widget _buildTripCard(
    BuildContext context,
    TripEntity trip,
    TripState state,
  ) {
    return _TripCardWidget(
      key: ValueKey(trip.bookingId.isNotEmpty ? trip.bookingId : trip.id),
      trip: trip,
      state: state,
      driverToken: widget.driverToken,
    );
  }

  // ================= Loading & Empty States =================

  Widget _buildLoadingSkeleton() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }

  Widget _buildEmptyState(TripState state, Color secondaryTextColor) {
    final isFiltered = state.filterType != 'All';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_car_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isFiltered
                  ? 'No ${state.filterType.toLowerCase()} trips found'
                  : 'No bookings assigned yet',
              style: AppTypography.headingSmall(
                color: AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Switch filter tabs or pull down to check for new bookings.'
                  : 'Your assigned and completed bookings will appear right here.',
              style: AppTypography.bodyMedium(color: secondaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                context.read<TripBloc>().add(
                  RefreshTripsEvent(token: widget.driverToken),
                );
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh'),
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

class _TripCardWidget extends StatefulWidget {
  final TripEntity trip;
  final TripState state;
  final String? driverToken;

  const _TripCardWidget({
    super.key,
    required this.trip,
    required this.state,
    this.driverToken,
  });

  @override
  State<_TripCardWidget> createState() => _TripCardWidgetState();
}

class _TripCardWidgetState extends State<_TripCardWidget> {
  bool _isPreparingStart = false;
  String? _capturedStartSelfiePath;

  Future<void> _callCustomer(BuildContext context, String rawPhone) async {
    final phone = rawPhone.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer phone number is not available'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open phone dialer'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to place call on this device'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  late final List<TextEditingController> _otpControllers;
  late final List<FocusNode> _otpFocusNodes;
  late final List<FocusNode> _keyboardFocusNodes;
  String? _otpError;

  @override
  void initState() {
    super.initState();
    _otpControllers = List.generate(4, (_) => TextEditingController());
    _otpFocusNodes = List.generate(4, (_) => FocusNode());
    _keyboardFocusNodes = List.generate(4, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    for (final f in _keyboardFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onOtpDigitChanged(int index, String value) {
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < 4 && i < digits.length; i++) {
        _otpControllers[i].text = digits[i];
      }
      final nextIndex = digits.length < 4 ? digits.length : 3;
      _otpFocusNodes[nextIndex].requestFocus();
      setState(() {
        _otpError = null;
      });
      return;
    }

    if (value.isNotEmpty) {
      setState(() {
        _otpError = null;
      });
      if (index < 3) {
        _otpFocusNodes[index + 1].requestFocus();
      } else {
        _otpFocusNodes[index].unfocus();
      }
    }
  }

  Future<void> _onStartTripPressed() async {
    final bookingId = widget.trip.bookingId.isNotEmpty
        ? widget.trip.bookingId
        : widget.trip.id;
    final tripState = context.read<TripBloc>().state;
    if (_isPreparingStart || tripState.updatingBookingId == bookingId) {
      return;
    }

    final otp = _otpControllers.map((c) => c.text.trim()).join();
    if (otp.length < 4) {
      setState(() {
        _otpError = 'Please enter all 4 digits of the start OTP';
      });
      for (int i = 0; i < 4; i++) {
        if (_otpControllers[i].text.isEmpty) {
          _otpFocusNodes[i].requestFocus();
          break;
        }
      }
      return;
    }

    setState(() {
      _otpError = null;
    });

    String? selfiePath = _capturedStartSelfiePath;
    final hasValidCachedSelfie =
        selfiePath != null &&
        selfiePath.isNotEmpty &&
        File(selfiePath).existsSync();

    if (!hasValidCachedSelfie) {
      setState(() {
        _isPreparingStart = true;
      });

      XFile? selfieFile;
      try {
        selfieFile = await Navigator.of(context).push<XFile?>(
          MaterialPageRoute(
            builder: (_) => const FrontCameraSelfiePage(),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isPreparingStart = false;
          _otpError = 'Unable to open camera for selfie: $e';
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isPreparingStart = false;
      });
      if (selfieFile == null) {
        setState(() {
          _otpError = 'Selfie capture is required before starting the trip';
        });
        return;
      }
      selfiePath = selfieFile.path;
      _capturedStartSelfiePath = selfiePath;
    }

    context.read<TripBloc>().add(
      UpdateTripStatusEvent(
        bookingId: bookingId,
        action: 'start',
        otp: otp,
        selfiePath: selfiePath,
        token: widget.driverToken,
      ),
    );
  }

  void _onEndTripPressed() {
    final bookingId = widget.trip.bookingId.isNotEmpty
        ? widget.trip.bookingId
        : widget.trip.id;
    if (context.read<TripBloc>().state.updatingBookingId == bookingId) {
      return;
    }

    final distance = widget.trip.actualDistance > 0
        ? widget.trip.actualDistance
        : (widget.trip.distanceKm > 0 ? widget.trip.distanceKm : 25.5);

    context.read<TripBloc>().add(
      UpdateTripStatusEvent(
        bookingId: bookingId,
        action: 'end',
        actualDistance: distance,
        token: widget.driverToken,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final state = widget.state;
    final bookingId = trip.bookingId.isNotEmpty ? trip.bookingId : trip.id;
    final isArrived = trip.isDriverArrived;
    final isTripStarted = trip.isTripStarted;
    final String currentAction = isTripStarted
        ? 'end'
        : (isArrived ? 'start' : 'reached');
    final isUpdatingThisTrip =
        (state.updatingBookingId == bookingId &&
            (state.updatingAction == null ||
                state.updatingAction == currentAction)) ||
        (currentAction == 'start' && _isPreparingStart);
    final isUpcoming = trip.status == 'Upcoming';
    final isCompleted = trip.status == 'Completed';
    final isCancelled = trip.status == 'Cancelled';

    Color statusColor;
    Color statusBgColor;
    IconData statusIcon;
    List<Color> ribbonGradientColors;

    if (isCompleted) {
      statusColor = AppColors.secondary;
      statusBgColor = AppColors.lightGreen;
      statusIcon = Icons.check_circle_rounded;
      ribbonGradientColors = const [AppColors.darkGreen, AppColors.secondary];
    } else if (isCancelled) {
      statusColor = AppColors.error;
      statusBgColor = const Color(0xFFFEF2F2);
      statusIcon = Icons.cancel_rounded;
      ribbonGradientColors = const [Color(0xFF991B1B), AppColors.error];
    } else if (isTripStarted) {
      statusColor = const Color(0xFF8B5CF6);
      statusBgColor = const Color(0xFFF5F3FF);
      statusIcon = Icons.local_taxi_rounded;
      ribbonGradientColors = const [Color(0xFF5B21B6), Color(0xFF8B5CF6)];
    } else {
      statusColor = AppColors.info;
      statusBgColor = AppColors.lightOrange;
      statusIcon = Icons.access_time_filled_rounded;
      ribbonGradientColors = const [AppColors.info, AppColors.info];
    }

    return BlocListener<TripBloc, TripState>(
      listenWhen: (previous, current) =>
          previous.statusErrorMessage != current.statusErrorMessage ||
          previous.statusSuccessMessage != current.statusSuccessMessage,
      listener: (context, latestState) {
        if (latestState.statusErrorMessage != null &&
            latestState.statusErrorMessage!.isNotEmpty &&
            isUpcoming &&
            isArrived &&
            !isTripStarted) {
          setState(() {
            _otpError = latestState.statusErrorMessage;
          });
        } else if (latestState.statusSuccessMessage != null) {
          _capturedStartSelfiePath = null;
          if (_otpError != null) {
            setState(() {
              _otpError = null;
            });
          }
          if (isTripStarted) {
            for (final c in _otpControllers) {
              c.clear();
            }
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            statusColor.withValues(alpha: 0.04),
            Colors.white,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: statusColor.withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.09),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Status-Colored Ribbon
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: ribbonGradientColors,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            trip.isDriverToDriver
                                ? Icons.swap_horizontal_circle_rounded
                                : Icons.person_pin_circle_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          trip.isDriverToDriver
                              ? 'DRIVER-TO-DRIVER BOOKING'
                              : 'CUSTOMER BOOKING',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            trip.isDriverToDriver
                                ? Icons.handshake_rounded
                                : Icons.smartphone_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            trip.isDriverToDriver
                                ? 'D2D Network'
                                : 'Direct Client',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 1. Header: Booking ID, Badge & Fare
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (trip.bookingId.isNotEmpty) {
                                    Clipboard.setData(
                                      ClipboardData(text: trip.bookingId),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Copied ${trip.bookingId} to clipboard',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: trip.isDriverToDriver
                                        ? const Color(0xFFEEF2FF)
                                        : AppColors.lightGreen,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: trip.isDriverToDriver
                                          ? const Color(0xFFC7D2FE)
                                          : const Color(0xFFA7F3D0),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        trip.bookingId.isNotEmpty
                                            ? '#${trip.bookingId}'
                                            : '#TRIP',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: trip.isDriverToDriver
                                              ? AppColors.info
                                              : AppColors.darkGreen,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.copy_rounded,
                                        size: 12,
                                        color: trip.isDriverToDriver
                                            ? const Color(0xFF6366F1)
                                            : AppColors.secondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: statusBgColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      statusIcon,
                                      size: 12,
                                      color: statusColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      trip.statusBadgeLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${trip.serviceType.toUpperCase()} • ${trip.tripType.replaceAll('_', ' ').toUpperCase()}${trip.vehicleType.isNotEmpty ? ' • ${trip.vehicleType.toUpperCase()}' : ''}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Fare Column with Category Sub-label
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          trip.formattedTripEarning,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: trip.isDriverToDriver
                                ? AppColors.info
                                : AppColors.primary,
                          ),
                        ),
                        Text(
                          trip.isDriverToDriver
                              ? 'D2D Earnings'
                              : 'Trip Earning',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: trip.isDriverToDriver
                                ? const Color(0xFF6366F1)
                                : AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.background),

              // 2. Customer or Driver Referral Info Strip
              Container(
                margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: trip.isDriverToDriver
                        ? const [Color(0xFFF5F7FF), Color(0xFFEEF2FF)]
                        : const [AppColors.background, AppColors.lightGreen],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: trip.isDriverToDriver
                        ? const Color(0xFFE0E7FF)
                        : AppColors.lightGreen,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: trip.isDriverToDriver
                              ? const [Color(0xFF6366F1), Color(0xFF4F46E5)]
                              : const [AppColors.secondary, AppColors.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color:
                                (trip.isDriverToDriver
                                        ? const Color(0xFF4F46E5)
                                        : AppColors.secondary)
                                    .withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        trip.isDriverToDriver
                            ? Icons.badge_rounded
                            : Icons.person_rounded,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip.isDriverToDriver
                                ? 'Driver Network Referral'
                                : trip.customerName,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: trip.isDriverToDriver
                                  ? const Color(0xFF1E1B4B)
                                  : AppColors.textPrimaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            trip.isDriverToDriver
                                ? (trip.sourceDriverId.isNotEmpty
                                      ? 'Source Driver: #${trip.sourceDriverId.length > 8 ? trip.sourceDriverId.substring(0, 8) : trip.sourceDriverId}'
                                      : 'Driver-to-Driver Transfer')
                                : (trip.customerPhone.isNotEmpty
                                      ? trip.customerPhone
                                      : 'Registered User Booking'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: trip.isDriverToDriver
                                  ? const Color(0xFF4F46E5)
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: trip.isDriverToDriver
                              ? const Color(0xFFC7D2FE)
                              : const Color(0xFFA7F3D0),
                        ),
                      ),
                      child: Text(
                        trip.isDriverToDriver
                            ? 'D2D Referral'
                            : 'Direct Client',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: trip.isDriverToDriver
                              ? AppColors.info
                              : AppColors.darkGreen,
                        ),
                      ),
                    ),
                    if (trip.customerPhone.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Call ${trip.customerName}',
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                _callCustomer(context, trip.customerPhone),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.secondary,
                                    AppColors.secondary,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.call_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Driver Return / Stay Allowance (Highlight for D2D Outstation / Local)
              if (trip.packageNote.isNotEmpty ||
                  trip.driverReturnOption.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightOrange,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        size: 14,
                        color: AppColors.darkOrange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Driver Benefit / Return: ${trip.packageNote.isNotEmpty ? trip.packageNote : trip.driverReturnOption.join(', ')}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkOrange,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Booking Notes (User Notes)
              if (trip.userNotes.trim().isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: trip.isDriverToDriver
                        ? const Color(0xFFEEF2FF)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: trip.isDriverToDriver
                          ? const Color(0xFFC7D2FE)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notes_rounded,
                        size: 13,
                        color: trip.isDriverToDriver
                            ? const Color(0xFF4F46E5)
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Note: ${trip.userNotes.trim()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: trip.isDriverToDriver
                                ? const Color(0xFF3730A3)
                                : Colors.grey.shade700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Divider(height: 1, thickness: 1, color: AppColors.background),

              // 3. Route Timeline (Pickup -> Drop)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Pickup row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.circle,
                            size: 14,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Pickup Location',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                  Text(
                                    trip.date,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                trip.pickupAddress,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Connecting line
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 2,
                            height: 22,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(width: 20),
                          if (trip.actualDistance > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightOrange,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: const Color(
                                    0xFF2563EB,
                                  ).withValues(alpha: 0.2),
                                ),
                              ),
                              child: Text(
                                'Actual: ${trip.formattedActualDistance}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.info,
                                ),
                              ),
                            )
                          else if (trip.durationDays > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Duration: ${trip.durationDays} ${trip.durationDays == 1 ? 'day' : 'days'}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            )
                          else if (trip.durationHours > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Duration: ${trip.durationHours} hrs',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Drop row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Drop Location',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                trip.dropAddress,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 4.5. 4-Digit Start OTP Entry Box (Shown directly in this card once driver arrived and before trip started)
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: (isUpcoming && isArrived && !isTripStarted)
                    ? AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: Container(
                          key: ValueKey('otp_box_$bookingId'),
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _otpError != null
                          ? AppColors.error.withValues(alpha: 0.5)
                          : AppColors.border,
                      width: _otpError != null ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.lightOrange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: AppColors.darkOrange,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            trip.isDriverToDriver
                                ? 'Trip Start OTP'
                                : 'Customer Start OTP',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryLight,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Enter 4 digits',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 4 Single-Digit Boxes
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(4, (index) {
                          return SizedBox(
                            width: 52,
                            height: 52,
                            child: KeyboardListener(
                              focusNode: _keyboardFocusNodes[index],
                              onKeyEvent: (event) {
                                if (event is KeyDownEvent &&
                                    event.logicalKey ==
                                        LogicalKeyboardKey.backspace &&
                                    _otpControllers[index].text.isEmpty &&
                                    index > 0) {
                                  _otpFocusNodes[index - 1].requestFocus();
                                }
                              },
                              child: TextField(
                                controller: _otpControllers[index],
                                focusNode: _otpFocusNodes[index],
                                enabled: !isUpdatingThisTrip,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimaryLight,
                                ),
                                maxLength: 1,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  counterText: '',
                                  filled: true,
                                  fillColor: _otpFocusNodes[index].hasFocus
                                      ? AppColors.primary.withValues(
                                          alpha: 0.06,
                                        )
                                      : Colors.white,
                                  contentPadding: EdgeInsets.zero,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                onChanged: (val) =>
                                    _onOtpDigitChanged(index, val),
                              ),
                            ),
                          );
                        }),
                      ),

                      // Error text if invalid
                      if (_otpError != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 13,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _otpError!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                      )
                    : const SizedBox.shrink(),
              ),

              // 5. Actions Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    // If upcoming, show Reached / Start / End Trip button
                    if (isUpcoming) ...[
                      Expanded(
                        flex: 3,
                        child: BlocBuilder<TripBloc, TripState>(
                          builder: (context, liveState) {
                            final bool isLoadingThisButton =
                                (liveState.updatingBookingId == bookingId &&
                                    (liveState.updatingAction == null ||
                                        liveState.updatingAction ==
                                            currentAction)) ||
                                (currentAction == 'start' &&
                                    _isPreparingStart);

                            final Color activeBgColor = isTripStarted
                                ? AppColors.error
                                : (isArrived
                                      ? AppColors.secondary
                                      : AppColors.primary);

                            final Color indicatorColor =
                                (!isTripStarted && !isArrived)
                                ? AppColors.textPrimary
                                : Colors.white;

                            return ElevatedButton(
                              onPressed: isLoadingThisButton
                                  ? null
                                  : () {
                                      if (isTripStarted) {
                                        _onEndTripPressed();
                                      } else if (isArrived) {
                                        _onStartTripPressed();
                                      } else {
                                        if (context
                                                .read<TripBloc>()
                                                .state
                                                .updatingBookingId ==
                                            bookingId) {
                                          return;
                                        }
                                        // Call API to mark status as reached via BLoC
                                        context.read<TripBloc>().add(
                                          UpdateTripStatusEvent(
                                            bookingId: bookingId,
                                            action: 'reached',
                                            token: widget.driverToken,
                                          ),
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: activeBgColor,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: activeBgColor
                                    .withValues(alpha: 0.78),
                                disabledForegroundColor: indicatorColor,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                elevation: 0,
                              ),
                              child: isLoadingThisButton
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              indicatorColor,
                                            ),
                                      ),
                                    )
                                  : AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      child: Row(
                                        key: ValueKey(
                                          'btn_${bookingId}_$currentAction',
                                        ),
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isTripStarted
                                                ? Icons.stop_circle_rounded
                                                : (isArrived
                                                      ? Icons.play_arrow_rounded
                                                      : Icons
                                                            .navigation_rounded),
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            isTripStarted
                                                ? 'End Ride'
                                                : (isArrived
                                                      ? 'Start Ride'
                                                      : 'Reached'),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    // If completed, show Completed badge
                    if (isCompleted) ...[
                      Expanded(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(
                                0xFF10B981,
                              ).withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: AppColors.secondary,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Trip Completed',
                                style: TextStyle(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    // Details Button
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () {
                          context.push(
                            AppRoutes.tripDetails,
                            extra: {
                              'trip': trip,
                              'driverToken': widget.driverToken,
                            },
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimaryLight,
                          side: BorderSide(color: Colors.grey.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Details',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
