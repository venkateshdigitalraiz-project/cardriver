import 'package:equatable/equatable.dart';

abstract class EditProfileState extends Equatable {
  const EditProfileState();

  @override
  List<Object?> get props => [];
}

class EditProfileFormState extends EditProfileState {
  final String? profilePhotoPath;
  final String? drivingLicenceFrontPath;
  final String? drivingLicenceBackPath;
  final String? aadharPath;
  final String? aadharBackPath;
  final String? panPath;
  final String? address;
  final String? fullName;
  final String? phoneNumber;
  final String? email;
  final String? dob;
  final String? aadharNumber;
  final String? panNumber;
  final String? drivingLicenceNumber;
  final String? bankName;
  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;
  final String? upiId;
  final bool isOnline;
  final bool isLoading;
  final bool isSaving;
  final bool saveSuccess;

  const EditProfileFormState({
    this.profilePhotoPath,
    this.drivingLicenceFrontPath,
    this.drivingLicenceBackPath,
    this.aadharPath,
    this.aadharBackPath,
    this.panPath,
    this.address,
    this.fullName,
    this.phoneNumber,
    this.email,
    this.dob,
    this.aadharNumber,
    this.panNumber,
    this.drivingLicenceNumber,
    this.bankName,
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
    this.upiId,
    this.isOnline = true,
    this.isLoading = false,
    this.isSaving = false,
    this.saveSuccess = false,
  });

  EditProfileFormState copyWith({
    String? profilePhotoPath,
    String? drivingLicenceFrontPath,
    String? drivingLicenceBackPath,
    String? aadharPath,
    String? aadharBackPath,
    String? panPath,
    String? address,
    String? fullName,
    String? phoneNumber,
    String? email,
    String? dob,
    String? aadharNumber,
    String? panNumber,
    String? drivingLicenceNumber,
    String? bankName,
    String? accountHolderName,
    String? accountNumber,
    String? ifscCode,
    String? upiId,
    bool? isOnline,
    bool? isLoading,
    bool? isSaving,
    bool? saveSuccess,
  }) {
    return EditProfileFormState(
      profilePhotoPath: profilePhotoPath ?? this.profilePhotoPath,
      drivingLicenceFrontPath: drivingLicenceFrontPath ?? this.drivingLicenceFrontPath,
      drivingLicenceBackPath: drivingLicenceBackPath ?? this.drivingLicenceBackPath,
      aadharPath: aadharPath ?? this.aadharPath,
      aadharBackPath: aadharBackPath ?? this.aadharBackPath,
      panPath: panPath ?? this.panPath,
      address: address ?? this.address,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      dob: dob ?? this.dob,
      aadharNumber: aadharNumber ?? this.aadharNumber,
      panNumber: panNumber ?? this.panNumber,
      drivingLicenceNumber: drivingLicenceNumber ?? this.drivingLicenceNumber,
      bankName: bankName ?? this.bankName,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      upiId: upiId ?? this.upiId,
      isOnline: isOnline ?? this.isOnline,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      saveSuccess: saveSuccess ?? false,
    );
  }

  @override
  List<Object?> get props => [
        profilePhotoPath,
        drivingLicenceFrontPath,
        drivingLicenceBackPath,
        aadharPath,
        aadharBackPath,
        panPath,
        address,
        fullName,
        phoneNumber,
        email,
        dob,
        aadharNumber,
        panNumber,
        drivingLicenceNumber,
        bankName,
        accountHolderName,
        accountNumber,
        ifscCode,
        upiId,
        isOnline,
        isLoading,
        isSaving,
        saveSuccess,
      ];
}

class EditProfileError extends EditProfileState {
  final String message;

  const EditProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
