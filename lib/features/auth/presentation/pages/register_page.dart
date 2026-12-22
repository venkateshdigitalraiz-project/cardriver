import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../core/utils/media_permission_helper.dart';
import '../../data/models/driver_register_body.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/document_upload_tile.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _pageController = PageController();
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();
  int _currentStep = 0;

  // Personal Controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  //final _passwordController = TextEditingController();
  final _addressController = TextEditingController();

  // Legal & ID Numbers
  final _licenseNumberController = TextEditingController();
  final _aadharController = TextEditingController();
  final _panController = TextEditingController();
  final _pvcController = TextEditingController();

  // Bank & Payout Controllers
  final _bankNameController = TextEditingController();
  final _accountHolderNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscCodeController = TextEditingController();
  final _upiIdController = TextEditingController();

  // Attached Document Files
  File? _profilePicFile;
  File? _aadharFrontFile;
  File? _aadharBackFile;
  File? _drivingLicenseFile;
  File? _panCardFile;
  File? _pvcFile;

  // Validation state flags
  //bool _obscurePassword = true;
  bool _termsAgreed = true;

  @override
  void initState() {
    super.initState();
    final verifiedPhone = context.read<AuthBloc>().state.driver?.phone ?? '';
    if (verifiedPhone.isNotEmpty && _phoneController.text.isEmpty) {
      _phoneController.text = verifiedPhone;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    //_passwordController.dispose();
    _addressController.dispose();
    _licenseNumberController.dispose();
    _aadharController.dispose();
    _panController.dispose();
    _pvcController.dispose();
    _bankNameController.dispose();
    _accountHolderNameController.dispose();
    _accountNumberController.dispose();
    _ifscCodeController.dispose();
    _upiIdController.dispose();
    super.dispose();
  }

  /// Explicitly defines and constructs the API request body matching the cURL specification:
  /// POST http://192.168.0.161:3000/api/driver/register
  ///
  /// Text form fields:
  /// - firstName, lastName, email, phone, address, licenseNumber, pancardNumber, aadhaarNumber, pvcId/passportId
  /// Multipart file fields:
  /// - pancard, aadhaarCardFront, aadhaarCardBack, drivingLicense, selfie, pvc/passport
  DriverRegisterBody _buildApiRequestBody() {
    return DriverRegisterBody(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      dateOfBirth: _dobController.text.trim(),
      address: _addressController.text.trim(),
      licenseNumber: _licenseNumberController.text.trim(),
      pancardNumber: _panController.text.trim().toUpperCase(),
      aadhaarNumber: _aadharController.text.trim(),
      passportId: _pvcController.text.trim().toUpperCase(),
      pvcId: _pvcController.text.trim().toUpperCase(),
      pancard: _panCardFile?.path,
      aadhaarCardFront: _aadharFrontFile?.path,
      aadhaarCardBack: _aadharBackFile?.path,
      drivingLicense: _drivingLicenseFile?.path,
      selfie: _profilePicFile?.path,
      passport: _pvcFile?.path,
      pvc: _pvcFile?.path,
      bankName: _bankNameController.text.trim(),
      accountHolderName: _accountHolderNameController.text.trim(),
      accountNumber: _accountNumberController.text.trim(),
      ifscCode: _ifscCodeController.text.trim().toUpperCase(),
      upiId: _upiIdController.text.trim(),
      //  password: _passwordController.text,
    );
  }

  /// Request body map representation for inspection, logging, or debugging matching the cURL spec
  Map<String, dynamic> get apiRequestBody => _buildApiRequestBody().toMap();

  bool _validatePersonalStep() {
    final isStepValid = _step1FormKey.currentState?.validate() ?? true;

    final firstNameErr = InputValidators.validateFirstName(
      _firstNameController.text,
    );
    if (firstNameErr != null) {
      AppSnackBar.showError(context, firstNameErr);
      return false;
    }

    final lastNameErr = InputValidators.validateLastName(
      _lastNameController.text,
    );
    if (lastNameErr != null) {
      AppSnackBar.showError(context, lastNameErr);
      return false;
    }

    final phoneErr = InputValidators.validatePhone(_phoneController.text);
    if (phoneErr != null) {
      AppSnackBar.showError(context, phoneErr);
      return false;
    }

    final emailErr = InputValidators.validateEmail(_emailController.text);
    if (emailErr != null) {
      AppSnackBar.showError(context, emailErr);
      return false;
    }

    if (_dobController.text.trim().isEmpty) {
      AppSnackBar.showError(context, 'Please select your date of birth.');
      return false;
    }

    final addressErr = InputValidators.validateAddress(_addressController.text);
    if (addressErr != null) {
      AppSnackBar.showError(context, addressErr);
      return false;
    }

    if (!isStepValid) {
      AppSnackBar.showError(
        context,
        'Please fill in all personal details accurately.',
      );
      return false;
    }
    return true;
  }

  bool _validateDocumentsStep() {
    final isStepValid = _step2FormKey.currentState?.validate() ?? true;

    final licenseErr = InputValidators.validateLicenseNumber(
      _licenseNumberController.text,
    );
    if (licenseErr != null) {
      AppSnackBar.showError(context, licenseErr);
      return false;
    }

    final aadharErr = InputValidators.validateAadhar(_aadharController.text);
    if (aadharErr != null) {
      AppSnackBar.showError(context, aadharErr);
      return false;
    }

    if (!isStepValid) {
      AppSnackBar.showError(
        context,
        'Please fill in all required legal & document fields.',
      );
      return false;
    }
    return true;
  }

  void _goToPage(int pageIndex) {
    FocusScope.of(context).unfocus();
    setState(() {
      _currentStep = pageIndex;
    });
    _pageController.animateToPage(
      pageIndex,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _onNextStep() {
    if (_currentStep == 0) {
      if (_validatePersonalStep()) {
        _goToPage(1);
      }
    } else if (_currentStep == 1) {
      if (_validateDocumentsStep()) {
        _goToPage(2);
      }
    }
  }

  void _onPreviousStep() {
    if (_currentStep > 0) {
      _goToPage(_currentStep - 1);
    }
  }

  void _onRegisterSubmit() {
    if (context.read<AuthBloc>().state.isLoading) return;
    if (!_termsAgreed) {
      AppSnackBar.showError(
        context,
        'Please accept the Terms of Service & Privacy Policy to continue.',
      );
      return;
    }

    if (!_validatePersonalStep()) {
      _goToPage(0);
      return;
    }

    if (!_validateDocumentsStep()) {
      _goToPage(1);
      return;
    }

    final isStep3Valid = _step3FormKey.currentState?.validate() ?? true;
    if (!isStep3Valid) {
      AppSnackBar.showError(
        context,
        'Please verify your bank details before submitting.',
      );
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final fullName = '$firstName $lastName'.trim();

    // Explicitly construct API request body matching the cURL specification
    final body = _buildApiRequestBody();

    debugPrint('📝 [RegisterPage] "Submit Registration" button pressed.');
    debugPrint('🚀 [RegisterPage] Dispatching RegisterDriverEvent to AuthBloc for ${body.email} (${body.phone})...');

    context.read<AuthBloc>().add(
      RegisterDriverEvent(
        body: body,
        firstName: body.firstName,
        lastName: body.lastName,
        name: fullName.isNotEmpty ? fullName : 'Driver',
        email: body.email,
        phone: body.phone,
        password: body.password ?? '',
        address: body.address,
        licenseNumber: body.licenseNumber,
        pancardNumber: body.pancardNumber,
        aadhaarNumber: body.aadhaarNumber,
        passportId: body.passportId,
        pvcId: body.passportId,
        pvcNumber: body.passportId,
        pancard: body.pancard,
        aadhaarCardFront: body.aadhaarCardFront,
        aadhaarCardBack: body.aadhaarCardBack,
        drivingLicense: body.drivingLicense,
        selfie: body.selfie,
        passport: body.passport,
        pvc: body.passport,
        pvcPath: body.passport,
        aadharNumber: body.aadhaarNumber,
        panNumber: body.pancardNumber,
        passportNumber: body.passportId,
        aadharFrontPath: body.aadhaarCardFront,
        aadharBackPath: body.aadhaarCardBack,
        panCardPath: body.pancard,
        drivingLicensePath: body.drivingLicense,
        passportPath: body.passport,
        profilePicPath: body.selfie,
      ),
    );
  }

  Future<void> _showDocumentSourcePicker({
    required String title,
    required File? currentFile,
    required ValueChanged<File?> onFileSelected,
  }) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Upload $title',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose source with clear lighting and readable text',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 20),

                // Camera Option
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.darkOrange,
                      size: 24,
                    ),
                  ),
                  title: const Text(
                    'Take Photo',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Use device camera to capture document',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.black38,
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final file = await MediaPermissionHelper.pickImage(
                      context: context,
                      source: ImageSource.camera,
                    );
                    if (file != null) {
                      setState(() {
                        onFileSelected(file);
                      });
                    }
                  },
                ),
                const Divider(height: 16),

                // Gallery Option
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  title: const Text(
                    'Choose from Gallery',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  subtitle: const Text(
                    'Select existing image from photo library',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.black38,
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final file = await MediaPermissionHelper.pickImage(
                      context: context,
                      source: ImageSource.gallery,
                    );
                    if (file != null) {
                      setState(() {
                        onFileSelected(file);
                      });
                    }
                  },
                ),

                // Remove Option (if document already chosen)
                if (currentFile != null) ...[
                  const Divider(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                        size: 24,
                      ),
                    ),
                    title: const Text(
                      'Remove Attached Document',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppColors.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      setState(() {
                        onFileSelected(null);
                      });
                    },
                  ),
                ],
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showImagePreview(File file, String title) {
    showDialog(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(20),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.65,
                      ),
                      child: Image.file(file, fit: BoxFit.contain),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          (current.status == AuthStatus.error &&
              previous.errorMessage != current.errorMessage &&
              current.errorMessage != null),
      listener: (context, state) {
        if (state.status == AuthStatus.error && state.errorMessage != null) {
          debugPrint('❌ [RegisterPage] Registration failed with message: ${state.errorMessage}');
          AppSnackBar.showError(context, state.errorMessage!);
        } else if (state.status == AuthStatus.registered ||
            state.status == AuthStatus.authenticated) {
          final driverName =
              state.driver?.name ?? state.customer?.name ?? 'Driver';
          debugPrint('🎉 [RegisterPage] Registration succeeded! Welcome, $driverName (ID: ${state.driver?.id})');
          AppSnackBar.showSuccess(
            context,
            'Registration successful! Welcome, $driverName.',
          );
          if (state.driver != null) {
            context.go(AppRoutes.customerHome, extra: state.driver);
          } else if (state.customer != null) {
            context.go(AppRoutes.customerHome, extra: state.customer);
          } else {
            context.go(AppRoutes.customerHome);
          }
        }
      },
      builder: (context, state) {
        const aadharFrontMissing = false;
        const aadharBackMissing = false;
        const licenseFileMissing = false;

        return Scaffold(
          backgroundColor: AppColors.darkBackground,
          body: Column(
            children: [
              // Compact Hero Banner
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/car_driver.jpg'),
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.78),
                        Colors.black.withValues(alpha: 0.45),
                        AppColors.darkBackground.withValues(alpha: 0.96),
                      ],
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.of(context).padding.top + 12,
                    20,
                    18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (_currentStep > 0) {
                                _onPreviousStep();
                              } else {
                                context.safePop(fallbackRoute: AppRoutes.login);
                              }
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              'Step ${_currentStep + 1} of 3',
                              style: const TextStyle(
                                color: Color(0xFFFFD043),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Stack(
                                children: [
                                  Container(
                                    width: 17,
                                    height: 17,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE94E34),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Positioned(
                                    left: 7,
                                    child: Container(
                                      width: 17,
                                      height: 17,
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Driver Registration',
                                  style: TextStyle(
                                    fontSize: 22,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _currentStep == 0
                                      ? 'Step 1: Enter your personal details'
                                      : _currentStep == 1
                                      ? 'Step 2: Upload verification documents'
                                      : 'Step 3: Add bank & payout details',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w500,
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
              ),

              // Main White Card with Stepper + PageView
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 24,
                        offset: Offset(0, -8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                        child: _buildStepIndicator(),
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) {
                            if (_currentStep != index) {
                              setState(() {
                                _currentStep = index;
                              });
                            }
                          },
                          children: [
                            _buildPersonalDetailsPage(),
                            _buildDocumentsPage(
                              aadharFrontMissing: aadharFrontMissing,
                              aadharBackMissing: aadharBackMissing,
                              licenseFileMissing: licenseFileMissing,
                            ),
                            _buildBankDetailsPage(state),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepIndicator() {
    const steps = [
      {'title': 'Personal', 'icon': Icons.person_outline_rounded},
      {'title': 'Documents', 'icon': Icons.badge_outlined},
      {'title': 'Bank', 'icon': Icons.account_balance_outlined},
    ];

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final stepBefore = i ~/ 2;
          final isDone = _currentStep > stepBefore;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: isDone
                    ? AppColors.secondary
                    : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }

        final stepIndex = i ~/ 2;
        final isActive = _currentStep == stepIndex;
        final isCompleted = _currentStep > stepIndex;
        final title = steps[stepIndex]['title'] as String;

        return GestureDetector(
          onTap: () {
            if (stepIndex < _currentStep) {
              _goToPage(stepIndex);
            }
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? AppColors.secondary
                      : isActive
                      ? AppColors.primary
                      : AppColors.background,
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.secondary
                        : isActive
                        ? AppColors.darkOrange
                        : AppColors.border,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : Text(
                          '${stepIndex + 1}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isActive
                                ? Colors.black87
                                : AppColors.hint,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive || isCompleted
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: isCompleted
                      ? AppColors.secondary
                      : isActive
                      ? AppColors.textPrimary
                      : AppColors.hint,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPersonalDetailsPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
      child: Form(
        key: _step1FormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Profile Picture Section ---
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  GestureDetector(
                    onTap: () => _showDocumentSourcePicker(
                      title: 'Profile Picture',
                      currentFile: _profilePicFile,
                      onFileSelected: (f) => _profilePicFile = f,
                    ),
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _profilePicFile != null
                            ? Image.file(
                                _profilePicFile!,
                                width: 92,
                                height: 92,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: AppColors.background,
                                child: const Icon(
                                  Icons.person_rounded,
                                  size: 50,
                                  color: AppColors.border,
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => _showDocumentSourcePicker(
                        title: 'Profile Picture',
                        currentFile: _profilePicFile,
                        onFileSelected: (f) => _profilePicFile = f,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Selfie / Profile Picture',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
            ),
            const SizedBox(height: 22),

            _buildSectionHeader(
              icon: Icons.person_outline_rounded,
              title: 'Personal Information',
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _firstNameController,
                    labelText: 'First Name *',
                    hintText: 'David',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: InputValidators.validateFirstName,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _lastNameController,
                    labelText: 'Last Name *',
                    hintText: 'Miller',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: InputValidators.validateLastName,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _phoneController,
              labelText: 'Phone Number *',
              hintText: '1234567890',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: InputValidators.validatePhone,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _emailController,
              labelText: 'Email Address *',
              hintText: 'driver@cardriver.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: InputValidators.validateEmail,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _dobController,
              labelText: 'Date of Birth *',
              hintText: 'YYYY-MM-DD',
              prefixIcon: Icons.cake_outlined,
              suffixIcon: const Icon(
                Icons.calendar_today_outlined,
                color: Colors.black45,
                size: 18,
              ),
              readOnly: true,
              onTap: _pickDateOfBirth,
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Please select date of birth'
                  : null,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _addressController,
              labelText: 'Address *',
              hintText: 'e.g. 123 Main Street, Bangalore',
              prefixIcon: Icons.location_on_outlined,
              maxLines: 2,
              validator: InputValidators.validateAddress,
            ),
            const SizedBox(height: 26),

            _buildPrimaryGradientButton(
              label: 'Next: Documents',
              icon: Icons.arrow_forward_rounded,
              onPressed: _onNextStep,
            ),
            const SizedBox(height: 18),
            _buildLoginFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentsPage({
    required bool aadharFrontMissing,
    required bool aadharBackMissing,
    required bool licenseFileMissing,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
      child: Form(
        key: _step2FormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader(
              icon: Icons.badge_outlined,
              title: 'Identity & Legal Numbers',
            ),
            const SizedBox(height: 14),

            _buildTextField(
              controller: _licenseNumberController,
              labelText: 'Driving License Number *',
              hintText: 'e.g. DL-1420110012345',
              prefixIcon: Icons.drive_eta_outlined,
              textCapitalization: TextCapitalization.characters,
              validator: InputValidators.validateLicenseNumber,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _aadharController,
              labelText: 'Aadhaar Number *',
              hintText: '12-digit Aadhaar number',
              prefixIcon: Icons.fingerprint_rounded,
              keyboardType: TextInputType.number,
              maxLength: 12,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
              validator: InputValidators.validateAadhar,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _panController,
              labelText: 'PAN Card Number (Optional)',
              hintText: 'e.g. ABCDE1234F',
              prefixIcon: Icons.credit_card_rounded,
              textCapitalization: TextCapitalization.characters,
              maxLength: 10,
              inputFormatters: [
                LengthLimitingTextInputFormatter(10),
              ],
              isRequired: false,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _pvcController,
              labelText: 'PVC Number (Optional)',
              hintText: 'e.g. PVC12345678',
              prefixIcon: Icons.verified_user_rounded,
              textCapitalization: TextCapitalization.characters,
              maxLength: 20,
              isRequired: false,
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionHeader(
                  icon: Icons.attach_file_rounded,
                  title: 'Verification Documents',
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '3 Required',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkOrange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload original photos or scans. Ensure all 4 corners and text are clearly visible.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 14),

            DocumentUploadTile(
              title: 'Aadhaar Card (Front)',
              subtitle: 'Upload photo of front side with photo',
              isRequired: true,
              file: _aadharFrontFile,
              icon: Icons.badge_outlined,
              hasError: aadharFrontMissing,
              errorMessage: 'Aadhaar front document is required',
              onTap: () => _showDocumentSourcePicker(
                title: 'Aadhaar Card (Front)',
                currentFile: _aadharFrontFile,
                onFileSelected: (f) => _aadharFrontFile = f,
              ),
              onRemove: () => setState(() {
                _aadharFrontFile = null;
              }),
              onPreview: _aadharFrontFile != null
                  ? () => _showImagePreview(
                      _aadharFrontFile!,
                      'Aadhaar Card (Front)',
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            DocumentUploadTile(
              title: 'Aadhaar Card (Back)',
              subtitle: 'Upload photo of back side with address',
              isRequired: true,
              file: _aadharBackFile,
              icon: Icons.badge_outlined,
              hasError: aadharBackMissing,
              errorMessage: 'Aadhaar back document is required',
              onTap: () => _showDocumentSourcePicker(
                title: 'Aadhaar Card (Back)',
                currentFile: _aadharBackFile,
                onFileSelected: (f) => _aadharBackFile = f,
              ),
              onRemove: () => setState(() {
                _aadharBackFile = null;
              }),
              onPreview: _aadharBackFile != null
                  ? () => _showImagePreview(
                      _aadharBackFile!,
                      'Aadhaar Card (Back)',
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            DocumentUploadTile(
              title: 'Driving Licence',
              subtitle: 'Upload clear photo of valid driving licence',
              isRequired: true,
              file: _drivingLicenseFile,
              icon: Icons.drive_eta_rounded,
              hasError: licenseFileMissing,
              errorMessage: 'Driving licence document is required',
              onTap: () => _showDocumentSourcePicker(
                title: 'Driving Licence',
                currentFile: _drivingLicenseFile,
                onFileSelected: (f) => _drivingLicenseFile = f,
              ),
              onRemove: () => setState(() {
                _drivingLicenseFile = null;
              }),
              onPreview: _drivingLicenseFile != null
                  ? () => _showImagePreview(
                      _drivingLicenseFile!,
                      'Driving Licence',
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            DocumentUploadTile(
              title: 'PAN Card',
              subtitle: 'Upload photo of PAN card (optional)',
              isRequired: false,
              file: _panCardFile,
              icon: Icons.credit_card_rounded,
              onTap: () => _showDocumentSourcePicker(
                title: 'PAN Card',
                currentFile: _panCardFile,
                onFileSelected: (f) => _panCardFile = f,
              ),
              onRemove: () => setState(() {
                _panCardFile = null;
              }),
              onPreview: _panCardFile != null
                  ? () => _showImagePreview(_panCardFile!, 'PAN Card')
                  : null,
            ),
            const SizedBox(height: 12),

            DocumentUploadTile(
              title: 'Police Verification (PVC)',
              subtitle: 'Upload Police Verification Certificate / PVC',
              isRequired: false,
              file: _pvcFile,
              icon: Icons.verified_user_rounded,
              onTap: () => _showDocumentSourcePicker(
                title: 'Police Verification (PVC)',
                currentFile: _pvcFile,
                onFileSelected: (f) => _pvcFile = f,
              ),
              onRemove: () => setState(() {
                _pvcFile = null;
              }),
              onPreview: _pvcFile != null
                  ? () => _showImagePreview(
                      _pvcFile!,
                      'Police Verification (PVC)',
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            DocumentUploadTile(
              title: 'Driver Selfie',
              subtitle: 'Take or upload a clear selfie photo',
              isRequired: false,
              file: _profilePicFile,
              icon: Icons.face_rounded,
              onTap: () => _showDocumentSourcePicker(
                title: 'Driver Selfie',
                currentFile: _profilePicFile,
                onFileSelected: (f) => _profilePicFile = f,
              ),
              onRemove: () => setState(() {
                _profilePicFile = null;
              }),
              onPreview: _profilePicFile != null
                  ? () => _showImagePreview(_profilePicFile!, 'Driver Selfie')
                  : null,
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: _buildPreviousButton(onPressed: _onPreviousStep),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: _buildPrimaryGradientButton(
                    label: 'Next: Bank',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _onNextStep,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBankDetailsPage(AuthState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
      child: Form(
        key: _step3FormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader(
              icon: Icons.account_balance_rounded,
              title: 'Bank & Payout Details',
            ),
            const SizedBox(height: 6),
            const Text(
              'Add your bank account or UPI ID for fast ride earnings payouts.',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 18),

            _buildTextField(
              controller: _bankNameController,
              labelText: 'Bank Name',
              hintText: 'e.g. HDFC Bank',
              prefixIcon: Icons.account_balance_outlined,
              isRequired: false,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _accountHolderNameController,
              labelText: 'Account Holder Name',
              hintText: 'e.g. David Miller',
              prefixIcon: Icons.person_pin_outlined,
              isRequired: false,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _accountNumberController,
              labelText: 'Account Number',
              hintText: 'e.g. 50100123456789',
              prefixIcon: Icons.numbers_rounded,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              isRequired: false,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _ifscCodeController,
              labelText: 'IFSC Code',
              hintText: 'e.g. HDFC0001234',
              prefixIcon: Icons.qr_code_rounded,
              textCapitalization: TextCapitalization.characters,
              isRequired: false,
            ),
            const SizedBox(height: 16),

            _buildTextField(
              controller: _upiIdController,
              labelText: 'UPI ID',
              hintText: 'e.g. driver@okhdfcbank',
              prefixIcon: Icons.payments_outlined,
              isRequired: false,
            ),
            const SizedBox(height: 22),

            // Terms & Conditions Checkbox
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  height: 22,
                  width: 22,
                  child: Checkbox(
                    value: _termsAgreed,
                    activeColor: AppColors.primary,
                    checkColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(color: Colors.grey[400]!, width: 1.5),
                    onChanged: (val) {
                      setState(() {
                        _termsAgreed = val ?? true;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _termsAgreed = !_termsAgreed;
                      });
                    },
                    child: const Text(
                      'I agree to the Terms of Service & Privacy Policy',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: _buildPreviousButton(
                    onPressed: state.isLoading ? null : _onPreviousStep,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: _buildPrimaryGradientButton(
                    label: 'Submit',
                    icon: Icons.check_circle_rounded,
                    isLoading: state.isLoading,
                    onPressed: state.isLoading ? null : _onRegisterSubmit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildLoginFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviousButton({VoidCallback? onPressed}) {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_back_rounded, size: 18),
        label: const Text(
          'Previous',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryGradientButton({
    required String label,
    required IconData icon,
    VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: isLoading
            ? null
            : const LinearGradient(
                colors: [AppColors.primary, Color(0xFFFF9800)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
        color: isLoading ? Colors.grey[300] : null,
        boxShadow: isLoading
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black87),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(icon, size: 19, color: Colors.black87),
                ],
              ),
      ),
    );
  }

  Widget _buildLoginFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.hint,
            fontWeight: FontWeight.w500,
          ),
        ),
        GestureDetector(
          onTap: () => context.safePop(fallbackRoute: AppRoutes.login),
          child: const Text(
            'Login',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.darkOrange,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({required IconData icon, required String title}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.darkOrange),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String labelText, {bool? isRequired}) {
    final bool hasAsterisk = labelText.contains('*') || (isRequired ?? false);
    final String cleanTitle = labelText.replaceAll('*', '').trimRight();

    if (hasAsterisk) {
      return Text.rich(
        TextSpan(
          text: cleanTitle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: Color(0xFFE53935), // Vibrant Red Asterisk
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Text(
      labelText,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 18, now.month, now.day);
    final initialDate = DateTime.tryParse(_dobController.text.trim()) ??
        DateTime(now.year - 25, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(maxDate) ? maxDate : initialDate,
      firstDate: DateTime(1950),
      lastDate: maxDate,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      final formatted =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        _dobController.text = formatted;
      });
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
    bool obscureText = false,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool? isRequired,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(labelText, isRequired: isRequired),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType: keyboardType,
          maxLength: maxLength,
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          validator: validator,
          style: const TextStyle(color: Colors.black87, fontSize: 15),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
            prefixIcon: Icon(
              prefixIcon,
              color: AppColors.darkOrange,
              size: 20,
            ),
            suffixIcon: suffixIcon,
            counterText: '',
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
