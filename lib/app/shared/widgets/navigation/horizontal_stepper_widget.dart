import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/state/stepper_state.dart';
import '../../../core/themes/app_colors.dart';

/// Reusable horizontal stepper widget with modern design
class HorizontalStepperWidget extends ConsumerWidget {
  const HorizontalStepperWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepperState = ref.watch(stepperProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (int i = 0; i < stepperState.steps.length; i++) ...[
            Flexible(
              child: _StepItem(
                step: stepperState.steps[i],
                isCompleted: stepperState.isStepCompleted(i + 1),
                isActive: stepperState.isCurrentStep(i + 1),
                isUpcoming: stepperState.isUpcomingStep(i + 1),
              ),
            ),
            if (i < stepperState.steps.length - 1)
              _StepConnector(
                isCompleted: stepperState.isStepCompleted(i + 1),
                isActive: stepperState.isCurrentStep(i + 1),
              ),
          ],
        ],
      ),
    );
  }
}

/// Individual step item widget
class _StepItem extends StatelessWidget {
  final StepData step;
  final bool isCompleted;
  final bool isActive;
  final bool isUpcoming;

  const _StepItem({
    required this.step,
    required this.isCompleted,
    required this.isActive,
    required this.isUpcoming,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          height: 32,
          child: _StepCircle(
            stepNumber: step.stepNumber,
            isCompleted: isCompleted,
            isActive: isActive,
            isUpcoming: isUpcoming,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 28,
          child: Center(
            child: Text(
              step.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive || isCompleted
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: isUpcoming
                    ? Colors.grey.shade500
                    : isActive || isCompleted
                    ? Colors.grey.shade800
                    : Colors.grey.shade600,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.visible,
            ),
          ),
        ),
      ],
    );
  }
}

/// Step circle indicator
class _StepCircle extends StatelessWidget {
  final int stepNumber;
  final bool isCompleted;
  final bool isActive;
  final bool isUpcoming;

  const _StepCircle({
    required this.stepNumber,
    required this.isCompleted,
    required this.isActive,
    required this.isUpcoming,
  });

  Color _getBackgroundColor() {
    if (isCompleted) return AppColors.secondary; // Green for completed
    if (isActive) return AppColors.primary; // Primary brown/gold for active
    return Colors.grey.shade300; // Grey for upcoming
  }

  Color _getTextColor() {
    if (isCompleted || isActive) return Colors.white;
    return Colors.grey.shade600;
  }

  @override
  Widget build(BuildContext context) {
    // For completed steps, show double circle with checkmark
    if (isCompleted) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.secondary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              size: 12,
              color: AppColors.secondary,
            ),
          ),
        ),
      );
    }

    // For active and upcoming steps, show single circle with number
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        shape: BoxShape.circle,
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: _getBackgroundColor().withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          stepNumber.toString(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _getTextColor(),
          ),
        ),
      ),
    );
  }
}

/// Connector line between steps
class _StepConnector extends StatelessWidget {
  final bool isCompleted;
  final bool isActive;

  const _StepConnector({required this.isCompleted, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 30, left: 4, right: 4),
        decoration: BoxDecoration(
          color: isCompleted ? AppColors.secondary : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
