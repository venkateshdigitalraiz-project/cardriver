import 'package:flutter/material.dart';
import '../../../../core/style/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/app_router.dart';
import '../../../../injection_container.dart';
import '../../../profile/domain/entities/driver_documents_entity.dart';
import '../../../profile/domain/entities/driver_profile_entity.dart';
import '../bloc/documents_bloc.dart';
import '../bloc/documents_event.dart';
import '../bloc/documents_state.dart';

class DocumentsPage extends StatelessWidget {
  final DriverDocumentsEntity? documents;
  final DriverProfileEntity? profile;

  const DocumentsPage({super.key, this.documents, this.profile});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => InjectionContainer.createDocumentsBloc(
        documents: documents,
        profile: profile,
      ),
      child: const _DocumentsView(),
    );
  }
}

class _DocumentsView extends StatelessWidget {
  const _DocumentsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => context.safePop(),
        ),
        centerTitle: true,
        title: const Text(
          'Verification Documents',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Documents',
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2B78E4)),
            onPressed: () {
              context.read<DocumentsBloc>().add(const RefreshDocumentsEvent());
            },
          ),
        ],
      ),
      body: BlocConsumer<DocumentsBloc, DocumentsState>(
        listenWhen: (previous, current) {
          if (current is DocumentsLoaded && current.message != null) {
            return previous is! DocumentsLoaded ||
                previous.message != current.message;
          }
          if (current is DocumentsError) {
            return previous is! DocumentsError ||
                previous.message != current.message;
          }
          return false;
        },
        listener: (context, state) {
          if (state is DocumentsLoaded && state.message != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message!),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                backgroundColor: AppColors.secondary,
              ),
            );
          } else if (state is DocumentsError) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is DocumentsLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading driver documents...',
                    style: TextStyle(color: AppColors.hint, fontSize: 14),
                  ),
                ],
              ),
            );
          } else if (state is DocumentsError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<DocumentsBloc>().add(
                          const RefreshDocumentsEvent(),
                        );
                      },
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2B78E4),
                      ),
                    ),
                  ],
                ),
              ),
            );
          } else if (state is DocumentsLoaded) {
            final docs = state.driverDocuments;
            final verifiedCount = state.verifiedCount;
            final missingCount = state.missingCount;
            final totalCount = docs.length;
            final progress = totalCount > 0
                ? (verifiedCount / totalCount)
                : 0.0;

            return RefreshIndicator(
              onRefresh: () async {
                context.read<DocumentsBloc>().add(
                  const RefreshDocumentsEvent(),
                );
                await Future.delayed(const Duration(milliseconds: 600));
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overview Summary Card
                    _VerificationSummaryCard(
                      verifiedCount: verifiedCount,
                      totalCount: totalCount,
                      progress: progress,
                      missingCount: missingCount,
                    ),
                    const SizedBox(height: 20),

                    // Section Heading
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Required Documents',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '$verifiedCount of $totalCount Verified',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Document Cards List
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = docs[index];
                        return _DocumentCard(
                          doc: item,
                          onTap:
                              () {}, //=> _showDocumentDetailSheet(context, item),
                        );
                      },
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }
}

class _VerificationSummaryCard extends StatelessWidget {
  final int verifiedCount;
  final int totalCount;
  final double progress;
  final int missingCount;

  const _VerificationSummaryCard({
    required this.verifiedCount,
    required this.totalCount,
    required this.progress,
    required this.missingCount,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAllVerified = (missingCount == 0);
    final String statusMessage = isAllVerified
        ? 'All documents verified successfully!'
        : '$missingCount documents pending verification';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isAllVerified
                      ? AppColors.lightGreen
                      : const Color(0xFFEBF3FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.verified_user_rounded,
                  color: isAllVerified
                      ? AppColors.secondary
                      : const Color(0xFF2B78E4),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Document Verification',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusMessage,
                      style: TextStyle(
                        fontSize: 12,
                        color: isAllVerified
                            ? AppColors.secondary
                            : const Color(0xFFEA580C),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$verifiedCount/$totalCount',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  final DocumentItem doc;
  final VoidCallback onTap;

  const _DocumentCard({required this.doc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color iconColor;
    Color iconBg;

    if (doc.key == 'aadhaar') {
      icon = Icons.badge_outlined;
      iconColor = const Color(0xFFEA580C);
      iconBg = const Color(0xFFFFF7ED);
    } else if (doc.key == 'drivingLicense') {
      icon = Icons.drive_eta_rounded;
      iconColor = const Color(0xFF2B78E4);
      iconBg = const Color(0xFFEBF3FF);
    } else if (doc.key == 'pancard') {
      icon = Icons.credit_card_rounded;
      iconColor = const Color(0xFF7C3AED);
      iconBg = const Color(0xFFF5F3FF);
    } else if (doc.key == 'pvc' || doc.key == 'passport') {
      icon = Icons.verified_user_rounded;
      iconColor = const Color(0xFF0D9488);
      iconBg = const Color(0xFFF0FDFA);
    } else {
      icon = Icons.account_circle_outlined;
      iconColor = const Color(0xFF4F46E5);
      iconBg = const Color(0xFFEEF2FF);
    }

    final isVerified = doc.isVerified;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isVerified ? AppColors.lightGreen : const Color(0xFFFFEDD5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            offset: const Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),

              // Title and details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (((doc.documentNumber != null &&
                            doc.documentNumber!.trim().isNotEmpty) ||
                        doc.subtitle.trim().isNotEmpty)) ...[
                      const SizedBox(height: 3),
                      Text(
                        (doc.documentNumber != null &&
                                doc.documentNumber!.trim().isNotEmpty)
                            ? doc.documentNumber!.trim()
                            : (doc.subtitle.contains(':')
                                  ? doc.subtitle
                                        .split(':')
                                        .last
                                        .split('·')
                                        .first
                                        .trim()
                                  : doc.subtitle.split('·').first.trim()),
                        style: TextStyle(
                          fontSize: 12,
                          color: isVerified
                              ? AppColors.hint
                              : const Color(0xFFEA580C),
                          fontWeight: isVerified
                              ? FontWeight.normal
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Status Badge: Verified or Not Verified only
              _StatusBadge(isVerified: isVerified),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isVerified;

  const _StatusBadge({required this.isVerified});

  @override
  Widget build(BuildContext context) {
    if (isVerified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: AppColors.secondary,
              size: 14,
            ),
            SizedBox(width: 4),
            Text(
              'Verified',
              style: TextStyle(
                color: AppColors.darkGreen,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFEA580C), size: 14),
          SizedBox(width: 4),
          Text(
            'Not Verified',
            style: TextStyle(
              color: Color(0xFF9A3412),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
