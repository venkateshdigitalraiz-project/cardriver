import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/style/app_colors.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/driver_profile_entity.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';

/// Gates feature screens behind driver document/profile approval using [ProfileBloc].
///
/// When the driver profile is verified, [child] is rendered unchanged.
/// When not verified, displays the Document Verification Pending card matching HomePage.
class ProfileVerificationGate extends StatelessWidget {
  final String title;
  final Widget child;
  final bool wrapWithScaffold;
  final DriverProfileEntity? initialProfile;

  const ProfileVerificationGate({
    super.key,
    required this.title,
    required this.child,
    this.wrapWithScaffold = true,
    this.initialProfile,
  });

  static bool isProfileApproved(DriverProfileEntity profile) {
    final normalizedStatus = profile.status.trim().toLowerCase();
    return normalizedStatus == 'verified' ||
        (normalizedStatus != 'pending' &&
            normalizedStatus != 'rejected' &&
            profile.isVerified);
  }

  @override
  Widget build(BuildContext context) {
    if (initialProfile != null) {
      if (isProfileApproved(initialProfile!)) {
        return child;
      }
      return _wrapIfNeeded(context, _buildPendingCard(context));
    }

    ProfileBloc? existingBloc;
    try {
      existingBloc = context.read<ProfileBloc>();
    } catch (_) {
      existingBloc = null;
    }

    if (existingBloc != null) {
      return _buildGateContent();
    }

    return BlocProvider<ProfileBloc>(
      create: (_) =>
          InjectionContainer.createProfileBloc()..add(const LoadProfileEvent()),
      child: _buildGateContent(),
    );
  }

  Widget _buildGateContent() {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is ProfileInitial) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.read<ProfileBloc>().add(const LoadProfileEvent());
            }
          });
          return _wrapIfNeeded(
            context,
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (state is ProfileLoading) {
          return _wrapIfNeeded(
            context,
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (state is ProfileLoaded) {
          final profile = state.driverProfile;
          if (profile != null && isProfileApproved(profile)) {
            return child;
          }
          return _wrapIfNeeded(context, _buildPendingCard(context));
        }

        return _wrapIfNeeded(context, _buildPendingCard(context));
      },
    );
  }

  Widget _wrapIfNeeded(BuildContext context, Widget body) {
    if (!wrapWithScaffold) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.grey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              body,
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: body,
        ),
      ),
    );
  }

  Widget _buildPendingCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade600, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top_rounded,
                  color: Colors.amber.shade900,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Document Verification Pending',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Your documents are currently under verification. Please wait for document approval—you can access this feature once your profile is verified.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                context.read<ProfileBloc>().add(const RefreshProfileEvent());
              },
              icon: Icon(
                Icons.refresh_rounded,
                size: 18,
                color: Colors.amber.shade900,
              ),
              label: Text(
                'Refresh Status',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.amber.shade900,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.amber.shade700),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
