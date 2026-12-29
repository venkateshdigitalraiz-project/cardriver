import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';

abstract class EditProfileEvent extends Equatable {
  const EditProfileEvent();

  @override
  List<Object?> get props => [];
}

enum DocumentType {
  profilePhoto,
  drivingLicenceFront,
  drivingLicenceBack,
  aadhar,
  aadharBack,
  pan,
}

class PickDocumentEvent extends EditProfileEvent {
  final ImageSource source;
  final DocumentType type;

  const PickDocumentEvent({required this.source, required this.type});

  @override
  List<Object?> get props => [source, type];
}

class UpdateAddressEvent extends EditProfileEvent {
  final String address;

  const UpdateAddressEvent(this.address);

  @override
  List<Object?> get props => [address];
}

class FetchAddressEvent extends EditProfileEvent {
  final double latitude;
  final double longitude;

  const FetchAddressEvent(this.latitude, this.longitude);

  @override
  List<Object?> get props => [latitude, longitude];
}

class LoadProfileDataEvent extends EditProfileEvent {
  const LoadProfileDataEvent();

  @override
  List<Object?> get props => [];
}

class SaveProfileEvent extends EditProfileEvent {
  final String fullName;
  final String email;
  final String address;
  final String dateOfBirth;
  final bool isOnline;
  final String bankName;
  final String accountHolderName;
  final String accountNumber;
  final String ifscCode;
  final String upiId;
  final String licenseNumber;
  final String aadhaarNumber;
  final String pancardNumber;

  const SaveProfileEvent({
    required this.fullName,
    this.email = '',
    required this.address,
    this.dateOfBirth = '',
    required this.isOnline,
    this.bankName = '',
    this.accountHolderName = '',
    this.accountNumber = '',
    this.ifscCode = '',
    this.upiId = '',
    this.licenseNumber = '',
    this.aadhaarNumber = '',
    this.pancardNumber = '',
  });

  @override
  List<Object?> get props => [
        fullName,
        email,
        address,
        dateOfBirth,
        isOnline,
        bankName,
        accountHolderName,
        accountNumber,
        ifscCode,
        upiId,
        licenseNumber,
        aadhaarNumber,
        pancardNumber,
      ];
}
