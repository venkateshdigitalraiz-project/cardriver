import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../injection_container.dart';
import '../bloc/edit_profile_bloc.dart';
import '../bloc/edit_profile_event.dart';
import '../bloc/edit_profile_state.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';

import 'package:latlong2/latlong.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          InjectionContainer.createEditProfileBloc()
            ..add(const LoadProfileDataEvent()),
      child: const _EditProfileView(),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView();

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _addressController = TextEditingController();
  final _aadharController = TextEditingController();
  final _panController = TextEditingController();
  final _dlController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _upiIdController = TextEditingController();

  bool _didPopulateInitial = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _addressController.dispose();
    _aadharController.dispose();
    _panController.dispose();
    _dlController.dispose();
    _bankNameController.dispose();
    _accountHolderController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _upiIdController.dispose();
    super.dispose();
  }

  void _syncControllers(EditProfileFormState formState) {
    if (!_didPopulateInitial && !formState.isLoading) {
      _didPopulateInitial = true;
      _fullNameController.text = formState.fullName ?? '';
      _phoneController.text = formState.phoneNumber ?? '';
      _emailController.text = formState.email ?? '';
      _dobController.text = formState.dob ?? '';
      _addressController.text = formState.address ?? '';
      _aadharController.text = formState.aadharNumber ?? '';
      _panController.text = formState.panNumber ?? '';
      _dlController.text = formState.drivingLicenceNumber ?? '';
      _bankNameController.text = formState.bankName ?? '';
      _accountHolderController.text = formState.accountHolderName ?? '';
      _accountNumberController.text = formState.accountNumber ?? '';
      _ifscController.text = formState.ifscCode ?? '';
      _upiIdController.text = formState.upiId ?? '';
    } else if (formState.address != null &&
        formState.address!.isNotEmpty &&
        _addressController.text != formState.address) {
      _addressController.text = formState.address!;
    }
  }

  void _onSavePressed(EditProfileFormState formState) {
    context.read<EditProfileBloc>().add(
      SaveProfileEvent(
        fullName: _fullNameController.text,
        email: _emailController.text,
        address: _addressController.text,
        dateOfBirth: _dobController.text,
        isOnline: formState.isOnline,
        bankName: _bankNameController.text,
        accountHolderName: _accountHolderController.text,
        accountNumber: _accountNumberController.text,
        ifscCode: _ifscController.text,
        upiId: _upiIdController.text,
        licenseNumber: _dlController.text,
        aadhaarNumber: _aadharController.text,
        pancardNumber: _panController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: AppColors.info), // Dark blue
        title: const Text(
          'Edit Profile',
          style: TextStyle(color: AppColors.info, fontWeight: FontWeight.bold),
        ),
        actions: [
          BlocBuilder<EditProfileBloc, EditProfileState>(
            builder: (context, state) {
              final formState = state is EditProfileFormState
                  ? state
                  : const EditProfileFormState();
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Center(
                  child: SizedBox(
                    height: 36,
                    child: ElevatedButton(
                      onPressed: (formState.isLoading || formState.isSaving)
                          ? null
                          : () => _onSavePressed(formState),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: formState.isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<EditProfileBloc, EditProfileState>(
        listener: (context, state) {
          if (state is EditProfileFormState) {
            _syncControllers(state);
            if (state.saveSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile updated successfully'),
                  backgroundColor: AppColors.secondary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
          if (state is EditProfileError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red.shade700,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          final formState = state is EditProfileFormState
              ? state
              : const EditProfileFormState();

          if (formState.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfilePhotoSection(context, formState.profilePhotoPath),
                const SizedBox(height: 32),

                // --- Personal Information ---
                _buildSectionHeader(Icons.person, 'Personal Information'),
                const SizedBox(height: 16),
                _buildTextField(
                  'Full Name *',
                  controller: _fullNameController,
                  suffixIcon: null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  'Phone Number *',
                  controller: _phoneController,
                  suffixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  'Email Address *',
                  controller: _emailController,
                  suffixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  'Date of Birth (DOB)',
                  controller: _dobController,
                  keyboardType: TextInputType.text,
                  suffixIcon: Icons.calendar_today_outlined,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9./-]')),
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
                const SizedBox(height: 16),
                _buildAddressField(context, _addressController),

                const SizedBox(height: 32),

                // --- License & Documents ---
                _buildSectionHeader(Icons.description, 'License & Documents'),
                const SizedBox(height: 16),
                _buildTextField(
                  'Aadhar Number *',
                  controller: _aadharController,
                ),
                const SizedBox(height: 12),
                _buildDocumentPicker(
                  context,
                  title: 'Aadhar Card (Front) *',
                  type: DocumentType.aadhar,
                  path: formState.aadharPath,
                ),
                const SizedBox(height: 12),
                _buildDocumentPicker(
                  context,
                  title: 'Aadhar Card (Back) *',
                  type: DocumentType.aadharBack,
                  path: formState.aadharBackPath,
                ),
                const SizedBox(height: 24),
                _buildTextField('PAN Card Number', controller: _panController),
                const SizedBox(height: 12),
                _buildDocumentPicker(
                  context,
                  title: 'PAN Document',
                  type: DocumentType.pan,
                  path: formState.panPath,
                ),
                const SizedBox(height: 24),
                _buildTextField(
                  'Driving License Number *',
                  controller: _dlController,
                ),
                const SizedBox(height: 12),
                _buildDocumentPicker(
                  context,
                  title: 'Driving License (Front) *',
                  type: DocumentType.drivingLicenceFront,
                  path: formState.drivingLicenceFrontPath,
                ),
                const SizedBox(height: 12),
                _buildDocumentPicker(
                  context,
                  title: 'Driving License (Back)',
                  type: DocumentType.drivingLicenceBack,
                  path: formState.drivingLicenceBackPath,
                ),

                const SizedBox(height: 32),

                // --- Bank & Payout Details ---
                _buildSectionHeader(
                  Icons.account_balance,
                  'Bank & Payout Details',
                ),
                const SizedBox(height: 16),
                _buildTextField('Bank Name', controller: _bankNameController),
                const SizedBox(height: 16),
                _buildTextField(
                  'Account Holder Name',
                  controller: _accountHolderController,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  'Account Number',
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                _buildTextField('IFSC Code', controller: _ifscController),
                const SizedBox(height: 16),
                _buildTextField('UPI ID', controller: _upiIdController),

                const SizedBox(height: 48), // Bottom padding
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: AppColors.info, size: 24),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.info,
          ),
        ),
      ],
    );
  }

  Widget _buildLabelWidget(
    String label, {
    FontWeight fontWeight = FontWeight.normal,
  }) {
    final trimmed = label.trim();
    if (trimmed.endsWith('*')) {
      final base = trimmed.substring(0, trimmed.length - 1).trimRight();
      return Text.rich(
        TextSpan(
          text: base,
          style: TextStyle(
            color: Colors.black54,
            fontSize: 14,
            fontWeight: fontWeight,
          ),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: Color(0xFFE53935),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      label,
      style: TextStyle(
        color: Colors.black54,
        fontSize: 14,
        fontWeight: fontWeight,
      ),
    );
  }

  Widget _buildTextField(
    String label, {
    TextEditingController? controller,
    IconData? suffixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        label: _buildLabelWidget(label),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffixIcon != null
            ? Icon(suffixIcon, color: Colors.grey)
            : null,
      ),
      keyboardType: keyboardType,
    );
  }

  Widget _buildAddressField(
    BuildContext context,
    TextEditingController controller,
  ) {
    return TextFormField(
      readOnly: true,
      controller: controller,
      onTap: () async {
        final result = await context.push<LatLng?>(AppRoutes.locationPicker);
        if (result != null && context.mounted) {
          context.read<EditProfileBloc>().add(
            FetchAddressEvent(result.latitude, result.longitude),
          );
        }
      },
      style: const TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        label: _buildLabelWidget('Address *'),
        hintText: 'Tap to pick location on map',
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: const Icon(Icons.location_on_outlined, color: Colors.grey),
      ),
    );
  }

  Widget _buildDocumentPicker(
    BuildContext context, {
    required String title,
    required DocumentType type,
    required String? path,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelWidget(title, fontWeight: FontWeight.w600),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (sheetContext) {
                return SafeArea(
                  child: Wrap(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'Select Image Source',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.photo_library,
                          color: AppColors.primary,
                        ),
                        title: const Text('Photo Gallery'),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          context.read<EditProfileBloc>().add(
                            PickDocumentEvent(
                              source: ImageSource.gallery,
                              type: type,
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.camera_alt,
                          color: AppColors.primary,
                        ),
                        title: const Text('Camera'),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          context.read<EditProfileBloc>().add(
                            PickDocumentEvent(
                              source: ImageSource.camera,
                              type: type,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
          child: (path != null && path.trim().isNotEmpty)
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.green.shade300,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () =>
                            _showDocumentPreviewDialog(context, title, path),
                        child: Stack(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: _buildDocumentThumbnail(path),
                              ),
                            ),
                            Positioned(
                              bottom: 2,
                              right: 2,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.zoom_in_rounded,
                                  color: Colors.white,
                                  size: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: Colors.green.shade700,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Attached',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.green.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              path.split('/').last.split('\\').last,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tap thumbnail to preview',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_rounded,
                              color: AppColors.primary,
                              size: 15,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Change',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tap to upload document',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.upload_file,
                        color: Colors.grey.shade400,
                        size: 22,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildProfilePhotoSection(BuildContext context, String? path) {
    return Row(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200, width: 2),
              ),
              child: CircleAvatar(
                radius: 40,
                backgroundColor: Colors.blue.shade50,
                backgroundImage: path != null
                    ? (path.startsWith('http://') || path.startsWith('https://')
                          ? NetworkImage(path) as ImageProvider
                          : FileImage(File(path)))
                    : null,
                child: path == null
                    ? Icon(Icons.person, size: 40, color: Colors.blue.shade200)
                    : null,
              ),
            ),
            InkWell(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (sheetContext) {
                    return SafeArea(
                      child: Wrap(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text(
                              'Select Profile Photo',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.photo_library,
                              color: AppColors.primary,
                            ),
                            title: const Text('Photo Gallery'),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              context.read<EditProfileBloc>().add(
                                const PickDocumentEvent(
                                  source: ImageSource.gallery,
                                  type: DocumentType.profilePhoto,
                                ),
                              );
                            },
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.camera_alt,
                              color: AppColors.primary,
                            ),
                            title: const Text('Camera'),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              context.read<EditProfileBloc>().add(
                                const PickDocumentEvent(
                                  source: ImageSource.camera,
                                  type: DocumentType.profilePhoto,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Change Photo',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Upload a clear photo\n(Recommended size: 1:1)',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentThumbnail(String path) {
    final isNetwork = path.startsWith('http://') || path.startsWith('https://');
    if (isNetwork) {
      return Image.network(
        path,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => Icon(
          Icons.broken_image_rounded,
          color: Colors.grey.shade400,
          size: 24,
        ),
      );
    }
    return Image.file(
      File(path),
      width: 56,
      height: 56,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Icon(
        Icons.insert_drive_file_rounded,
        color: Colors.grey.shade400,
        size: 24,
      ),
    );
  }

  void _showDocumentPreviewDialog(
    BuildContext context,
    String title,
    String path,
  ) {
    final isNetwork = path.startsWith('http://') || path.startsWith('https://');
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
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
                bottom: Radius.circular(18),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.65,
                ),
                child: isNetwork
                    ? Image.network(path, fit: BoxFit.contain)
                    : Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
