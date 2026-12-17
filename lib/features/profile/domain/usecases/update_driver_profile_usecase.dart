import 'package:equatable/equatable.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/driver_profile_entity.dart';
import '../repositories/profile_repository.dart';

class UpdateDriverProfileParams extends Equatable {
  final Map<String, dynamic> body;
  final String? token;

  const UpdateDriverProfileParams({required this.body, this.token});

  @override
  List<Object?> get props => [body, token];
}

class UpdateDriverProfileUseCase
    implements UseCase<DriverProfileEntity, UpdateDriverProfileParams> {
  final ProfileRepository repository;

  UpdateDriverProfileUseCase(this.repository);

  @override
  Future<DriverProfileEntity> call(UpdateDriverProfileParams params) async {
    return await repository.updateDriverProfile(
      body: params.body,
      token: params.token,
    );
  }
}
