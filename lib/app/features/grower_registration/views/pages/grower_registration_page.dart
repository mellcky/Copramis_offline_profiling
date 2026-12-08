import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:copramis_tool/app/shared/state/stepper_state.dart';
import 'package:copramis_tool/app/shared/services/location_readiness_prompt.dart';
import 'package:copramis_tool/app/shared/widgets/modals/confirmation_dialog.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/services/navigation/error_lock_guard.dart';
import 'package:copramis_tool/app/core/providers/data_providers.dart'
    as core_data;
import 'package:copramis_tool/app/features/grower_registration/providers/grower_registration_provider.dart';
import 'package:copramis_tool/app/features/grower_registration/providers/registration_data_providers.dart';
import '../widgets/registration_success_dialog.dart';
import '../widgets/registration_app_bar.dart';
import 'steps/profile_step_page.dart';
import 'steps/farm_step_page.dart';
import 'steps/details_step_page.dart';

/// Main grower registration page with stepper.
///
/// When [editRegistrationId] is non-null the existing PENDING registration is
/// loaded into the form providers and submitted as an UPDATE.
class GrowerRegistrationPage extends ConsumerStatefulWidget {
  final int? editRegistrationId;

  const GrowerRegistrationPage({super.key, this.editRegistrationId});

  @override
  ConsumerState<GrowerRegistrationPage> createState() =>
      _GrowerRegistrationPageState();
}

class _GrowerRegistrationPageState extends ConsumerState<GrowerRegistrationPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Incremented each time the user lands on the Farm step so the form resets
  int _farmFormKey = 0;
  late final AnimationController _shimmerController;
  bool _requiresFarmCapture = false;
  bool _recheckLocationOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _recheckLocationOnResume = await promptForLocationReadiness(context);
      // Force data providers to re-read from SQLite so that any changes
      // pulled via sync are picked up immediately.
      ref.invalidate(wardsProvider);
      ref.invalidate(villagesByWardProvider);
      ref.invalidate(locationByIdProvider);
      ref.invalidate(serviceFieldsProvider);
      ref.invalidate(requiredDocumentsProvider);
      ref.invalidate(core_data.wardsProvider);
      ref.invalidate(core_data.villagesByWardProvider);
      ref.invalidate(core_data.serviceFieldsProvider);
      ref.invalidate(core_data.activeServiceProvider);
      ref.invalidate(core_data.requiredDocumentsProvider);
      ref.invalidate(core_data.allVillagesProvider);
      ref.invalidate(core_data.allRequiredDocumentsProvider);
      ref.invalidate(core_data.cropsProvider);

      // For edit mode: load existing data into providers FIRST so that the
      // step pages read pre-filled values when they build.  The page already
      // shows a CircularProgressIndicator while steps.isEmpty, which covers
      // the brief async load.
      final editId = widget.editRegistrationId;
      if (editId != null) {
        await ref
            .read(registrationSubmissionNotifierProvider.notifier)
            .loadForEdit(editId);
      } else {
        // New registration — always start with a clean slate so that stale
        // data from a previous edit/registration session doesn't bleed in.
        ref
            .read(registrationSubmissionNotifierProvider.notifier)
            .resetAllFormData();
      }
      if (!mounted) return;
      final activeService = await ref.read(
        core_data.activeServiceProvider.future,
      );
      if (!mounted) return;
      setState(() {
        _requiresFarmCapture = activeService?.requiresFarmCapture ?? false;
      });
      ref
          .read(stepperProvider.notifier)
          .initializeSteps(
            _requiresFarmCapture
                ? [
                    const StepData(label: 'Profile', stepNumber: 1),
                    const StepData(label: 'Farm', stepNumber: 2),
                    const StepData(label: 'Details', stepNumber: 3),
                  ]
                : [
                    const StepData(label: 'Profile', stepNumber: 1),
                    const StepData(label: 'Details', stepNumber: 2),
                  ],
          );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_recheckLocationOnResume) return;
    _recheckLocationOnResume = false;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _recheckLocationOnResume = await promptForLocationReadiness(context);
    });
  }

  void _handleNextStep() =>
      ref.read(stepperProvider.notifier).completeCurrentStep();

  Future<void> _handleBackStep() async {
    final currentStep = ref.read(stepperProvider).currentStep;
    if (currentStep > 1) {
      // When going back from Details → Farm, reset the farm form
      if (_requiresFarmCapture && currentStep == 3) {
        setState(() => _farmFormKey++);
      }
      ref.read(stepperProvider.notifier).goToStep(currentStep - 1);
    } else {
      final shouldDiscard = await showConfirmationDialog(
        context: context,
        title: 'Discard registration?',
        message:
            'Your unsaved changes will be discarded. Are you sure you want to leave?',
        confirmLabel: 'Discard',
        icon: Icons.delete_outline_rounded,
        destructive: true,
      );
      if (!shouldDiscard || !mounted) return;
      context.pop();
    }
  }

  void _resetAndExit() {
    ref
        .read(registrationSubmissionNotifierProvider.notifier)
        .resetAllFormData();
    ref.read(stepperProvider.notifier).reset();
    Navigator.of(context).pop();
    context.pop();
  }

  void _handleSubmit(Map<String, dynamic> dynamicFields) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    // Submit registration to local database
    final success = await ref
        .read(registrationSubmissionNotifierProvider.notifier)
        .submitRegistration(
          dynamicFieldValues: dynamicFields.isNotEmpty ? dynamicFields : null,
          requiresFarmCapture: _requiresFarmCapture,
        );

    // Close loading indicator
    if (mounted) Navigator.of(context).pop();

    if (success) {
      if (widget.editRegistrationId != null) {
        // Edit mode — just go back and confirm
        ref
            .read(registrationSubmissionNotifierProvider.notifier)
            .resetAllFormData();
        ref.read(stepperProvider.notifier).reset();
        if (mounted) {
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registration updated successfully'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        // New registration — show success dialog
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) =>
                RegistrationSuccessDialog(onDone: _resetAndExit),
          );
        }
      }
    } else {
      // Show error message
      final errorMessage = ref
          .read(registrationSubmissionNotifierProvider)
          .errorMessage;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage ?? 'Failed to save registration'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Widget _buildLoadingBody() {
    final isEdit = widget.editRegistrationId != null;
    return Container(
      color: AppTheme.backgroundWhite,
      child: Column(
        children: [
          // Shimmer-style placeholder rows that mimic a form step
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerBox(height: 22, width: 160),
                  const SizedBox(height: 24),
                  _shimmerBox(height: 56),
                  const SizedBox(height: 16),
                  _shimmerBox(height: 56),
                  const SizedBox(height: 16),
                  _shimmerBox(height: 56),
                  const SizedBox(height: 24),
                  _shimmerBox(height: 22, width: 120),
                  const SizedBox(height: 16),
                  _shimmerBox(height: 56),
                  const SizedBox(height: 16),
                  _shimmerBox(height: 56),
                  const Spacer(),
                  // Centered spinner + label at the bottom
                  Center(
                    child: Column(
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isEdit ? 'Loading registration…' : 'Preparing form…',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox({double height = 56, double? width}) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (_, _) {
        return Container(
          width: width ?? double.infinity,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [
                Color(0xFFEEEEEE),
                Color(0xFFF8F8F8),
                Color(0xFFEEEEEE),
              ],
              stops: [
                (_shimmerController.value - 0.3).clamp(0.0, 1.0),
                _shimmerController.value.clamp(0.0, 1.0),
                (_shimmerController.value + 0.3).clamp(0.0, 1.0),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lockAsync = ref.watch(errorLockProvider);
    final isLocked = lockAsync.value?.isLocked ?? false;
    final errorCount = lockAsync.value?.errorCount ?? 0;

    final stepperState = ref.watch(stepperProvider);

    final steps = _requiresFarmCapture
        ? {
            1: ProfileStepPage(onContinue: _handleNextStep),
            2: FarmStepPage(
              key: ValueKey(_farmFormKey),
              onContinue: _handleNextStep,
              onBack: _handleBackStep,
            ),
            3: DetailsStepPage(
              onSubmit: _handleSubmit,
              onBack: _handleBackStep,
            ),
          }
        : {
            1: ProfileStepPage(onContinue: _handleNextStep),
            2: DetailsStepPage(
              onSubmit: _handleSubmit,
              onBack: _handleBackStep,
            ),
          };

    final Widget pageContent = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBackStep();
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundWhite,
        appBar: const RegistrationAppBar(),
        body: stepperState.steps.isEmpty
            ? _buildLoadingBody()
            : steps[stepperState.currentStep] ?? const SizedBox.shrink(),
      ),
    );

    if (!isLocked) return pageContent;

    // Interactive blur overlay when registration is locked
    return Stack(
      children: [
        // Form is visible but blurred beneath the overlay
        pageContent,
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
            child: Container(
              color: Colors.black.withValues(alpha: 0.60),
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Material(
                  elevation: 20,
                  borderRadius: BorderRadius.circular(24),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Lock icon in coloured circle
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.destructive.withValues(
                              alpha: 0.10,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.lock_rounded,
                            size: 38,
                            color: AppColors.destructive,
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Registration Locked',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '$errorCount record${errorCount == 1 ? '' : 's'} '
                          'were rejected by the server during the last sync. '
                          'Fix the errors to unlock registration.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.grey.shade600,
                            height: 1.55,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),
                        // Primary CTA — go fix errors
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => context.push(Routes.failedGrowers),
                            icon: const Icon(Icons.error_outline, size: 18),
                            label: Text(
                              'Fix $errorCount Sync Error${errorCount == 1 ? '' : 's'}',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.destructive,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Secondary — go back to dashboard
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => context.pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Go Back'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
