import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/usecases/get_address_usecase.dart';
import '../../domain/usecases/get_driver_profile_usecase.dart';
import '../../domain/usecases/pick_image_usecase.dart';
import '../../domain/usecases/update_driver_profile_usecase.dart';
import 'edit_profile_event.dart';
import 'edit_profile_state.dart';

class EditProfileBloc extends Bloc<EditProfileEvent, EditProfileState> {
  final PickImageUseCase pickImageUseCase;
  final GetAddressUseCase getAddressUseCase;
  final GetDriverProfileUseCase? getDriverProfileUseCase;
  final UpdateDriverProfileUseCase? updateDriverProfileUseCase;

  EditProfileBloc({
    required this.pickImageUseCase,
    required this.getAddressUseCase,
    this.getDriverProfileUseCase,
    this.updateDriverProfileUseCase,
  }) : super(const EditProfileFormState()) {
    on<PickDocumentEvent>(_onPickDocumentEvent);
    on<UpdateAddressEvent>(_onUpdateAddressEvent);
    on<FetchAddressEvent>(_onFetchAddressEvent);
    on<LoadProfileDataEvent>(_onLoadProfileDataEvent);
    on<SaveProfileEvent>(_onSaveProfileEvent);
  }

  Future<void> _onPickDocumentEvent(
    PickDocumentEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    final currentState = state is EditProfileFormState
        ? state as EditProfileFormState
        : const EditProfileFormState();
        
    final imagePath = await pickImageUseCase.execute(event.source);
    
    if (imagePath != null) {
      switch (event.type) {
        case DocumentType.profilePhoto:
          emit(currentState.copyWith(profilePhotoPath: imagePath));
          break;
        case DocumentType.drivingLicenceFront:
          emit(currentState.copyWith(drivingLicenceFrontPath: imagePath));
          break;
        case DocumentType.drivingLicenceBack:
          emit(currentState.copyWith(drivingLicenceBackPath: imagePath));
          break;
        case DocumentType.aadhar:
          emit(currentState.copyWith(aadharPath: imagePath));
          break;
        case DocumentType.aadharBack:
          emit(currentState.copyWith(aadharBackPath: imagePath));
          break;
        case DocumentType.pan:
          emit(currentState.copyWith(panPath: imagePath));
          break;
      }
    } else {
      // Could emit an error, but usually we just ignore if they cancelled.
    }
  }

  void _onUpdateAddressEvent(
    UpdateAddressEvent event,
    Emitter<EditProfileState> emit,
  ) {
    final currentState = state is EditProfileFormState
        ? state as EditProfileFormState
        : const EditProfileFormState();
    emit(currentState.copyWith(address: event.address));
  }

  Future<void> _onFetchAddressEvent(
    FetchAddressEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    final currentState = state is EditProfileFormState
        ? state as EditProfileFormState
        : const EditProfileFormState();

    // Optionally emit a loading state here if needed

    final address = await getAddressUseCase.execute(
      event.latitude,
      event.longitude,
    );

    emit(currentState.copyWith(address: address));
  }

  String? _resolveMediaPath(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final resolved = ApiEndpoints.resolveImageUrl(raw.trim());
    return resolved.isNotEmpty ? resolved : null;
  }

  Future<void> _onLoadProfileDataEvent(
    LoadProfileDataEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    if (getDriverProfileUseCase == null) return;

    final current = state is EditProfileFormState
        ? state as EditProfileFormState
        : const EditProfileFormState();
    emit(current.copyWith(isLoading: true));

    try {
      final profile = await getDriverProfileUseCase!(
        const GetDriverProfileParams(),
      );
      final docs = profile.documents;
      final aadharNum = profile.aadhaarNumber.isNotEmpty
          ? profile.aadhaarNumber
          : (docs?.aadhaarNumber ?? '');
      final panNum = profile.pancardNumber.isNotEmpty
          ? profile.pancardNumber
          : (docs?.pancardNumber ?? '');
      final dlNum = profile.licenseNumber.isNotEmpty
          ? profile.licenseNumber
          : (docs?.licenseNumber ?? '');
      final aadharImg = (docs?.aadhaarCardFront.isNotEmpty ?? false)
          ? docs!.aadhaarCardFront
          : docs?.aadhaarCardImage;

      emit(
        EditProfileFormState(
          fullName: profile.fullName,
          phoneNumber: profile.phone,
          email: profile.email,
          address: profile.address,
          dob: profile.dateOfBirth.isNotEmpty ? profile.dateOfBirth : null,
          aadharNumber: aadharNum.isNotEmpty ? aadharNum : null,
          panNumber: panNum.isNotEmpty ? panNum : null,
          drivingLicenceNumber: dlNum.isNotEmpty ? dlNum : null,
          bankName: profile.bankName.isNotEmpty ? profile.bankName : null,
          accountHolderName: profile.accountHolderName.isNotEmpty
              ? profile.accountHolderName
              : null,
          accountNumber: profile.accountNumber.isNotEmpty
              ? profile.accountNumber
              : null,
          ifscCode: profile.ifscCode.isNotEmpty ? profile.ifscCode : null,
          upiId: profile.upiId.isNotEmpty ? profile.upiId : null,
          profilePhotoPath: _resolveMediaPath(docs?.selfie),
          aadharPath: _resolveMediaPath(aadharImg),
          aadharBackPath: _resolveMediaPath(docs?.aadhaarCardBack),
          panPath: _resolveMediaPath(docs?.pancard),
          drivingLicenceFrontPath: _resolveMediaPath(docs?.drivingLicense),
          isOnline: profile.isOnline,
          isLoading: false,
        ),
      );
    } catch (e) {
      emit(EditProfileError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> _onSaveProfileEvent(
    SaveProfileEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    if (updateDriverProfileUseCase == null) return;

    final current = state is EditProfileFormState
        ? state as EditProfileFormState
        : const EditProfileFormState();
    emit(current.copyWith(isSaving: true, saveSuccess: false));

    try {
      final nameParts = event.fullName
          .trim()
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList();
      final firstName = nameParts.isNotEmpty ? nameParts.first : '';
      final lastName = nameParts.length > 1
          ? nameParts.sublist(1).join(' ')
          : '';

      bool isLocalFile(String? path) =>
          path != null &&
          path.trim().isNotEmpty &&
          !path.trim().startsWith('http');

      final body = <String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
        if (event.email.trim().isNotEmpty) 'email': event.email.trim(),
        'address': event.address.trim(),
        if (event.dateOfBirth.trim().isNotEmpty)
          'dateOfBirth': event.dateOfBirth.trim(),
        'isOnline': event.isOnline,
        if (event.bankName.trim().isNotEmpty) 'bankName': event.bankName.trim(),
        if (event.accountHolderName.trim().isNotEmpty)
          'accountHolderName': event.accountHolderName.trim(),
        if (event.accountNumber.trim().isNotEmpty)
          'accountNumber': event.accountNumber.trim(),
        if (event.ifscCode.trim().isNotEmpty) 'ifscCode': event.ifscCode.trim(),
        if (event.upiId.trim().isNotEmpty) 'upiId': event.upiId.trim(),
        if (event.licenseNumber.trim().isNotEmpty)
          'licenseNumber': event.licenseNumber.trim(),
        if (event.aadhaarNumber.trim().isNotEmpty)
          'aadhaarNumber': event.aadhaarNumber.trim(),
        if (event.pancardNumber.trim().isNotEmpty)
          'pancardNumber': event.pancardNumber.trim(),
        if (isLocalFile(current.profilePhotoPath))
          'selfie': current.profilePhotoPath!.trim(),
        if (isLocalFile(current.panPath)) 'pancard': current.panPath!.trim(),
        if (isLocalFile(current.aadharPath))
          'aadhaarCardFront': current.aadharPath!.trim(),
        if (isLocalFile(current.aadharBackPath))
          'aadhaarCardBack': current.aadharBackPath!.trim(),
        if (isLocalFile(current.drivingLicenceFrontPath))
          'drivingLicense': current.drivingLicenceFrontPath!.trim(),
      };

      final updated = await updateDriverProfileUseCase!(
        UpdateDriverProfileParams(body: body),
      );
      final updatedDocs = updated.documents;
      final updatedAadharFront =
          (updatedDocs?.aadhaarCardFront.isNotEmpty ?? false)
          ? updatedDocs!.aadhaarCardFront
          : updatedDocs?.aadhaarCardImage;

      emit(
        current.copyWith(
          fullName: updated.fullName,
          phoneNumber: updated.phone,
          email: updated.email,
          address: updated.address,
          dob: updated.dateOfBirth.isNotEmpty
              ? updated.dateOfBirth
              : (event.dateOfBirth.trim().isNotEmpty
                    ? event.dateOfBirth.trim()
                    : current.dob),
          aadharNumber: updated.aadhaarNumber.isNotEmpty
              ? updated.aadhaarNumber
              : event.aadhaarNumber,
          panNumber: updated.pancardNumber.isNotEmpty
              ? updated.pancardNumber
              : event.pancardNumber,
          drivingLicenceNumber: updated.licenseNumber.isNotEmpty
              ? updated.licenseNumber
              : event.licenseNumber,
          bankName: updated.bankName.isNotEmpty
              ? updated.bankName
              : (event.bankName.trim().isNotEmpty
                    ? event.bankName.trim()
                    : current.bankName),
          accountHolderName: updated.accountHolderName.isNotEmpty
              ? updated.accountHolderName
              : (event.accountHolderName.trim().isNotEmpty
                    ? event.accountHolderName.trim()
                    : current.accountHolderName),
          accountNumber: updated.accountNumber.isNotEmpty
              ? updated.accountNumber
              : (event.accountNumber.trim().isNotEmpty
                    ? event.accountNumber.trim()
                    : current.accountNumber),
          ifscCode: updated.ifscCode.isNotEmpty
              ? updated.ifscCode
              : (event.ifscCode.trim().isNotEmpty
                    ? event.ifscCode.trim()
                    : current.ifscCode),
          upiId: updated.upiId.isNotEmpty
              ? updated.upiId
              : (event.upiId.trim().isNotEmpty
                    ? event.upiId.trim()
                    : current.upiId),
          profilePhotoPath:
              _resolveMediaPath(updatedDocs?.selfie) ??
              current.profilePhotoPath,
          aadharPath:
              _resolveMediaPath(updatedAadharFront) ?? current.aadharPath,
          aadharBackPath:
              _resolveMediaPath(updatedDocs?.aadhaarCardBack) ??
              current.aadharBackPath,
          panPath: _resolveMediaPath(updatedDocs?.pancard) ?? current.panPath,
          drivingLicenceFrontPath:
              _resolveMediaPath(updatedDocs?.drivingLicense) ??
              current.drivingLicenceFrontPath,
          isOnline: updated.isOnline,
          isSaving: false,
          saveSuccess: true,
        ),
      );
    } catch (e) {
      emit(current.copyWith(isSaving: false, saveSuccess: false));
      emit(EditProfileError(e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
