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

    if (vm.isLoadingKyc && vm.kycRecord == null) {
      return const XfxScaffold(
        appBar: XfxAppBar(showBrandTitle: true),
        body: XfxStateView(
          kind: XfxStateKind.loading,
          message: 'Checking verification status...',
        ),
      );
    }

    if (vm.kycError != null && vm.kycRecord == null) {
      return XfxScaffold(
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Verify your identity', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Complete verification to meet account requirements.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your information is protected',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Documents are used for identity and compliance checks.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const XfxNavRow(
              title: '1. Confirm personal information',
              subtitle: 'Use the details on your identity document',
            ),
            const XfxNavRow(
              title: '2. Upload a valid document',
              subtitle: 'Clear, complete and unexpired',
            ),
            const XfxNavRow(
              title: '3. Review and submit',
              subtitle: 'The team will verify your information',
              showDivider: false,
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Confirm your details', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Enter your legal information as shown on your document.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxTextField(
                label: 'Legal first name',
                controller: _firstNameCtrl,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Legal first name'),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'Legal last name',
                controller: _lastNameCtrl,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Legal last name'),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'Date of birth',
                hint: 'DD MMM YYYY',
                controller: _dobCtrl,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Date of birth'),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'Nationality',
                controller: _nationalityCtrl,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Nationality'),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose identity document', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Use a valid, government-issued document accepted by the platform.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < KycDocumentType.values.length; i++)
              XfxNavRow(
                title: KycDocumentType.values[i].label,
                subtitle: KycDocumentType.values[i].subtitle,
                showDivider: i < KycDocumentType.values.length - 1,
                trailing: selected == KycDocumentType.values[i]
                    ? Icon(
                        Icons.check_circle_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      )
                    : null,
                onTap: () => vm.selectKycDocumentType(KycDocumentType.values[i]),
              ),
            const SizedBox(height: AppSpacing.lg),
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
    final docType = vm.selectedDocumentType;
    final canProceed = vm.frontFilePath != null &&
        (!docType.requiresBack || vm.backFilePath != null);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upload your document', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Make sure all details are clear and the full document is visible.',
              style: typography.bodyMuted,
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
            XfxNavRow(
              title: vm.frontFilePath == null
                  ? 'Upload document'
                  : 'Replace document',
              subtitle: 'Take a photo or choose from device',
              showDivider: false,
              onTap: () => _pickSourceSheet(
                context,
                vm,
                KycDocumentSide.front,
              ),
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

    return XfxCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  fileName != null
                      ? '$fileName${sizeLabel != null ? ' · $sizeLabel' : ''} · Ready'
                      : 'Tap to take a photo or choose from device',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          Icon(
            fileName != null ? Icons.check_circle_rounded : Icons.upload_rounded,
            size: AppSpacing.iconMd,
            color: fileName != null ? colors.success : colors.textSecondary,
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Review your submission', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Check your details and uploads before sending.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Full legal name',
              subtitle: '${vm.kycFirstName} ${vm.kycLastName}'.trim(),
            ),
            XfxNavRow(
              title: 'Date of birth',
              subtitle: vm.kycDateOfBirth.isEmpty ? '—' : vm.kycDateOfBirth,
            ),
            XfxNavRow(
              title: 'Document type',
              subtitle: docType.label,
            ),
            XfxNavRow(
              title: 'Files',
              subtitle: docType.requiresBack
                  ? 'Front and back · $fileCount documents'
                  : '$fileCount document',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            CheckboxListTile(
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
    final typography = context.typography;
    final record = vm.kycRecord;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Verification in progress', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your documents have been submitted for review.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pending review', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'We\'ll notify you when verification is complete or more information is needed.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (record?.documentType != null)
              XfxNavRow(
                title: 'Document type',
                subtitle: KycDocumentType.fromId(record!.documentType).label,
              ),
            XfxNavRow(
              title: 'Submitted',
              subtitle: AppFormatters.formatDateTime(record?.submittedAt),
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Identity verified', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your identity checks are complete.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.success,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text('Verified', style: typography.cardTitle),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    [
                      if (fullName.isNotEmpty) fullName,
                      if (record?.reviewedAt != null)
                        'Verified ${AppFormatters.formatDate(record!.reviewedAt)}',
                    ].join(' · '),
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Document',
              subtitle: record?.documentType != null
                  ? KycDocumentType.fromId(record!.documentType).label
                  : 'Government-issued ID',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Keep your information up to date. Changes to identity details may require another review.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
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
    final reason = vm.kycRecord?.rejectionReason ??
        'Your document could not be verified. Please upload a clearer photo.';

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update your document', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Some details need your attention.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Document needs replacement',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(reason, style: typography.bodyMuted),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const XfxNavRow(
              title: 'What to do next',
              subtitle: 'Upload a clear photo showing the whole document.',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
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
    final typography = context.typography;
    final docType = vm.selectedDocumentType;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resubmit your document', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Replace the image identified in your review.',
              style: typography.bodyMuted,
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Couldn\'t upload document', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Check the file and try again.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Upload failed', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    vm.actionError?.message ??
                        'The file could not be processed. Use a supported image within the configured size limit.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const XfxNavRow(
              title: 'Your details are saved',
              subtitle: 'You can retry without restarting verification.',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Try upload again',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
