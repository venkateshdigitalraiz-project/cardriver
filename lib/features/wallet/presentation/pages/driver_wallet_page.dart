import 'package:cardriver/core/cache/common_charges_cache.dart';
import 'package:cardriver/core/style/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../home/presentation/bloc/payment/booking_payment_bloc.dart';
import '../../../home/presentation/bloc/payment/booking_payment_event.dart';
import '../../../home/presentation/bloc/payment/booking_payment_state.dart';
import '../../domain/entities/driver_wallet_transaction_entity.dart';
import '../../../../injection_container.dart';
import '../bloc/driver_wallet_bloc.dart';
import '../bloc/driver_wallet_event.dart';
import '../bloc/driver_wallet_state.dart';

class DriverWalletPage extends StatelessWidget {
  const DriverWalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              InjectionContainer.createDriverWalletBloc()
                ..add(const LoadDriverWalletEvent()),
        ),
        BlocProvider(create: (_) => BookingPaymentBloc()),
      ],
      child: const _DriverWalletView(),
    );
  }
}

class _DriverWalletView extends StatefulWidget {
  const _DriverWalletView();

  @override
  State<_DriverWalletView> createState() => _DriverWalletViewState();
}

class _DriverWalletViewState extends State<_DriverWalletView> {
  double? _pendingAddFundsAmount;

  void _showWithdrawSheet(
    BuildContext context,
    double availableBalance,
    String bankInfo,
  ) {
    final textController = TextEditingController();
    String? amountError;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom:
                    MediaQuery.of(bottomSheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Instant Bank Transfer',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.grey,
                        ),
                        onPressed: () => Navigator.of(bottomSheetContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            bankInfo,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.secondary,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Available to withdraw: ₹${availableBalance.toStringAsFixed(0)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) {
                      if (amountError != null) {
                        setSheetState(() {
                          amountError = null;
                        });
                      }
                    },
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      hintText: 'Enter amount (min ₹100)',
                      errorText: amountError,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        final raw = textController.text.trim();
                        if (raw.isEmpty) {
                          setSheetState(() {
                            amountError = 'Please enter withdrawal amount';
                          });
                          return;
                        }
                        final amount = double.tryParse(raw);
                        if (amount == null || amount <= 0) {
                          setSheetState(() {
                            amountError = 'Please enter a valid amount';
                          });
                          return;
                        }
                        if (amount > availableBalance) {
                          setSheetState(() {
                            amountError =
                                'Amount exceeds available balance (₹${availableBalance.toStringAsFixed(0)})';
                          });
                          return;
                        }
                        Navigator.of(bottomSheetContext).pop();
                        context.read<DriverWalletBloc>().add(
                          WithdrawDriverWalletFundsEvent(
                            amount: amount,
                            destination: bankInfo,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Withdraw to Bank Account',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddMoneySheet(BuildContext context) {
    final textController = TextEditingController();
    String? amountError;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Add Funds to Wallet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.grey),
                        onPressed: () => Navigator.of(bottomSheetContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) {
                      if (amountError != null) {
                        setSheetState(() {
                          amountError = null;
                        });
                      }
                    },
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      hintText: 'Enter amount (e.g. 500)',
                      errorText: amountError,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        final raw = textController.text.trim();
                        if (raw.isEmpty) {
                          setSheetState(() {
                            amountError = 'Please enter amount to add';
                          });
                          return;
                        }
                        final amount = double.tryParse(raw);
                        if (amount == null || amount <= 0) {
                          setSheetState(() {
                            amountError = 'Please enter a valid amount';
                          });
                          return;
                        }
                        final paymentConfig = CommonChargesCache
                            .instance
                            .currentCharges
                            ?.paymentConfig;
                        if (paymentConfig == null ||
                            !paymentConfig.isEnabled ||
                            paymentConfig.provider.toLowerCase() != 'razorpay' ||
                            paymentConfig.keyId.trim().isEmpty) {
                          setSheetState(() {
                            amountError =
                                'Razorpay is not configured on this server.';
                          });
                          return;
                        }
                        Navigator.of(bottomSheetContext).pop();
                        _pendingAddFundsAmount = amount;
                        context.read<BookingPaymentBloc>().add(
                          StartRazorpayPaymentEvent(
                            keyId: paymentConfig.keyId,
                            amountInInr: amount,
                            currency: paymentConfig.currency,
                            bookingId:
                                'wallet_recharge_${DateTime.now().millisecondsSinceEpoch}',
                            description: 'Add Funds to Driver Wallet',
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Proceed to Add Funds',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BookingPaymentBloc, BookingPaymentState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, paymentState) {
        if (paymentState.status == BookingPaymentStatus.success) {
          final amount = _pendingAddFundsAmount;
          _pendingAddFundsAmount = null;
          context.read<BookingPaymentBloc>().add(
            const ResetBookingPaymentEvent(),
          );
          if (amount != null && amount > 0) {
            context.read<DriverWalletBloc>().add(
              AddMoneyToDriverWalletEvent(amount: amount, method: 'razorpay'),
            );
          }
        } else if (paymentState.status == BookingPaymentStatus.failure) {
          _pendingAddFundsAmount = null;
          final errorMessage =
              paymentState.errorMessage ?? 'Payment failed. Please try again.';
          context.read<BookingPaymentBloc>().add(
            const ResetBookingPaymentEvent(),
          );
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Driver Wallet',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.textPrimary,
            ),
            onPressed: () {
              context.read<DriverWalletBloc>().add(
                const RefreshDriverWalletEvent(),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<DriverWalletBloc, DriverWalletState>(
        listenWhen: (previous, current) {
          if (current is DriverWalletLoaded && current.successMessage != null) {
            return previous is! DriverWalletLoaded ||
                previous.successMessage != current.successMessage;
          }
          if (current is DriverWalletError) {
            return previous is! DriverWalletError ||
                previous.message != current.message;
          }
          return false;
        },
        listener: (context, state) {
          if (state is DriverWalletLoaded && state.successMessage != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.successMessage!),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.secondary,
              ),
            );
          } else if (state is DriverWalletError) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.red.shade600,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is DriverWalletLoading && state.currentWallet == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final wallet = state is DriverWalletLoaded
              ? state.wallet
              : (state is DriverWalletLoading
                    ? state.currentWallet
                    : (state is DriverWalletError
                          ? state.currentWallet
                          : null));

          final currentBalance = wallet?.balance ?? 0.0;
          final todayEarnings = wallet?.todayEarnings ?? 0.0;
          final totalWithdrawn = wallet?.totalWithdrawn ?? 0.0;
          final commissionTotal = wallet?.commissionTotal ?? 0.0;
          final penaltyTotal = wallet?.penaltyTotal ?? 0.0;
          final driverId = wallet?.driverId ?? '';
          final bankInfo = (wallet?.bankAccountInfo.isNotEmpty ?? false)
              ? wallet!.bankAccountInfo
              : (driverId.isNotEmpty ? driverId : '');
          final allTxns = wallet?.transactions ?? [];
          final hasMore = wallet?.hasMore ?? false;
          final isLoadingMore =
              state is DriverWalletLoaded && state.isLoadingMore;

          return RefreshIndicator(
            onRefresh: () async {
              context.read<DriverWalletBloc>().add(
                const RefreshDriverWalletEvent(),
              );
            },
            color: AppColors.primary,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (hasMore &&
                    !isLoadingMore &&
                    notification.metrics.pixels >=
                        notification.metrics.maxScrollExtent - 150) {
                  context.read<DriverWalletBloc>().add(
                    const LoadMoreDriverWalletTransactionsEvent(),
                  );
                }
                return false;
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // Blue Header Banner with Wallet Balance
                    _buildHeaderCard(
                      context,
                      currentBalance,
                      todayEarnings,
                      totalWithdrawn,
                      bankInfo,
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Breakdown summary (Commission & Penalties from /api/driver/wallet)
                          _buildBreakdownRow(
                            commissionTotal: commissionTotal,
                            penaltyTotal: penaltyTotal,
                          ),
                          const SizedBox(height: 16),

                          // Driver / Payout Bank Tile (only when dynamic data is present)
                          if (bankInfo.isNotEmpty) ...[
                            _buildBankTile(bankInfo),
                            const SizedBox(height: 24),
                          ],

                          // Transactions Section
                          _buildTransactionsSection(
                            context,
                            allTxns,
                            hasMore: hasMore,
                            isLoadingMore: isLoadingMore,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    double balance,
    double todayEarnings,
    double totalWithdrawn,
    String bankInfo,
  ) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Available for Withdrawal',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      color: AppColors.darkOrange,
                      size: 15,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Instant Payout',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '₹ ${balance.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 18),

          // Action Buttons: Withdraw & Add Cash
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _showWithdrawSheet(context, balance, bankInfo),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                  label: const Text(
                    'Withdraw',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddMoneySheet(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(
                      color: AppColors.textPrimary,
                      width: 1.4,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Add Funds',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Overview Stats (Today's Earnings | Total Withdrawn)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ride Earnings',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹ ${todayEarnings.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 30,
                  width: 1,
                  color: AppColors.textPrimary.withValues(alpha: 0.15),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Withdrawn',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹ ${totalWithdrawn.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow({
    required double commissionTotal,
    required double penaltyTotal,
  }) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Commission',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hint,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹ ${commissionTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Penalties',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hint,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹ ${penaltyTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBankTile(String bankInfo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.lightOrange,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Payout Account',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bankInfo,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.secondary,
                  size: 12,
                ),
                SizedBox(width: 4),
                Text(
                  'Linked',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsSection(
    BuildContext context,
    List<DriverWalletTransactionEntity> transactions, {
    bool hasMore = false,
    bool isLoadingMore = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Wallet History',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No wallet transactions found',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: transactions.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final txn = transactions[index];
              final isCredit = txn.type == DriverTransactionType.credit;
              final accentColor = isCredit
                  ? AppColors.secondary
                  : AppColors.error;
              final accentBg = isCredit
                  ? AppColors.lightGreen
                  : const Color(0xFFFEE2E2);
              final formattedDate = DateFormat(
                'dd MMM yyyy • hh:mm a',
              ).format(txn.timestamp.toLocal());

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(width: 4, color: accentColor),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: accentBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    isCredit
                                        ? Icons.south_west_rounded
                                        : Icons.north_east_rounded,
                                    color: accentColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        txn.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (txn.description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          txn.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            height: 1.35,
                                            color: AppColors.hint,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.schedule_rounded,
                                            size: 12,
                                            color: AppColors.hint,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            formattedDate,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.hint,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${isCredit ? '+' : '-'} ₹${txn.amount.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: accentColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accentBg,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        isCredit ? 'Credited' : 'Debited',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        if (isLoadingMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              ),
            ),
          )
        else if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: TextButton(
                onPressed: () {
                  context.read<DriverWalletBloc>().add(
                    const LoadMoreDriverWalletTransactionsEvent(),
                  );
                },
                child: const Text(
                  'Load More',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
