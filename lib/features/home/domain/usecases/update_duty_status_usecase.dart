import 'package:equatable/equatable.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/home_repository.dart';

class UpdateDutyStatusParams extends Equatable {
  final bool isOnline;
  final String? token;

  const UpdateDutyStatusParams({
    required this.isOnline,
    this.token,
  });

  @override
  List<Object?> get props => [isOnline, token];
}

class UpdateDutyStatusUseCase implements UseCase<bool, UpdateDutyStatusParams> {
  final HomeRepository repository;

  UpdateDutyStatusUseCase(this.repository);

  @override
  Future<bool> call(UpdateDutyStatusParams params) async {
    return await repository.updateDutyStatus(
      isOnline: params.isOnline,
      token: params.token,
    );
  }
}
