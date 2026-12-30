import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/cache/common_charges_cache.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../core/style/app_typography.dart';
import '../../../../core/utils/place_address_utils.dart';
import '../../../auth/domain/entities/customer_entity.dart';
import '../../data/models/d_to_d_booking_model.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../bloc/payment/booking_payment_bloc.dart';
import '../bloc/payment/booking_payment_event.dart';
import '../bloc/payment/booking_payment_state.dart';

/// Screen for Driver-to-Driver Ride Booking.
/// Designed with an ultra-clean, modern, executive mobile interface.
/// Built strictly following Clean Architecture with BLoC state management.
class BookingDriverPage extends StatefulWidget {
  final CustomerEntity? customer;
  final HomeBloc? homeBloc;

  const BookingDriverPage({super.key, this.customer, this.homeBloc});

  @override
  State<BookingDriverPage> createState() => _BookingDriverPageState();
}

/// Backward compatibility aliases for existing router definitions
typedef CreateRidePage = BookingDriverPage;
typedef CreateRideWidget = BookingDriverPage;
typedef DtoDCreateBookingPage = BookingDriverPage;
typedef DtoDCreateBookingWidget = BookingDriverPage;

class _BookingDriverPageState extends State<BookingDriverPage> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _phoneController = TextEditingController();
  final _priceController = TextEditingController();
  final _vehicleTypeController = TextEditingController();
  final _fromAddressController = TextEditingController();
  final _toAddressController = TextEditingController();
  final _dateTimeController = TextEditingController();
  final _durationController = TextEditingController(text: '2');
  final _noteController = TextEditingController();

  // Service & Trip Type State
  String _serviceType = 'local';
  String _tripType = 'one_way';
  String _transmission = 'manual';

  // Additional Charges State (Conditional)
  bool _rapidoChargesSelected = false;
  String? _selectedOutstationTransit; // 'bus', 'train', or null
  bool _foodAndRoomSelected = false;
  String _selectedPaymentMethod = 'razorpay';
  String? _pendingBookingId;
  String? _pendingRazorpayOrderId;
  String? _pendingDriverPhone;
  double? _pendingBookingPrice;
  DtoDBookingRequestModel? _pendingDtoDRequest;
  bool _awaitingOnlineDtoDBookingSubmit = false;
  String? _lastRazorpayPaymentId;
  String? _lastRazorpayOrderId;
  String? _lastRazorpaySignature;
  final Set<String> _selectedReturnVehicles = <String>{};

  // Coordinates
  double? _pickupLat;
  double? _pickupLng;
  double? _dropLat;
  double? _dropLng;

  // Selected Date & Time
  DateTime? _selectedDateTime;

  @override
  void initState() {
    super.initState();
    // Default vehicleType to 'suv'
    _vehicleTypeController.text = 'suv';

    // Default to next date (tomorrow) plus 30 minutes
    final now = DateTime.now();
    _selectedDateTime = DateTime(
      now.year,
      now.month,
      now.day + 1,
      now.hour,
      now.minute,
    ).add(const Duration(minutes: 30));
    _updateDateTimeDisplay();

    // Reactive listeners for dynamic summary updates
    _priceController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _vehicleTypeController.addListener(_onFieldChanged);
    _durationController.addListener(_onFieldChanged);
    _noteController.addListener(_onFieldChanged);

    // Fetch common charges from API when BookingDriverPage screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final bloc = widget.homeBloc ?? context.read<HomeBloc>();
        bloc.add(LoadCommonChargesEvent(token: widget.customer?.token));
      }
    });
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  void _updateDateTimeDisplay() {
    if (_selectedDateTime != null) {
      _dateTimeController.text = DateFormat(
        'EEE, dd MMM yyyy • hh:mm a',
      ).format(_selectedDateTime!);
    } else {
      _dateTimeController.clear();
    }
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final nextDate = DateTime(now.year, now.month, now.day + 1);
    final initialDate =
        (_selectedDateTime != null && !_selectedDateTime!.isBefore(nextDate))
        ? _selectedDateTime!
        : DateTime(
            nextDate.year,
            nextDate.month,
            nextDate.day,
            now.hour,
            now.minute,
          );
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: nextDate,
      lastDate: nextDate.add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.info,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _selectedDateTime ?? now.add(const Duration(hours: 1)),
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.info,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _updateDateTimeDisplay();
    });
  }

  @override
  void dispose() {
    _priceController.removeListener(_onFieldChanged);
    _phoneController.removeListener(_onFieldChanged);
    _vehicleTypeController.removeListener(_onFieldChanged);
    _durationController.removeListener(_onFieldChanged);
    _noteController.removeListener(_onFieldChanged);
    _phoneController.dispose();
    _vehicleTypeController.dispose();
    _fromAddressController.dispose();
    _toAddressController.dispose();
    _priceController.dispose();
    _dateTimeController.dispose();
    _durationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker({required bool isPickup}) async {
    FocusScope.of(context).unfocus();
    final double? initLat = isPickup ? _pickupLat : _dropLat;
    final double? initLng = isPickup ? _pickupLng : _dropLng;

    final PlaceAddressDetails? result = await context.push<PlaceAddressDetails>(
      AppRoutes.locationPickerMap,
      extra: {
        'initialLat': initLat,
        'initialLng': initLng,
        'title': isPickup ? 'Pickup Location' : 'Drop Location',
        'isPickup': isPickup,
      },
    );

    if (result != null && mounted) {
      final chosenAddress = result.shortAddress.isNotEmpty
          ? result.shortAddress
          : result.formattedAddress;
      setState(() {
        if (isPickup) {
          _fromAddressController.text = chosenAddress;
          _pickupLat = result.lat;
          _pickupLng = result.lng;
        } else {
          _toAddressController.text = chosenAddress;
          _dropLat = result.lat;
          _dropLng = result.lng;
        }
      });
    }
  }

  void _incrementDuration() {
    final current = int.tryParse(_durationController.text.trim()) ?? 1;
    _durationController.text = (current + 1).toString();
    setState(() {});
  }

  void _decrementDuration() {
    final current = int.tryParse(_durationController.text.trim()) ?? 1;
    if (current > 1) {
      _durationController.text = (current - 1).toString();
      setState(() {});
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  DtoDBookingRequestModel? _validateAndBuildDtoDRequest() {
    FocusScope.of(context).unfocus();

    final isFormValid = _formKey.currentState?.validate() ?? false;

    final driverPhone = _phoneController.text.trim();
    final vehicleTypeRaw = _vehicleTypeController.text.trim();
    final vehicleType = vehicleTypeRaw.isNotEmpty
        ? vehicleTypeRaw.toLowerCase()
        : 'suv';
    final transmission = _transmission.trim().toLowerCase();
    final pickupLocation = _fromAddressController.text.trim();
    final dropLocation = _toAddressController.text.trim();
    final fareText = _priceController.text.trim();
    final price = double.tryParse(fareText);
    final durationText = _durationController.text.trim();
    final durationVal = int.tryParse(durationText);

    // Identify missing required fields
    final List<String> missingFields = [];
    if (pickupLocation.isEmpty) missingFields.add('Pickup Location');
    if (dropLocation.isEmpty) missingFields.add('Drop Location');
    if (driverPhone.isEmpty) missingFields.add('Driver Phone Number');
    if (fareText.isEmpty) missingFields.add('Ride Price');
    if (_selectedDateTime == null) missingFields.add('Pickup Schedule');
    if (durationText.isEmpty) {
      missingFields.add(
        _serviceType == 'local' ? 'Duration Hours' : 'Duration Days',
      );
    }

    if (missingFields.isNotEmpty) {
      if (missingFields.length == 1) {
        final field = missingFields.first;
        if (field == 'Pickup Schedule') {
          _showErrorSnackBar('Please select $field');
        } else {
          _showErrorSnackBar('Please enter $field');
        }
      } else {
        _showErrorSnackBar(
          'Missing required fields: ${missingFields.join(", ")}',
        );
      }
      return null;
    }

    // Validate driver phone format
    if (driverPhone.length != 10 ||
        !RegExp(r'^\d{10}$').hasMatch(driverPhone)) {
      _showErrorSnackBar('Driver mobile number must be exactly 10 digits');
      return null;
    }

    // Validate location lengths
    if (pickupLocation.length < 3) {
      _showErrorSnackBar('Please enter a valid pickup location');
      return null;
    }
    if (dropLocation.length < 3) {
      _showErrorSnackBar('Please enter a valid destination location');
      return null;
    }
    if (pickupLocation.toLowerCase() == dropLocation.toLowerCase()) {
      _showErrorSnackBar('Pickup and drop locations cannot be identical');
      return null;
    }

    // Validate fare price
    if (price == null || price <= 0) {
      _showErrorSnackBar('Please enter a valid ride price greater than ₹0');
      return null;
    }

    // Validate duration
    if (durationVal == null || durationVal <= 0) {
      _showErrorSnackBar(
        _serviceType == 'local'
            ? 'Duration hours must be a valid number greater than 0'
            : 'Duration days must be a valid number greater than 0',
      );
      return null;
    }

    // Validate pickup schedule
    if (_selectedDateTime!.isBefore(
      DateTime.now().subtract(const Duration(minutes: 5)),
    )) {
      _showErrorSnackBar('Pickup schedule time cannot be in the past');
      return null;
    }

    if (!isFormValid) {
      _showErrorSnackBar('Please correct highlighted fields');
      return null;
    }

    final bool isLocal = _serviceType.trim().toLowerCase() == 'local';
    final bool isOneWay = _tripType.trim().toLowerCase() == 'one_way';

    // Validation: Outstation Round Trip requires trip inclusions checkbox selection
    if (!isLocal && !isOneWay) {
      if (!_foodAndRoomSelected) {
        _showErrorSnackBar(
          'Please select the trip inclusions checkbox before confirming booking',
        );
        return null;
      }
    }

    // Resolve dynamic note text from CommonChargesCache / HomeBloc state (outstation.round_trip.note)
    final charges =
        context.read<HomeBloc>().state.currentCharges ??
        CommonChargesCache.instance.currentCharges;

    if (_pickupLat != null &&
        _pickupLng != null &&
        _dropLat != null &&
        _dropLng != null) {
      final distanceLimit = charges?.resolveDistanceLimitKm(
            serviceType: _serviceType,
            tripType: _tripType,
            scheduleHour: _selectedDateTime?.hour,
          ) ??
          0.0;
      if (distanceLimit > 0) {
        const p = 0.017453292519943295;
        final a =
            0.5 -
            math.cos((_dropLat! - _pickupLat!) * p) / 2 +
            math.cos(_pickupLat! * p) *
                math.cos(_dropLat! * p) *
                (1 - math.cos((_dropLng! - _pickupLng!) * p)) /
                2;
        final distanceKm = 12742 * math.asin(math.sqrt(a));
        if (distanceKm > distanceLimit) {
          _showErrorSnackBar(
            'Distance (${distanceKm.toStringAsFixed(1)} km) exceeds the maximum ${distanceLimit.toInt()} km limit for this trip. Please select a closer destination or switch to Outstation.',
          );
          return null;
        }
      }
    }
    final dynamicNote = charges?.outstation?.roundTrip?.note.trim() ?? '';
    final String resolvedNote = dynamicNote.isNotEmpty
        ? dynamicNote
        : 'inclusive with food and room';

    // Build DtoDBookingRequestModel adhering exactly to API specs:
    // POST http://localhost:3000/api/driver/d-to-d-bookings
    // "totalAmount": pass ride price,
    // "baseAmount": "",
    // "driverFee": "",
    // "taxAmount": "",
    // "estimatedDistance": "",
    // "driverReturnOption": ["ret-bus", "ret-train"] if outstation & one_way, else []
    // "durationHours": if local replaces "durationDays"
    // "vehicleType": "",
    // "transmission": "",
    // "vehicleNumber": ""

    final List<String> returnOptions = <String>[];
    if (isOneWay) {
      if (_selectedReturnVehicles.isNotEmpty) {
        returnOptions.addAll(_selectedReturnVehicles);
      } else if (isLocal && _rapidoChargesSelected) {
        returnOptions.add('ret-rapido');
      } else if (!isLocal && _selectedOutstationTransit != null) {
        returnOptions.add('ret-$_selectedOutstationTransit');
      }
    } else if (!isLocal && !isOneWay) {
      if (_foodAndRoomSelected) {
        returnOptions.add(resolvedNote);
      }
    }

    // Format dates to strict UTC ISO format (e.g. 2026-11-15T08:00:00.000Z) before API call
    final String scheduledStartTimeUtc = DtoDBookingRequestModel.formatToUtcIso(
      _selectedDateTime!,
    );

    String? returnDateUtc;
    if (_tripType == 'round_trip' || _serviceType == 'outstation') {
      final calculatedReturnDate = isLocal
          ? _selectedDateTime!.add(Duration(hours: durationVal))
          : _selectedDateTime!.add(Duration(days: durationVal));
      returnDateUtc = DtoDBookingRequestModel.formatToUtcIso(
        calculatedReturnDate,
      );
    }

    final String? packageNote = (!isLocal && !isOneWay && _foodAndRoomSelected)
        ? resolvedNote
        : null;

    final request = DtoDBookingRequestModel(
      serviceType: _serviceType,
      tripType: _tripType,
      bookingMode: 'scheduled',
      scheduledStartTime: scheduledStartTimeUtc,
      durationHours: isLocal ? durationVal : null,
      durationDays: !isLocal ? durationVal : null,
      returnDate: returnDateUtc,
      pickupAddress: pickupLocation,
      pickupLng: _pickupLng ?? 78.4352,
      pickupLat: _pickupLat ?? 17.4156,
      dropAddress: dropLocation,
      dropLng: _dropLng ?? 80.6480,
      dropLat: _dropLat ?? 16.5062,
      vehicleType: vehicleType,
      transmission: transmission,
      vehicleNumber: '',
      numberOfPassengers: 4,
      driverReturnOption: returnOptions,
      packageNote: packageNote,
      baseAmount: '',
      driverFee: '',
      taxAmount: '',
      totalAmount: price % 1 == 0 ? price.toInt() : price,
      estimatedDistance: '',
      userNotes: _noteController.text.trim(),
    );
    return request;
  }

  void _onPostDriverBookingPressed(BuildContext rootContext) {
    FocusScope.of(context).unfocus();
    final request = _validateAndBuildDtoDRequest();
    if (request == null) return;
    _showPaymentMethodSheet(rootContext, request);
  }

  void _showPaymentMethodSheet(
    BuildContext rootContext,
    DtoDBookingRequestModel request,
  ) {
    final bloc = widget.homeBloc ?? rootContext.read<HomeBloc>();
    if ((bloc.state.currentCharges ??
            CommonChargesCache.instance.currentCharges) ==
        null) {
      bloc.add(LoadCommonChargesEvent(token: widget.customer?.token));
    }

    String tempSelected = _selectedPaymentMethod == 'razorpay'
        ? 'razorpay'
        : 'cash';

    showModalBottomSheet<void>(
      context: rootContext,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Payment Method',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.black,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Choose how you would like to pay',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: Colors.grey.shade600,
                            size: 22,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildPaymentRadioTile(
                      value: 'razorpay',
                      groupValue: tempSelected,
                      title: 'Online Payment (Razorpay)',
                      subtitle:
                          'Pay online securely via UPI, Card or NetBanking',
                      icon: Icons.account_balance_wallet_rounded,
                      iconColor: AppColors.info,
                      onChanged: (val) {
                        setModalState(() => tempSelected = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentRadioTile(
                      value: 'cash',
                      groupValue: tempSelected,
                      title: 'Cash Payment',
                      subtitle: 'Proceed with cash payment',
                      icon: Icons.payments_rounded,
                      iconColor: AppColors.secondary,
                      onChanged: (val) {
                        setModalState(() => tempSelected = val);
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          setState(() {
                            _selectedPaymentMethod = tempSelected;
                          });
                          _dispatchDtoDBooking(rootContext, request);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.info,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          tempSelected == 'razorpay'
                              ? 'Continue to Razorpay'
                              : 'Confirm Cash Booking',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentRadioTile({
    required String value,
    required String groupValue,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required ValueChanged<String> onChanged,
  }) {
    final bool isSelected = value == groupValue;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? iconColor.withValues(alpha: 0.06)
                : AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? iconColor : AppColors.border,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.hint,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<String>(
                value: value,
                groupValue: groupValue,
                activeColor: iconColor,
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dispatchDtoDBooking(
    BuildContext rootContext,
    DtoDBookingRequestModel request,
  ) {
    final driverPhone = _phoneController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final bloc = widget.homeBloc ?? rootContext.read<HomeBloc>();

    final charges =
        bloc.state.currentCharges ??
        CommonChargesCache.instance.currentCharges;
    final paymentConfig = charges?.paymentConfig;

    final String apiPaymentMethod =
        _selectedPaymentMethod == 'razorpay' ? 'online' : 'cash';
    final effectiveRequest = request.copyWith(paymentMethod: apiPaymentMethod);

    if (_selectedPaymentMethod == 'razorpay' && price > 0) {
      if (paymentConfig == null ||
          !paymentConfig.isEnabled ||
          paymentConfig.provider.toLowerCase() != 'razorpay' ||
          paymentConfig.keyId.trim().isEmpty) {
        _showErrorSnackBar(
          'Razorpay is not configured on this server (/api/common/charges).',
        );
        return;
      }

      _pendingDtoDRequest = effectiveRequest;
      _pendingDriverPhone = driverPhone;
      _pendingBookingPrice = price;
      _pendingBookingId = null;
      _pendingRazorpayOrderId = null;
      _lastRazorpayPaymentId = null;
      _lastRazorpayOrderId = null;
      _lastRazorpaySignature = null;
      _awaitingOnlineDtoDBookingSubmit = true;

      _submitDtoDBookingRequest(
        rootContext,
        effectiveRequest,
        driverPhone: driverPhone,
        price: price,
      );
      return;
    }

    _awaitingOnlineDtoDBookingSubmit = false;
    _submitDtoDBookingRequest(
      rootContext,
      effectiveRequest,
      driverPhone: driverPhone,
      price: price,
    );
  }

  void _submitDtoDBookingRequest(
    BuildContext rootContext,
    DtoDBookingRequestModel request, {
    required String driverPhone,
    required double price,
  }) {
    log('======================================================');
    log('🚀 [BookingDriverPage] Submitting D-to-D Booking API:');
    log('📦 Payload: ${request.toJson()}');
    log('======================================================');

    final bloc = widget.homeBloc ?? rootContext.read<HomeBloc>();

    bloc.add(
      CreateDtoDBookingEvent(
        request: request,
        token: widget.customer?.token,
        onSuccess: (booking) {
          if (!mounted) return;
          log(
            '✅ [BookingDriverPage] Booking created: ${booking.bookingId}, orderId=${booking.razorpayOrderId}',
          );

          if (_awaitingOnlineDtoDBookingSubmit && price > 0) {
            final charges =
                bloc.state.currentCharges ??
                CommonChargesCache.instance.currentCharges;
            final paymentConfig = charges?.paymentConfig;
            if (paymentConfig != null &&
                paymentConfig.isEnabled &&
                paymentConfig.provider.toLowerCase() == 'razorpay' &&
                paymentConfig.keyId.trim().isNotEmpty) {
              _pendingBookingId = booking.bookingId;
              _pendingRazorpayOrderId = booking.razorpayOrderId;
              rootContext.read<BookingPaymentBloc>().add(
                StartRazorpayPaymentEvent(
                  keyId: paymentConfig.keyId,
                  amountInInr: price,
                  currency: paymentConfig.currency,
                  bookingId: booking.bookingId,
                  orderId: booking.razorpayOrderId,
                  description: booking.bookingId.isNotEmpty
                      ? 'Driver Booking #${booking.bookingId}'
                      : 'Driver Booking Payment',
                  customerContact: driverPhone,
                ),
              );
              return;
            }
          }

          _pendingDtoDRequest = null;
          _pendingBookingId = null;
          _pendingRazorpayOrderId = null;
          _awaitingOnlineDtoDBookingSubmit = false;
          _lastRazorpayPaymentId = null;

          _completeDtoDBookingSuccess(
            rootContext,
            bookingId: booking.bookingId,
            driverPhone: driverPhone,
            price: price,
          );
        },
        onError: (errorMessage) {
          if (!mounted) return;
          log('❌ [BookingDriverPage] Booking submission failed: $errorMessage');
          _awaitingOnlineDtoDBookingSubmit = false;
          _pendingDtoDRequest = null;
          _showErrorSnackBar(errorMessage);
        },
      ),
    );
  }

  void _showDtoDVerifyPaymentRetryDialog(
    BuildContext rootContext, {
    required String errorMessage,
    required String bookingId,
    required String orderId,
    required String paymentId,
    required String signature,
  }) {
    final bloc = widget.homeBloc ?? rootContext.read<HomeBloc>();
    showDialog<void>(
      context: rootContext,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red.shade600),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Payment Verification Failed',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Razorpay payment succeeded, but verifying it with the server failed:\n\n$errorMessage',
              style: const TextStyle(fontSize: 13.5),
            ),
            if (paymentId.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Payment ID: $paymentId',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _awaitingOnlineDtoDBookingSubmit = false;
              _pendingDtoDRequest = null;
              _pendingBookingId = null;
              _pendingRazorpayOrderId = null;
              _pendingDriverPhone = null;
              _pendingBookingPrice = null;
              _lastRazorpayPaymentId = null;
              _lastRazorpayOrderId = null;
              _lastRazorpaySignature = null;
              bloc.add(ResetDtoDBookingPaymentVerificationEvent());
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              bloc.add(
                VerifyDtoDBookingPaymentEvent(
                  bookingId: bookingId,
                  razorpayOrderId: orderId,
                  razorpayPaymentId: paymentId,
                  razorpaySignature: signature,
                  token: widget.customer?.token,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.info,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry Verification'),
          ),
        ],
      ),
    );
  }

  void _completeDtoDBookingSuccess(
    BuildContext context, {
    required String bookingId,
    required String driverPhone,
    required double price,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      Navigator.of(context).pop();
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bookingId.isNotEmpty
                        ? 'Driver booking confirmed (#$bookingId)!'
                        : 'Driver booking posted successfully!',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Driver: +91 $driverPhone • ₹${price.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BookingPaymentBloc>(
      create: (_) => BookingPaymentBloc(),
      child: BlocListener<BookingPaymentBloc, BookingPaymentState>(
        listener: (context, paymentState) {
          if (paymentState.status == BookingPaymentStatus.success) {
            final paymentId = paymentState.paymentId ?? '';
            final orderId = (paymentState.orderId?.trim().isNotEmpty ?? false)
                ? paymentState.orderId!.trim()
                : (_pendingRazorpayOrderId ?? '');
            final signature = paymentState.signature ?? '';
            final bookingId =
                _pendingBookingId ?? paymentState.bookingId ?? '';

            _lastRazorpayPaymentId = paymentId;
            _lastRazorpayOrderId = orderId;
            _lastRazorpaySignature = signature;

            context.read<BookingPaymentBloc>().add(
              const ResetBookingPaymentEvent(),
            );

            final bloc = widget.homeBloc ?? context.read<HomeBloc>();
            bloc.add(
              VerifyDtoDBookingPaymentEvent(
                bookingId: bookingId,
                razorpayOrderId: orderId,
                razorpayPaymentId: paymentId,
                razorpaySignature: signature,
                token: widget.customer?.token,
              ),
            );
          } else if (paymentState.status == BookingPaymentStatus.failure) {
            final unpaidId = _pendingBookingId;
            _pendingBookingId = null;
            _pendingRazorpayOrderId = null;
            _pendingDriverPhone = null;
            _pendingBookingPrice = null;
            _pendingDtoDRequest = null;
            _lastRazorpayPaymentId = null;
            _lastRazorpayOrderId = null;
            _lastRazorpaySignature = null;
            _awaitingOnlineDtoDBookingSubmit = false;
            final bloc = widget.homeBloc ?? context.read<HomeBloc>();
            if (unpaidId != null && unpaidId.isNotEmpty) {
              unawaited(
                bloc.remoteDataSource
                    .cancelExpiredBooking(
                      rideId: unpaidId,
                      token: widget.customer?.token ?? bloc.driverToken,
                      reason: 'Online payment cancelled or failed',
                    )
                    .catchError((_) {}),
              );
            }
            bloc.add(ClearDtoDBookingStatusEvent());
            bloc.add(ResetDtoDBookingPaymentVerificationEvent());
            _showErrorSnackBar(
              paymentState.errorMessage ??
                  'Payment failed or was cancelled. Please try again.',
            );
            context.read<BookingPaymentBloc>().add(
              const ResetBookingPaymentEvent(),
            );
          }
        },
        child: BlocListener<HomeBloc, HomeState>(
          listenWhen: (previous, current) =>
              previous.dtoDPaymentVerified != current.dtoDPaymentVerified ||
              (current.dtoDPaymentVerifyError != null &&
                  previous.dtoDPaymentVerifyError !=
                      current.dtoDPaymentVerifyError),
          listener: (context, homeState) {
            if (homeState.dtoDPaymentVerified) {
              final verifyResp = homeState.dtoDPaymentVerifyResponse;
              final bool alreadyPaid = verifyResp?['alreadyPaid'] == true;
              final String? serverMsg = verifyResp?['message']?.toString();
              final Map<String, dynamic>? respData =
                  verifyResp?['data'] is Map<String, dynamic>
                  ? verifyResp!['data'] as Map<String, dynamic>
                  : null;

              final bookingId =
                  _pendingBookingId ??
                  respData?['bookingId']?.toString() ??
                  respData?['jobId']?.toString() ??
                  '';
              final driverPhone =
                  _pendingDriverPhone ?? _phoneController.text.trim();
              final price =
                  _pendingBookingPrice ??
                  (double.tryParse(_priceController.text.trim()) ?? 0.0);

              _pendingBookingId = null;
              _pendingRazorpayOrderId = null;
              _pendingDriverPhone = null;
              _pendingBookingPrice = null;
              _pendingDtoDRequest = null;
              _lastRazorpayPaymentId = null;
              _lastRazorpayOrderId = null;
              _lastRazorpaySignature = null;
              _awaitingOnlineDtoDBookingSubmit = false;

              final bloc = widget.homeBloc ?? context.read<HomeBloc>();
              bloc.add(ResetDtoDBookingPaymentVerificationEvent());

              if (alreadyPaid) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      (serverMsg != null && serverMsg.trim().isNotEmpty)
                          ? serverMsg
                          : 'Payment is already verified',
                    ),
                    backgroundColor: AppColors.secondary,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }

              _completeDtoDBookingSuccess(
                context,
                bookingId: bookingId,
                driverPhone: driverPhone,
                price: price,
              );
              return;
            }

            if (homeState.dtoDPaymentVerifyError != null &&
                homeState.dtoDPaymentVerifyError!.isNotEmpty) {
              _showDtoDVerifyPaymentRetryDialog(
                context,
                errorMessage: homeState.dtoDPaymentVerifyError!,
                bookingId: _pendingBookingId ?? '',
                orderId:
                    _lastRazorpayOrderId ?? _pendingRazorpayOrderId ?? '',
                paymentId: _lastRazorpayPaymentId ?? '',
                signature: _lastRazorpaySignature ?? '',
              );
            }
          },
          child: Scaffold(
          backgroundColor: AppColors.lightBackground,
          appBar: _buildAppBar(),
          bottomNavigationBar: _buildBottomActionBar(),
          body: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Clean, Light Header Info Banner (NO black background)
                      _buildHeaderInfoStrip(),

                      const SizedBox(height: 12),

                      // Section 1: Compact Route Card (Uber-style timeline)
                      _buildRouteCard(),

                      const SizedBox(height: 12),

                      // Section 2: Service & Trip Journey Type
                      _buildServiceAndTripTypeCard(),

                      const SizedBox(height: 12),

                      // Section 3: Compact Schedule & Duration (2-Column Space-Efficient Card)
                      _buildScheduleAndDurationCard(),

                      const SizedBox(height: 12),

                      // Section 4: Compact Driver Mobile & Fare Details
                      _buildDriverAndFareCard(),

                      const SizedBox(height: 12),

                      // Section 5: Vehicle & Transmission Options
                      _buildVehicleAndTransmissionCard(),

                      const SizedBox(height: 12),

                      // Section 6: Trip Note
                      _buildTripNoteCard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _fromAddressController.clear();
      _toAddressController.clear();
      _pickupLat = null;
      _pickupLng = null;
      _dropLat = null;
      _dropLng = null;
      _phoneController.clear();
      _priceController.clear();
      _vehicleTypeController.text = 'suv';
      _serviceType = 'local';
      _tripType = 'one_way';
      _transmission = 'manual';
      _rapidoChargesSelected = false;
      _selectedOutstationTransit = null;
      _foodAndRoomSelected = false;
      _selectedReturnVehicles.clear();
      _durationController.text = '2';
      final now = DateTime.now();
      _selectedDateTime = DateTime(
        now.year,
        now.month,
        now.day + 1,
        now.hour,
        now.minute,
      ).add(const Duration(minutes: 30));
      _updateDateTimeDisplay();
    });
  }

  /// Clean, Modern AppBar following CarDriver Theme
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.lightSurface,
      elevation: 0.5,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppColors.textPrimaryLight,
          size: 20,
        ),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            Navigator.pop(context);
          }
        },
      ),
      title: Text(
        'Booking Driver',
        style: AppTypography.headingSmall(color: AppColors.textPrimaryLight)
            .copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          tooltip: 'Reset Form',
          icon: const Icon(
            Icons.refresh_rounded,
            size: 20,
            color: AppColors.textMutedLight,
          ),
          onPressed: _resetForm,
        ),
        const SizedBox(width: 6),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: AppColors.lightCardBorder, height: 1),
      ),
    );
  }

  /// Clean Light Header Strip following CarDriver Brand Theme
  Widget _buildHeaderInfoStrip() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightCardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.lightOrange,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Icon(
              Icons.directions_car_rounded,
              size: 20,
              color: AppColors.info,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Driver-to-Driver Ride',
                  style: AppTypography.headingSmall(
                    color: AppColors.textPrimaryLight,
                  ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Broadcast booking to active network',
                  style: AppTypography.bodySmall(
                    color: AppColors.textMutedLight,
                  ).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Section 1: Compact Route Card (Uber-Style Timeline)
  Widget _buildRouteCard() {
    final hasFrom = _fromAddressController.text.isNotEmpty;
    final hasTo = _toAddressController.text.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightCardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          // 1. Pickup Row
          InkWell(
            onTap: () => _openMapPicker(isPickup: true),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PICKUP POINT',
                          style:
                              AppTypography.badgeText(
                                color: AppColors.success,
                              ).copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                        ),
                        Text(
                          hasFrom
                              ? _fromAddressController.text
                              : 'Tap to select pickup point on map',
                          style:
                              AppTypography.bodyMedium(
                                color: hasFrom
                                    ? AppColors.textPrimaryLight
                                    : AppColors.textMutedLight,
                              ).copyWith(
                                fontSize: 13,
                                fontWeight: hasFrom
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (hasFrom)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _fromAddressController.clear();
                          _pickupLat = null;
                          _pickupLng = null;
                        });
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.textMutedLight,
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.lightInputFill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.map_rounded,
                      size: 16,
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Micro Connector
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                Container(
                  width: 2,
                  height: 14,
                  color: AppColors.lightCardBorder,
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: Divider(
                    height: 1,
                    thickness: 0.8,
                    color: AppColors.lightInputFill,
                  ),
                ),
              ],
            ),
          ),

          // 2. Drop Row
          InkWell(
            onTap: () => _openMapPicker(isPickup: false),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.lightOrange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.info,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DROP DESTINATION',
                          style:
                              AppTypography.badgeText(
                                color: AppColors.info,
                              ).copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                        ),
                        Text(
                          hasTo
                              ? _toAddressController.text
                              : 'Tap to select destination on map',
                          style:
                              AppTypography.bodyMedium(
                                color: hasTo
                                    ? AppColors.textPrimaryLight
                                    : AppColors.textMutedLight,
                              ).copyWith(
                                fontSize: 13,
                                fontWeight: hasTo
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (hasTo)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _toAddressController.clear();
                          _dropLat = null;
                          _dropLng = null;
                        });
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.textMutedLight,
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.lightInputFill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.map_rounded,
                      size: 16,
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Section 2: Service & Trip Type (Compact Segmented Tabs)
  Widget _buildServiceAndTripTypeCard() {
    final isLocal = _serviceType == 'local';
    final isOneWay = _tripType == 'one_way';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Service Type Segmented Selector
          Row(
            children: [
              Expanded(
                child: _buildSegmentOption(
                  title: 'Local',
                  subtitle: 'Within city',
                  icon: Icons.apartment_rounded,
                  isSelected: isLocal,
                  onTap: () {
                    if (!isLocal) {
                      setState(() {
                        _serviceType = 'local';
                        _selectedReturnVehicles.clear();
                        if (_durationController.text.trim().isEmpty ||
                            _durationController.text.trim() == '1') {
                          _durationController.text = '2';
                        }
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSegmentOption(
                  title: 'Outstation',
                  subtitle: 'Inter-city',
                  icon: Icons.explore_rounded,
                  isSelected: !isLocal,
                  onTap: () {
                    if (isLocal) {
                      setState(() {
                        _serviceType = 'outstation';
                        _selectedReturnVehicles.clear();
                        if (_durationController.text.trim().isEmpty ||
                            _durationController.text.trim() == '2') {
                          _durationController.text = '1';
                        }
                      });
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 2: Trip Type Segmented Selector
          Row(
            children: [
              Expanded(
                child: _buildSegmentOption(
                  title: 'One Way',
                  subtitle: 'Single drop',
                  icon: Icons.arrow_forward_rounded,
                  isSelected: isOneWay,
                  onTap: () {
                    if (_tripType != 'one_way') {
                      setState(() {
                        _tripType = 'one_way';
                        _selectedReturnVehicles.clear();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSegmentOption(
                  title: 'Round Trip',
                  subtitle: 'Return journey',
                  icon: Icons.sync_alt_rounded,
                  isSelected: !isOneWay,
                  onTap: () {
                    if (_tripType != 'round_trip') {
                      setState(() {
                        _tripType = 'round_trip';
                        _selectedReturnVehicles.clear();
                      });
                    }
                  },
                ),
              ),
            ],
          ),

          // Conditional Additional Charges (Return Vehicles / Trip Includes)
          if (_shouldShowAdditionalCharges) ...[
            const SizedBox(height: 10),
            _buildAdditionalChargesCard(),
          ],
        ],
      ),
    );
  }

  /// Section 3: Compact Schedule & Duration (2-Column Space-Efficient Card)
  Widget _buildScheduleAndDurationCard() {
    final isLocal = _serviceType == 'local';
    final durationVal = _durationController.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightCardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Column 1: Schedule Picker
                Expanded(
                  child: InkWell(
                    onTap: _pickDateTime,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.lightInputFill,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.lightCardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: AppColors.info,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'SCHEDULE',
                                style:
                                    AppTypography.badgeText(
                                      color: AppColors.info,
                                    ).copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedDateTime != null &&
                                    _dateTimeController.text.isNotEmpty
                                ? _dateTimeController.text
                                : 'Select Time',
                            style:
                                AppTypography.bodyMedium(
                                  color: AppColors.textPrimaryLight,
                                ).copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Column 2: Duration Stepper
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightInputFill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.lightCardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: AppColors.info,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isLocal ? 'DURATION' : 'DAYS',
                              style:
                                  AppTypography.badgeText(
                                    color: AppColors.info,
                                  ).copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Decrement
                            InkWell(
                              onTap: _decrementDuration,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: AppColors.lightOrange,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.remove,
                                    size: 16,
                                    color: AppColors.info,
                                  ),
                                ),
                              ),
                            ),
                            // Value Display
                            Text(
                              isLocal
                                  ? '$durationVal ${durationVal == "1" ? "hr" : "hrs"}'
                                  : '$durationVal ${durationVal == "1" ? "day" : "days"}',
                              style:
                                  AppTypography.headingSmall(
                                    color: AppColors.textPrimaryLight,
                                  ).copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            // Increment
                            InkWell(
                              onTap: _incrementDuration,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: AppColors.lightOrange,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.add,
                                    size: 16,
                                    color: AppColors.info,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  /// Section 4: Compact Driver Mobile & Fare Details
  Widget _buildDriverAndFareCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightCardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Driver Mobile Field (Left Column)
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Driver Mobile',
                  style: AppTypography.bodyMedium(
                    color: AppColors.textPrimaryLight,
                  ).copyWith(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style:
                      AppTypography.inputText(
                        color: AppColors.textPrimaryLight,
                      ).copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                  cursorColor: AppColors.info,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: InputDecoration(
                    hintText: '9876543210',
                    hintStyle: AppTypography.inputHint(
                      color: AppColors.textMutedLight,
                    ).copyWith(fontSize: 12.5),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                    prefixIcon: Container(
                      padding: const EdgeInsets.only(left: 8, right: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '+91',
                            style:
                                AppTypography.inputText(
                                  color: AppColors.textPrimaryLight,
                                ).copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            height: 14,
                            width: 1,
                            color: AppColors.lightCardBorder,
                          ),
                        ],
                      ),
                    ),
                    suffixIcon: _phoneController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _phoneController.clear();
                              setState(() {});
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppColors.textMutedLight,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.lightInputFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    errorMaxLines: 3,
                    errorStyle: AppTypography.inputError(
                      color: AppColors.error,
                    ).copyWith(fontSize: 10.5, height: 1.25),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.lightCardBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.lightCardBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.info,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.2,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter 10-digit driver mobile number';
                    }
                    final trimmed = value.trim();
                    if (trimmed.length != 10 ||
                        !RegExp(r'^\d{10}$').hasMatch(trimmed)) {
                      return 'Driver mobile number must be 10 digits';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // 2. Ride Fare Field (Right Column)
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ride Price',
                      style: AppTypography.bodyMedium(
                        color: AppColors.textPrimaryLight,
                      ).copyWith(fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                    Text(
                      'Fare (₹)',
                      style: AppTypography.bodySmall(
                        color: AppColors.textMutedLight,
                      ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: AppTypography.headingSmall(
                    color: AppColors.textPrimaryLight,
                  ).copyWith(fontSize: 15, fontWeight: FontWeight.w800),
                  cursorColor: AppColors.info,
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: AppTypography.inputHint(
                      color: AppColors.textMutedLight,
                    ).copyWith(fontSize: 15),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '₹',
                            style:
                                AppTypography.headingSmall(
                                  color: AppColors.info,
                                ).copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            height: 14,
                            width: 1,
                            color: AppColors.lightCardBorder,
                          ),
                        ],
                      ),
                    ),
                    suffixIcon: _priceController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _priceController.clear();
                              setState(() {});
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppColors.textMutedLight,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.lightInputFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    errorMaxLines: 3,
                    errorStyle: AppTypography.inputError(
                      color: AppColors.error,
                    ).copyWith(fontSize: 10.5, height: 1.25),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.lightCardBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.lightCardBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.info,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.2,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter ride price / fare';
                    }
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid price greater than ₹0';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Section 5: Vehicle Category & Transmission
  Widget _buildVehicleAndTransmissionCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vehicle Category',
            style: GoogleFonts.inter(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildVehicleCategoryCard(
                  typeKey: 'suv',
                  title: 'SUV',
                  subtitle: '6-7 Seater',
                  icon: Icons.directions_car_filled_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildVehicleCategoryCard(
                  typeKey: 'sedan',
                  title: 'Sedan',
                  subtitle: '4 Seater',
                  icon: Icons.directions_car_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildVehicleCategoryCard(
                  typeKey: 'hatchback',
                  title: 'Hatchback',
                  subtitle: 'Compact',
                  icon: Icons.minor_crash_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Transmission',
            style: GoogleFonts.inter(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildSegmentOption(
                  title: 'Manual',
                  subtitle: 'Manual gear',
                  icon: Icons.tune_rounded,
                  isSelected: _transmission == 'manual',
                  onTap: () {
                    if (_transmission != 'manual') {
                      setState(() => _transmission = 'manual');
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSegmentOption(
                  title: 'Automatic',
                  subtitle: 'Auto gear',
                  icon: Icons.directions_car_rounded,
                  isSelected: _transmission == 'automatic',
                  onTap: () {
                    if (_transmission != 'automatic') {
                      setState(() => _transmission = 'automatic');
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section 6: Trip Note
  Widget _buildTripNoteCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trip Notes / Special Instructions',
            style: GoogleFonts.inter(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _noteController,
            keyboardType: TextInputType.multiline,
            maxLines: 3,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
            cursorColor: AppColors.info,
            decoration: InputDecoration(
              hintText: 'Enter pickup notes or instructions for driver...',
              hintStyle: GoogleFonts.inter(
                color: AppColors.hint,
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
              suffixIcon: _noteController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _noteController.clear();
                        setState(() {});
                      },
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.hint,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.info,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Vehicle Type Selection Card
  Widget _buildVehicleCategoryCard({
    required String typeKey,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected =
        _vehicleTypeController.text.trim().toLowerCase() == typeKey;

    return InkWell(
      onTap: () {
        setState(() {
          _vehicleTypeController.text = typeKey;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.lightOrange
              : AppColors.lightInputFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.info
                : AppColors.lightCardBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AppColors.info
                  : AppColors.textMutedLight,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style:
                  AppTypography.headingSmall(
                    color: isSelected
                        ? AppColors.info
                        : AppColors.textPrimaryLight,
                  ).copyWith(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    fontSize: 12.5,
                  ),
            ),
            Text(
              subtitle,
              style: AppTypography.bodySmall(
                color: isSelected
                    ? AppColors.info
                    : AppColors.textMutedLight,
              ).copyWith(fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }

  /// Segmented pill tab button
  Widget _buildSegmentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.lightOrange
              : AppColors.lightInputFill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.info
                : AppColors.lightCardBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected
                  ? AppColors.info
                  : AppColors.textMutedLight,
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style:
                      AppTypography.headingSmall(
                        color: isSelected
                            ? AppColors.info
                            : AppColors.textPrimaryLight,
                      ).copyWith(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall(
                    color: isSelected
                        ? AppColors.info
                        : AppColors.textMutedLight,
                  ).copyWith(fontSize: 9.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Determines if any additional charges widget should be rendered
  bool get _shouldShowAdditionalCharges {
    final bool isLocal = _serviceType.trim().toLowerCase() == 'local';
    final bool isOneWay = _tripType.trim().toLowerCase() == 'one_way';

    if (isLocal && isOneWay) return true;
    if (!isLocal && isOneWay) return true;
    if (!isLocal && !isOneWay) return true;
    return false;
  }

  /// Conditional Additional Charges Widget switcher
  Widget _buildAdditionalChargesCard() {
    final bool isLocal = _serviceType.trim().toLowerCase() == 'local';
    final bool isOneWay = _tripType.trim().toLowerCase() == 'one_way';

    if (isLocal && isOneWay) {
      return _buildReturnVehiclesSelector(isLocal: true);
    }
    if (!isLocal && isOneWay) {
      return _buildReturnVehiclesSelector(isLocal: false);
    }
    if (!isLocal && !isOneWay) {
      return _buildFoodAndRoomMaintenanceCard();
    }
    return const SizedBox.shrink();
  }

  /// Displays returnVehicles dynamically from API as horizontally scrollable selectable checkbox items.
  Widget _buildReturnVehiclesSelector({required bool isLocal}) {
    return BlocBuilder<HomeBloc, HomeState>(
      buildWhen: (prev, current) =>
          prev.isLoadingCommonCharges != current.isLoadingCommonCharges ||
          prev.commonChargesList != current.commonChargesList,
      builder: (context, state) {
        final charges = state.currentCharges;
        final List<String> vehicles = isLocal
            ? (charges?.local?.oneWay?.returnVehicles ?? const [])
            : (charges?.outstation?.oneWay?.returnVehicles ?? const []);

        if (state.isLoadingCommonCharges && vehicles.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.info,
                ),
              ),
            ),
          );
        }

        if (vehicles.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLocal ? 'Return Transit' : 'Return Travel Option',
              style: AppTypography.bodySmall(
                color: AppColors.textMutedLight,
              ).copyWith(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: vehicles.map((vehicle) {
                  final isSelected = _selectedReturnVehicles.contains(vehicle);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _buildReturnVehicleChip(
                      vehicle: vehicle,
                      isSelected: isSelected,
                      isLocal: isLocal,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedReturnVehicles.remove(vehicle);
                          } else {
                            _selectedReturnVehicles.clear();
                            _selectedReturnVehicles.add(vehicle);
                          }
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Single selectable vehicle card item with checkbox
  Widget _buildReturnVehicleChip({
    required String vehicle,
    required bool isSelected,
    required bool isLocal,
    required VoidCallback onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.lightOrange : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected
              ? AppColors.info
              : AppColors.lightCardBorder,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.info
                        : AppColors.transparent,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.info
                          : AppColors.lightCardBorder,
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: AppColors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 6),
                Icon(
                  _getTransitIcon(vehicle),
                  size: 15,
                  color: isSelected
                      ? AppColors.info
                      : AppColors.textMutedLight,
                ),
                const SizedBox(width: 6),
                Text(
                  vehicle,
                  style:
                      AppTypography.bodySmall(
                        color: isSelected
                            ? AppColors.info
                            : AppColors.textSecondaryLight,
                      ).copyWith(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Maps vehicle name to an intuitive icon
  IconData _getTransitIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('bus')) {
      return Icons.directions_bus_filled_rounded;
    } else if (lower.contains('train') || lower.contains('metro')) {
      return Icons.train_rounded;
    } else if (lower.contains('cab') || lower.contains('taxi')) {
      return Icons.local_taxi_rounded;
    } else if (lower.contains('auto') || lower.contains('rickshaw')) {
      return Icons.electric_rickshaw_rounded;
    } else if (lower.contains('bike') ||
        lower.contains('rapido') ||
        lower.contains('two')) {
      return Icons.two_wheeler_rounded;
    } else {
      return Icons.directions_car_rounded;
    }
  }

  /// Condition 3: Outstation + Round Trip -> Trip Includes Checkbox Card
  Widget _buildFoodAndRoomMaintenanceCard() {
    return BlocBuilder<HomeBloc, HomeState>(
      buildWhen: (prev, current) =>
          prev.isLoadingCommonCharges != current.isLoadingCommonCharges ||
          prev.commonChargesList != current.commonChargesList,
      builder: (context, state) {
        final charges =
            state.currentCharges ?? CommonChargesCache.instance.currentCharges;
        final String noteText =
            charges?.outstation?.roundTrip?.note.trim() ??
            CommonChargesCache
                .instance
                .currentCharges
                ?.outstation
                ?.roundTrip
                ?.note
                .trim() ??
            'inclusive with food and room';

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _foodAndRoomSelected
                ? AppColors.success.withValues(alpha: 0.1)
                : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _foodAndRoomSelected
                  ? AppColors.success
                  : AppColors.lightCardBorder,
              width: _foodAndRoomSelected ? 1.5 : 1.0,
            ),
          ),
          child: Material(
            color: AppColors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                setState(() {
                  _foodAndRoomSelected = !_foodAndRoomSelected;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _foodAndRoomSelected
                            ? AppColors.success.withValues(alpha: 0.2)
                            : AppColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.hotel_rounded,
                          size: 18,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Trip Includes',
                            style:
                                AppTypography.headingSmall(
                                  color: AppColors.textPrimaryLight,
                                ).copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            noteText.isNotEmpty
                                ? noteText
                                : 'inclusive with food and room',
                            style:
                                AppTypography.bodySmall(
                                  color: _foodAndRoomSelected
                                      ? AppColors.textPrimaryLight
                                      : AppColors.textMutedLight,
                                ).copyWith(
                                  fontSize: 11,
                                  fontWeight: _foodAndRoomSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: _foodAndRoomSelected
                            ? AppColors.success
                            : AppColors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: _foodAndRoomSelected
                              ? AppColors.success
                              : AppColors.lightCardBorder,
                          width: 1.6,
                        ),
                      ),
                      child: _foodAndRoomSelected
                          ? const Center(
                              child: Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: AppColors.white,
                              ),
                            )
                          : null,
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

  /// Sticky Bottom Action Bar with Real-time Summary (CarDriver Theme)
  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.lightSurface,
        border: const Border(
          top: BorderSide(color: AppColors.lightCardBorder, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            final isSubmitting =
                state.isSubmittingDtoDBooking || state.isVerifyingDtoDPayment;
            return SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () => _onPostDriverBookingPressed(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.info,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF93C5FD),
                  elevation: 2,
                  shadowColor: AppColors.info.withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.zero,
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: isSubmitting
                        ? null
                        : const LinearGradient(
                            colors: [AppColors.info, AppColors.info],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Container(
                    alignment: Alignment.center,
                    child: isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Post Driver Booking',
                                style:
                                    AppTypography.buttonPrimary(
                                      color: Colors.white,
                                    ).copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.flash_on_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
