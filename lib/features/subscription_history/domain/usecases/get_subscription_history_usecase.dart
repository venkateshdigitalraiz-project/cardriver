import 'package:equatable/equatable.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/subscription_history_response_entity.dart';
import '../repositories/subscription_history_repository.dart';

class GetSubscriptionHistoryParams extends Equatable {
  final String? token;
  final String? status;

  const GetSubscriptionHistoryParams({this.token, this.status});

  @override
  List<Object?> get props => [token, status];
}

class GetSubscriptionHistoryUseCase
    implements
        UseCase<SubscriptionHistoryResponseEntity,
            GetSubscriptionHistoryParams> {
  final SubscriptionHistoryRepository repository;

  GetSubscriptionHistoryUseCase(this.repository);

  @override
  Future<SubscriptionHistoryResponseEntity> call(
    GetSubscriptionHistoryParams params,
  ) async {
    return await repository.getSubscriptionHistory(
      token: params.token,
      status: params.status,
    );
  }
}
