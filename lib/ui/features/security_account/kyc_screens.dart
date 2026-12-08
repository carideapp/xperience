import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

/// Entry point for KYC that routes to the current KYC status screen.
class KycEntryScreen extends StatelessWidget {
  const KycEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;

    if (vm.isLoadingKyc && vm.kycRecord == null) {
      return XfxScaffold(
        backgroundColor: colors.surface,
        appBar: const XfxAppBar(showBrandTitle: true),
        body: const Padding(
          padding: AppSpacing.screenPadding,
          child: Center(
            child: XfxCard(
              elevated: true,
              padding: EdgeInsets.all(AppSpacing.xl),
              child: XfxStateView(
                kind: XfxStateKind.loading,
                message: 'Checking verification status...',
              ),
            ),
          ),
        ),
      );
    }

    if (vm.kycError != null && vm.kycRecord == null) {
      return XfxScaffold(
        backgroundColor: colors.surface,
        appBar: const XfxAppBar(showBrandTitle: true),
        body: SecurityErrorScreen(
          error: vm.kycError!,
          onRetry: vm.retryAll,
        ),
      );
    }

    final status = vm.kycRecord?.status ?? vm.profile?.kycStatus ?? 'not_started';
    return switch (status) {
      'verified' => const KycVerifiedScreen(),
      'pending' || 'under_review' => const KycPendingScreen(),
      'rejected' || 'expired' => const KycRejectedScreen(),
      _ => const KycIntroScreen(),
    };
  }
}

/// KYC introduction screen.
class KycIntroScreen extends StatelessWidget {
  const KycIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SecurityAccountViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.badge_outlined,
              title: 'Verify your identity',
              subtitle: 'Complete verification to meet account requirements.',
              statusLabel: 'Not started',
              statusTone: XfxBadgeTone.neutral,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.lock_outline_rounded,
              tone: SecurityBadgeTone.success,
              title: 'Your information is protected',
              body: 'Documents are used for identity and compliance checks.',
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecuritySectionGroup(
              title: 'Verification steps',
              items: [
                SecurityMenuItem(
                  icon: Icons.person_outline_rounded,
                  title: '1. Confirm personal information',
                  subtitle: 'Use the details on your identity document',
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.upload_file_outlined,
                  title: '2. Upload a valid document',
                  subtitle: 'Clear, complete and unexpired',
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.fact_check_outlined,
                  title: '3. Review and submit',
                  subtitle: 'The team will verify your information',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Start verification',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const KycPersonalDetailsScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC personal details confirmation screen.
class KycPersonalDetailsScreen extends StatefulWidget {
  const KycPersonalDetailsScreen({super.key});

  @override
  State<KycPersonalDetailsScreen> createState() =>
      _KycPersonalDetailsScreenState();
}

class _KycPersonalDetailsScreenState extends State<KycPersonalDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _nationalityCtrl;
  late final TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    final vm = context.read<SecurityAccountViewModel>();
    _firstNameCtrl = TextEditingController(text: vm.kycFirstName);
    _lastNameCtrl = TextEditingController(text: vm.kycLastName);
    _dobCtrl = TextEditingController(text: vm.kycDateOfBirth);
    _nationalityCtrl = TextEditingController(text: vm.kycNationality);
    _addressCtrl = TextEditingController(text: vm.kycAddress);
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _dobCtrl.dispose();
    _nationalityCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.person_outline_rounded,
                title: 'Confirm your details',
                subtitle:
                    'Enter your legal information as shown on your document.',
                statusLabel: 'Step 1 of 3',
                statusTone: XfxBadgeTone.success,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxTextField(
                      label: 'Legal first name',
                      controller: _firstNameCtrl,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Legal first name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxTextField(
                      label: 'Legal last name',
                      controller: _lastNameCtrl,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Legal last name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxTextField(
                      label: 'Date of birth',
                      hint: 'DD MMM YYYY',
                      controller: _dobCtrl,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Date of birth',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxTextField(
                      label: 'Nationality',
                      controller: _nationalityCtrl,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Nationality',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxTextField(
                      label: 'Residential address',
                      controller: _addressCtrl,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Residential address',
                      ),
                    ),
                  ],
                ),
              ),
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  message: vm.actionError!.message,
                  variant: XfxBannerVariant.error,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Choose identity document',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final ok = await vm.saveKycPersonalDetails(
                    firstName: _firstNameCtrl.text,
                    lastName: _lastNameCtrl.text,
                    dateOfBirth: _dobCtrl.text,
                    nationality: _nationalityCtrl.text,
                    address: _addressCtrl.text,
                  );
                  if (ok && context.mounted) {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const IdentityDocumentSelectionScreen(),
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Identity document selection screen.
class IdentityDocumentSelectionScreen extends StatelessWidget {
  const IdentityDocumentSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final selected = vm.selectedDocumentType;

    IconData iconFor(KycDocumentType type) => switch (type) {
          KycDocumentType.nationalId => Icons.credit_card_outlined,
          KycDocumentType.passport => Icons.menu_book_outlined,
          KycDocumentType.driversLicence => Icons.directions_car_outlined,
        };

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.badge_outlined,
              title: 'Choose identity document',
              subtitle:
                  'Use a valid, government-issued document accepted by the platform.',
              statusLabel: 'Step 2 of 3',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Accepted documents',
              items: [
                for (final docType in KycDocumentType.values)
                  SecurityMenuItem(
                    icon: iconFor(docType),
                    tone: selected == docType
                        ? SecurityBadgeTone.success
                        : SecurityBadgeTone.primary,
                    title: docType.label,
                    subtitle: docType.subtitle,
                    showChevron: false,
                    trailing: selected == docType
                        ? Icon(
                            Icons.check_circle_rounded,
                            size: AppSpacing.iconMd,
                            color: colors.primary,
                          )
                        : Icon(
                            Icons.radio_button_unchecked_rounded,
                            size: AppSpacing.iconMd,
                            color: colors.textMuted,
                          ),
                    onTap: () => vm.selectKycDocumentType(docType),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Accepted document types follow platform compliance rules.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Use ${selected.label.toLowerCase()}',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const DocumentUploadScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Document upload screen using `image_picker`.
class DocumentUploadScreen extends StatelessWidget {
  const DocumentUploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final docType = vm.selectedDocumentType;
    final canProceed = vm.frontFilePath != null &&
        (!docType.requiresBack || vm.backFilePath != null);

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.upload_file_outlined,
              title: 'Upload your document',
              subtitle:
                  'Make sure all details are clear and the full document is visible.',
              statusLabel: canProceed ? 'Ready to review' : docType.label,
              statusTone:
                  canProceed ? XfxBadgeTone.success : XfxBadgeTone.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            _DocumentSlotCard(
              title: docType.requiresBack
                  ? 'Front of identity document'
                  : 'Photo information page',
              filePath: vm.frontFilePath,
              fileSizeBytes: vm.frontFileSizeBytes,
              onTap: () => _pickSourceSheet(
                context,
                vm,
                KycDocumentSide.front,
              ),
            ),
            if (docType.requiresBack) ...[
              const SizedBox(height: AppSpacing.md),
              _DocumentSlotCard(
                title: 'Back of identity document',
                filePath: vm.backFilePath,
                fileSizeBytes: vm.backFileSizeBytes,
                onTap: () => _pickSourceSheet(
                  context,
                  vm,
                  KycDocumentSide.back,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              items: [
                SecurityMenuItem(
                  icon: Icons.camera_alt_outlined,
                  title: vm.frontFilePath == null
                      ? 'Upload document'
                      : 'Replace document',
                  subtitle: 'Take a photo or choose from device',
                  onTap: () => _pickSourceSheet(
                    context,
                    vm,
                    KycDocumentSide.front,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No glare, blur or cropped corners. Do not upload edited documents.',
              style: typography.bodyMuted,
            ),
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Review submission',
              onPressed: canProceed
                  ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: vm,
                            child: const KycReviewScreen(),
                          ),
                        ),
                      )
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  void _pickSourceSheet(
    BuildContext context,
    SecurityAccountViewModel vm,
    KycDocumentSide side,
  ) {
    showXfxBottomSheet<void>(
      context: context,
      title: 'Select image source',
      subtitle: 'Take a clear photo or choose an existing file.',
      child: Column(
        children: [
          XfxButton(
            label: 'Take a photo',
            icon: Icons.camera_alt_outlined,
            onPressed: () async {
              Navigator.of(context).pop();
              await vm.pickKycDocument(side: side, source: ImageSource.camera);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Choose from gallery',
            icon: Icons.photo_library_outlined,
            variant: XfxButtonVariant.secondary,
            onPressed: () async {
              Navigator.of(context).pop();
              await vm.pickKycDocument(side: side, source: ImageSource.gallery);
            },
          ),
        ],
      ),
    );
  }
}

class _DocumentSlotCard extends StatelessWidget {
  const _DocumentSlotCard({
    required this.title,
    required this.filePath,
    required this.fileSizeBytes,
    required this.onTap,
  });

  final String title;
  final String? filePath;
  final int? fileSizeBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final fileName = filePath?.split(Platform.pathSeparator).last;
    final sizeLabel = fileSizeBytes != null
        ? '${(fileSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB'
        : null;
    final isUploaded = fileName != null;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          SecurityIconBadge(
            icon: isUploaded
                ? Icons.check_circle_outline_rounded
                : Icons.upload_rounded,
            tone: isUploaded
                ? SecurityBadgeTone.success
                : SecurityBadgeTone.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  isUploaded
                      ? '$fileName${sizeLabel != null ? ' · $sizeLabel' : ''} · Ready'
                      : 'Tap to take a photo or choose from device',
                  style: typography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            isUploaded ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
            size: AppSpacing.iconMd,
            color: isUploaded ? colors.success : colors.textMuted,
          ),
        ],
      ),
    );
  }
}

/// KYC review and submit screen.
class KycReviewScreen extends StatefulWidget {
  const KycReviewScreen({super.key});

  @override
  State<KycReviewScreen> createState() => _KycReviewScreenState();
}

class _KycReviewScreenState extends State<KycReviewScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final docType = vm.selectedDocumentType;
    final fileCount = (vm.frontFilePath != null ? 1 : 0) +
        (docType.requiresBack && vm.backFilePath != null ? 1 : 0);

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.fact_check_outlined,
              title: 'Review your submission',
              subtitle: 'Check your details and uploads before sending.',
              statusLabel: 'Step 3 of 3',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Submission summary',
              items: [
                SecurityMenuItem(
                  icon: Icons.person_outline_rounded,
                  title: 'Full legal name',
                  subtitle: '${vm.kycFirstName} ${vm.kycLastName}'.trim(),
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.cake_outlined,
                  title: 'Date of birth',
                  subtitle:
                      vm.kycDateOfBirth.isEmpty ? '—' : vm.kycDateOfBirth,
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.badge_outlined,
                  title: 'Document type',
                  subtitle: docType.label,
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.attach_file_rounded,
                  tone: SecurityBadgeTone.success,
                  title: 'Files',
                  subtitle: docType.requiresBack
                      ? 'Front and back · $fileCount documents'
                      : '$fileCount document',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: CheckboxListTile(
                value: _confirmed,
                activeColor: colors.primary,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) => setState(() => _confirmed = v ?? false),
                title: Text(
                  'I confirm this information is accurate and these documents belong to me.',
                  style: typography.bodyMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Submit for verification',
              isLoading: vm.isSubmitting,
              onPressed: _confirmed
                  ? () async {
                      final ok = await vm.submitKyc();
                      if (!context.mounted) return;
                      if (ok) {
                        await Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => ChangeNotifierProvider.value(
                              value: vm,
                              child: const KycPendingScreen(),
                            ),
                          ),
                        );
                      } else {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChangeNotifierProvider.value(
                              value: vm,
                              child: const KycUploadErrorScreen(),
                            ),
                          ),
                        );
                      }
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC pending / under review screen.
class KycPendingScreen extends StatelessWidget {
  const KycPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;
    final record = vm.kycRecord;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.hourglass_top_rounded,
              title: 'Verification in progress',
              subtitle: 'Your documents have been submitted for review.',
              statusLabel: 'Pending review',
              statusTone: XfxBadgeTone.warning,
              footer: SecurityHeroMetaStrip(
                items: [
                  if (record?.documentType != null)
                    SecurityHeroMetaItem(
                      label: 'Document type',
                      value: KycDocumentType.fromId(record!.documentType).label,
                    ),
                  SecurityHeroMetaItem(
                    label: 'Submitted',
                    value: AppFormatters.formatDateTime(record?.submittedAt),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.notifications_active_outlined,
              tone: SecurityBadgeTone.warning,
              title: 'Pending review',
              body:
                  'We\'ll notify you when verification is complete or more information is needed.',
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Submission details',
              items: [
                if (record?.documentType != null)
                  SecurityMenuItem(
                    icon: Icons.badge_outlined,
                    title: 'Document type',
                    subtitle:
                        KycDocumentType.fromId(record!.documentType).label,
                    showChevron: false,
                  ),
                SecurityMenuItem(
                  icon: Icons.schedule_rounded,
                  title: 'Submitted',
                  subtitle: AppFormatters.formatDateTime(record?.submittedAt),
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC verified screen.
class KycVerifiedScreen extends StatelessWidget {
  const KycVerifiedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final record = vm.kycRecord;
    final fullName = vm.profile?.fullName ?? '';
    final verifiedMeta = [
      if (fullName.isNotEmpty) fullName,
      if (record?.reviewedAt != null)
        'Verified ${AppFormatters.formatDate(record!.reviewedAt)}',
    ].join(' · ');

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.verified_user_outlined,
              title: 'Identity verified',
              subtitle: 'Your identity checks are complete.',
              statusLabel: 'Verified',
              statusTone: XfxBadgeTone.success,
              footer: SecurityHeroMetaStrip(
                items: [
                  SecurityHeroMetaItem(
                    label: 'Document',
                    value: record?.documentType != null
                        ? KycDocumentType.fromId(record!.documentType).label
                        : 'Government-issued ID',
                  ),
                  if (record?.reviewedAt != null)
                    SecurityHeroMetaItem(
                      label: 'Verified on',
                      value: AppFormatters.formatDate(record!.reviewedAt),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: Icons.check_circle_outline_rounded,
              tone: SecurityBadgeTone.success,
              title: 'Verified',
              body: verifiedMeta.isNotEmpty
                  ? verifiedMeta
                  : 'Your identity verification is complete.',
              trailing: const XfxStatusBadge(
                label: 'Verified',
                tone: XfxBadgeTone.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Verified document',
              items: [
                SecurityMenuItem(
                  icon: Icons.badge_outlined,
                  tone: SecurityBadgeTone.success,
                  title: 'Document',
                  subtitle: record?.documentType != null
                      ? KycDocumentType.fromId(record!.documentType).label
                      : 'Government-issued ID',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Keep your information up to date. Changes to identity details may require another review.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC rejected screen.
class KycRejectedScreen extends StatelessWidget {
  const KycRejectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final reason = vm.kycRecord?.rejectionReason ??
        'Your document could not be verified. Please upload a clearer photo.';

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.error_outline_rounded,
              title: 'Update your document',
              subtitle: 'Some details need your attention.',
              statusLabel: 'Action needed',
              statusTone: XfxBadgeTone.error,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: Icons.report_problem_outlined,
              tone: SecurityBadgeTone.error,
              title: 'Document needs replacement',
              body: reason,
            ),
            const SizedBox(height: AppSpacing.md),
            const SecurityInfoCard(
              icon: Icons.tips_and_updates_outlined,
              tone: SecurityBadgeTone.warning,
              title: 'What to do next',
              body: 'Upload a clear photo showing the whole document.',
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your previous submission remains in the verification history.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Resubmit documents',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const KycResubmissionScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC resubmission screen.
class KycResubmissionScreen extends StatelessWidget {
  const KycResubmissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;
    final docType = vm.selectedDocumentType;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.upload_file_outlined,
              title: 'Resubmit your document',
              subtitle: 'Replace the image identified in your review.',
              statusLabel: 'Action needed',
              statusTone: XfxBadgeTone.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (vm.kycRecord?.rejectionReason != null) ...[
              XfxBanner(
                message: 'Review reason: ${vm.kycRecord!.rejectionReason!}',
                variant: XfxBannerVariant.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            XfxButton(
              label: 'Upload replacement (${docType.label})',
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const DocumentUploadScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// KYC upload error screen.
class KycUploadErrorScreen extends StatelessWidget {
  const KycUploadErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.cloud_off_outlined,
              title: 'Couldn\'t upload document',
              subtitle: 'Check the file and try again.',
              statusLabel: 'Upload failed',
              statusTone: XfxBadgeTone.error,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: Icons.error_outline_rounded,
              tone: SecurityBadgeTone.error,
              title: 'Upload failed',
              body: vm.actionError?.message ??
                  'The file could not be processed. Use a supported image within the configured size limit.',
            ),
            const SizedBox(height: AppSpacing.md),
            const SecurityInfoCard(
              icon: Icons.bookmark_added_outlined,
              tone: SecurityBadgeTone.primary,
              title: 'Your details are saved',
              body: 'You can retry without restarting verification.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Try upload again',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
