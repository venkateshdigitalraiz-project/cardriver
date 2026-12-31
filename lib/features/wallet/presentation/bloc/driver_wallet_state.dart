import 'package:equatable/equatable.dart';
import '../../domain/entities/driver_wallet_entity.dart';

abstract class DriverWalletState extends Equatable {
  const DriverWalletState();

  @override
  List<Object?> get props => [];
}

class DriverWalletInitial extends DriverWalletState {
  const DriverWalletInitial();
}

class DriverWalletLoading extends DriverWalletState {
  final DriverWalletEntity? currentWallet;
  const DriverWalletLoading({this.currentWallet});

  @override
  List<Object?> get props => [currentWallet];
}

class DriverWalletLoaded extends DriverWalletState {
  final DriverWalletEntity wallet;
  final String? successMessage;
  final bool isLoadingMore;

  const DriverWalletLoaded({
    required this.wallet,
    this.successMessage,
    this.isLoadingMore = false,
  });

  DriverWalletLoaded copyWith({
    DriverWalletEntity? wallet,
    String? successMessage,
    bool clearSuccessMessage = false,
    bool? isLoadingMore,
  }) {
    return DriverWalletLoaded(
      wallet: wallet ?? this.wallet,
      successMessage: clearSuccessMessage
          ? null
          : (successMessage ?? this.successMessage),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [wallet, successMessage, isLoadingMore];
}

class DriverWalletError extends DriverWalletState {
  final String message;
  final DriverWalletEntity? currentWallet;

  const DriverWalletError({
    required this.message,
    this.currentWallet,
  });

  @override
  List<Object?> get props => [message, currentWallet];
}
