import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../../core/services/firebase_messaging_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  final List<TextEditingController> _otpControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  bool _isOtpSentLocal = false;
  bool _isSubmittingOtp = false;
  bool _keepMeSignedIn = true;
  late final PageController _pageController;
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final authBloc = context.read<AuthBloc>();
        if (authBloc.state.introBanners.isEmpty) {
          authBloc.add(const LoadIntroBannersEvent());
        }
      }
    });
  }

  void _startAutoScroll(int bannerCount) {
    if (bannerCount <= 1) return;
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;
      final nextPage = (_pageController.page?.round() ?? 0) + 1;
      _pageController.animateToPage(
        nextPage % bannerCount,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    for (var c in _otpControllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _returnToPhoneInput() {
    for (final f in _focusNodes) {
      f.unfocus();
    }
    FocusScope.of(context).unfocus();

    setState(() {
      _isOtpSentLocal = false;
      _isSubmittingOtp = false;
      for (var c in _otpControllers) {
        c.clear();
      }
    });

    context.read<AuthBloc>().add(const ResetAuthEvent());

    if (_phoneController.text.isNotEmpty) {
      _phoneController.selection = TextSelection.fromPosition(
        TextPosition(offset: _phoneController.text.length),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _phoneFocusNode.requestFocus();
      }
    });
  }

  void _onSendOtp() {
    final authState = context.read<AuthBloc>().state;
    if (authState.isLoading) return;

    final raw = _phoneController.text.trim();
    final phone = raw.replaceAll(RegExp(r'\D'), '');

    if (raw.isEmpty) {
      AppSnackBar.showError(context, 'Please enter a mobile number.');
      return;
    }

    if (phone.length != 10) {
      AppSnackBar.showError(
        context,
        'Mobile number must be exactly 10 digits.',
      );
      return;
    }

    if (_phoneFormKey.currentState?.validate() ?? false) {
      _phoneFocusNode.unfocus();
      // Send the digits-only phone and device FCM token for push notifications
      final fcmToken = FirebaseMessagingService.cachedToken ?? '';
      context.read<AuthBloc>().add(
        SendOtpEvent(phone: phone, fcmToken: fcmToken),
      );
    }
  }

  void _onVerifyOtp() {
    final authState = context.read<AuthBloc>().state;
    if (_isSubmittingOtp || authState.isLoading) return;

    final otp = _otpControllers.map((c) => c.text.trim()).join();
    if (otp.length != 4) {
      AppSnackBar.showError(context, 'Please enter exactly 4 digits for OTP.');
      return;
    }

    setState(() => _isSubmittingOtp = true);

    // Use digits-only phone — must match what was sent in sendOtp.
    final phone = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');
    context.read<AuthBloc>().add(VerifyOtpEvent(phone: phone, otp: otp));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    //final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) {
        // Prevent duplicate SnackBar/indicator displays when non-auth events (such as banner timer scroll) emit new states
        if (previous.status != current.status) return true;
        if (current.status == AuthStatus.error &&
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null) {
          return true;
        }
        if (previous.introBanners.isEmpty && current.introBanners.isNotEmpty) {
          return true;
        }
        return false;
      },
      listener: (context, state) {
        if (_isSubmittingOtp && state.status != AuthStatus.loading) {
          setState(() {
            _isSubmittingOtp = false;
          });
        }

        if (state.introBanners.isNotEmpty && _autoScrollTimer == null) {
          _startAutoScroll(state.introBanners.length);
        }

        if (state.status == AuthStatus.error && state.errorMessage != null) {
          if (state.pendingPhoneNumber == null) {
            if (_isOtpSentLocal) {
              setState(() {
                _isOtpSentLocal = false;
              });
            }
          }
          AppSnackBar.showError(context, state.errorMessage!);
        } else if (state.status == AuthStatus.otpSent &&
            state.pendingPhoneNumber != null) {
          if (!_isOtpSentLocal) {
            setState(() {
              _isOtpSentLocal = true;
            });
          }
          AppSnackBar.showSuccess(
            context,
            'OTP code sent to ${state.pendingPhoneNumber}!',
          );
          // No longer navigating to OtpVerificationPage! We stay on the same page.
        } else if (state.status == AuthStatus.registrationRequired) {
          AppSnackBar.showSuccess(
            context,
            'OTP verified! Please complete your driver registration.',
          );
          context.go(AppRoutes.register);
        } else if (state.status == AuthStatus.authenticated) {
          if (state.driver != null) {
            AppSnackBar.showSuccess(context, 'Welcome, ${state.driver!.name}!');
            context.go(AppRoutes.driverDashboard, extra: state.driver);
          } else if (state.customer != null) {
            AppSnackBar.showSuccess(
              context,
              'Welcome back, ${state.customer!.name}!',
            );
            context.go(AppRoutes.customerHome, extra: state.customer);
          }
        }
      },
      builder: (context, state) {
        final isOtpSent =
            (_isOtpSentLocal || state.status == AuthStatus.otpSent) &&
            state.pendingPhoneNumber != null;

        return PopScope(
          canPop: !isOtpSent,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (isOtpSent) {
              _returnToPhoneInput();
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.darkBackground,
            body: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Stack(
                children: [
                  SizedBox(
                    height: size.height * 0.5,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // 1. PageView / Background Image from API
                        if (state.introBanners.isNotEmpty)
                          PageView.builder(
                            controller: _pageController,
                            itemCount: state.introBanners.length,
                            onPageChanged: (index) {
                              context.read<AuthBloc>().add(
                                IntroBannerPageChangedEvent(index),
                              );
                            },
                            itemBuilder: (context, index) {
                              final banner = state.introBanners[index];
                              final fullUrl = ApiEndpoints.resolveImageUrl(
                                banner.imageUrl,
                              );

                              return Container(
                                width: double.infinity,
                                height: double.infinity,
                                color: const Color(0xFF1B2838),
                                child: fullUrl.isNotEmpty
                                    ? Image.network(
                                        fullUrl,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.center,
                                        gaplessPlayback: true,
                                        filterQuality: FilterQuality.medium,
                                        frameBuilder:
                                            (
                                              context,
                                              child,
                                              frame,
                                              wasSynchronouslyLoaded,
                                            ) {
                                              if (wasSynchronouslyLoaded ||
                                                  frame != null) {
                                                return child;
                                              }
                                              return Container(
                                                color: const Color(0xFF1B2838),
                                              );
                                            },
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) {
                                            return child;
                                          }
                                          return Container(
                                            color: const Color(0xFF1B2838),
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                value:
                                                    loadingProgress
                                                            .expectedTotalBytes !=
                                                        null
                                                    ? loadingProgress
                                                              .cumulativeBytesLoaded /
                                                          loadingProgress
                                                              .expectedTotalBytes!
                                                    : null,
                                                valueColor:
                                                    const AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white54),
                                              ),
                                            ),
                                          );
                                        },
                                        errorBuilder:
                                            (
                                              context,
                                              error,
                                              stackTrace,
                                            ) => Image.asset(
                                              'assets/images/car_driver.jpg',
                                              fit: BoxFit.cover,
                                              alignment: Alignment.topCenter,
                                              gaplessPlayback: true,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Container(
                                                    color: const Color(
                                                      0xFF1B2838,
                                                    ),
                                                  ),
                                            ),
                                      )
                                    : Image.asset(
                                        'assets/images/car_driver.jpg',
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                        gaplessPlayback: true,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Container(
                                                  color: const Color(
                                                    0xFF1B2838,
                                                  ),
                                                ),
                                      ),
                              );
                            },
                          )
                        else
                          // Fallback while loading or offline
                          Image.asset(
                            'assets/images/car_driver.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            gaplessPlayback: true,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: const Color(0xFF1B2838)),
                          ),

                        // 2. Gradient overlay to ensure text is readable
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.6),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.2),
                              ],
                            ),
                          ),
                        ),

                        // 3. Branding Header (Logo and "Ready to Drive?" text)
                        Positioned(
                          top: 60,
                          left: 24,
                          right: 24,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Stack(
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFE94E34),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      Positioned(
                                        left: 8,
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFFF2A33A,
                                            ).withValues(alpha: 0.9),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  "Ready to Drive?",
                                  style:
                                      const TextStyle(
                                        fontSize: 32,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ).copyWith(
                                        shadows: [
                                          Shadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.3,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 4. Animated Page Indicator Dots (positioned just above the form sheet)
                        if (state.introBanners.length > 1)
                          Positioned(
                            top: (size.height * 0.4) - 24,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                state.introBanners.length,
                                (index) {
                                  final isActive =
                                      index == state.currentBannerIndex;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutCubic,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    width: isActive ? 22 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? Colors.white
                                          : Colors.white.withValues(
                                              alpha: 0.45,
                                            ),
                                      borderRadius: BorderRadius.circular(3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.3,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  Container(
                    margin: EdgeInsets.only(top: size.height * 0.4),
                    constraints: BoxConstraints(minHeight: size.height * 0.6),
                    width: double.infinity,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(0, 100 * (1 - value)),
                          child: Opacity(opacity: value, child: child),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(32),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 30,
                                offset: const Offset(0, -10),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 32,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Driver Login',
                                      style: TextStyle(
                                        fontSize: 24,
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    height: 48,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Positioned(
                                            left: 10,
                                            child: Container(
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: AppColors.secondary
                                                    .withValues(alpha: 0.8),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              Form(
                                key: _phoneFormKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Enter your mobile number to continue',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    TextFormField(
                                      controller: _phoneController,
                                      focusNode: _phoneFocusNode,
                                      keyboardType: TextInputType.phone,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                      ),
                                      maxLength: 10,
                                      readOnly: isOtpSent,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      decoration: InputDecoration(
                                        labelText: 'Mobile Number',
                                        labelStyle: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                        hintText: '1234567890',
                                        hintStyle: const TextStyle(
                                          color: Colors.black38,
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.phone,
                                          color: AppColors.primary,
                                        ),
                                        suffixIcon: isOtpSent
                                            ? IconButton(
                                                icon: const Icon(
                                                  Icons.edit,
                                                  color: AppColors.primary,
                                                ),
                                                onPressed: _returnToPhoneInput,
                                              )
                                            : null,
                                        filled: true,
                                        fillColor: isOtpSent
                                            ? Colors.grey[200]
                                            : Colors.grey[100],
                                        counterText: '',
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.grey[300]!,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: const BorderSide(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        errorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: const BorderSide(
                                            color: AppColors.error,
                                          ),
                                        ),
                                        focusedErrorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: const BorderSide(
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter a valid mobile number';
                                        }
                                        final digits = value.replaceAll(
                                          RegExp(r'\D'),
                                          '',
                                        );
                                        if (digits.length != 10) {
                                          return 'Mobile number must be exactly 10 digits';
                                        }
                                        return null;
                                      },
                                    ),
                                    if (isOtpSent) ...[
                                      const SizedBox(height: 32),
                                      const Text(
                                        'Enter 4-digit OTP',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: List.generate(4, (index) {
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8.0,
                                            ),
                                            child: SizedBox(
                                              width: 50,
                                              height: 50,
                                              child: TextFormField(
                                                controller:
                                                    _otpControllers[index],
                                                focusNode: _focusNodes[index],
                                                keyboardType:
                                                    TextInputType.number,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.black87,
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                inputFormatters: [
                                                  LengthLimitingTextInputFormatter(
                                                    1,
                                                  ),
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                decoration: InputDecoration(
                                                  filled: true,
                                                  fillColor: Colors.grey[100],
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    borderSide: BorderSide(
                                                      color: Colors.grey[300]!,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        borderSide:
                                                            const BorderSide(
                                                              color: AppColors
                                                                  .primary,
                                                            ),
                                                      ),
                                                ),
                                                onChanged: (value) {
                                                  if (value.isNotEmpty &&
                                                      index < 3) {
                                                    _focusNodes[index + 1]
                                                        .requestFocus();
                                                  } else if (value.isEmpty &&
                                                      index > 0) {
                                                    _focusNodes[index - 1]
                                                        .requestFocus();
                                                  }
                                                },
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          TextButton.icon(
                                            onPressed: _returnToPhoneInput,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 15,
                                              color: AppColors.primary,
                                            ),
                                            label: const Text(
                                              'Edit mobile number',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: state.isLoading
                                                ? null
                                                : _onSendOtp,
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            child: const Text(
                                              'Resend OTP',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    // Keep me signed in Checkbox
                                    Row(
                                      children: [
                                        SizedBox(
                                          height: 22,
                                          width: 22,
                                          child: Checkbox(
                                            value: _keepMeSignedIn,
                                            activeColor: AppColors.primary,
                                            checkColor: Colors.black87,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            side: BorderSide(
                                              color: Colors.grey[400]!,
                                              width: 1.5,
                                            ),
                                            onChanged: (val) {
                                              setState(() {
                                                _keepMeSignedIn = val ?? true;
                                              });
                                              context.read<AuthBloc>().add(
                                                ToggleRememberMeEvent(
                                                  _keepMeSignedIn,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _keepMeSignedIn =
                                                  !_keepMeSignedIn;
                                            });
                                            context.read<AuthBloc>().add(
                                              ToggleRememberMeEvent(
                                                _keepMeSignedIn,
                                              ),
                                            );
                                          },
                                          child: const Text(
                                            'Keep me signed in',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    // Send / Verify OTP Action Button
                                    Container(
                                      height: 52,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        gradient: state.isLoading
                                            ? null
                                            : const LinearGradient(
                                                colors: [
                                                  Color(0xFFFFB800),
                                                  Color(0xFFFF9800),
                                                ],
                                                begin: Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                              ),
                                        color: state.isLoading
                                            ? Colors.grey[300]
                                            : null,
                                        boxShadow: state.isLoading
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFFFFB800,
                                                  ).withValues(alpha: 0.35),
                                                  blurRadius: 16,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed: state.isLoading
                                            ? null
                                            : (isOtpSent
                                                  ? _onVerifyOtp
                                                  : _onSendOtp),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          disabledBackgroundColor:
                                              Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                        ),
                                        child: state.isLoading
                                            ? const SizedBox(
                                                height: 22,
                                                width: 22,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.black87),
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    isOtpSent
                                                        ? 'Verify OTP'
                                                        : 'Send OTP',
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  const Icon(
                                                    Icons.arrow_forward_rounded,
                                                    size: 20,
                                                    color: Colors.black87,
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    // Don't have an account? Register
                                    // Row(
                                    //   mainAxisAlignment: MainAxisAlignment.center,
                                    //   children: [
                                    //     const Text(
                                    //       "Don't have an account? ",
                                    //       style: TextStyle(
                                    //         fontSize: 14,
                                    //         color: Color(0xFF64748B),
                                    //         fontWeight: FontWeight.w500,
                                    //       ),
                                    //     ),
                                    //     GestureDetector(
                                    //       onTap: () {
                                    //         context.push(AppRoutes.register);
                                    //       },
                                    //       child: const Text(
                                    //         'Register',
                                    //         style: TextStyle(
                                    //           fontSize: 14,
                                    //           color: Color(0xFFE5A600),
                                    //           fontWeight: FontWeight.bold,
                                    //         ),
                                    //       ),
                                    //     ),
                                    //   ],
                                    // ),
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
