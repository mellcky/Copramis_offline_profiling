import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';

class RegistrationStepProgress extends StatelessWidget {
  const RegistrationStepProgress({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Column(
      children: [
        Text(
          'Step ${current + 1} of 4',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class RegistrationStepBody extends StatelessWidget {
  const RegistrationStepBody({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.titleAlignment = TextAlign.center,
    this.titleFontSize = 24,
  });
  final String title;
  final String subtitle;
  final Widget child;
  final TextAlign titleAlignment;
  final double titleFontSize;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    child: CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate.fixed([
              Text(
                title,
                textAlign: titleAlignment,
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: titleAlignment,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 24),
              child,
            ]),
          ),
        ),
      ],
    ),
  );
}

class RegistrationNavigationBar extends StatelessWidget {
  const RegistrationNavigationBar({
    super.key,
    required this.step,
    required this.busy,
    required this.onSaveDraft,
    required this.onContinue,
    this.continueEnabled = true,
    this.continueHint,
  });
  final int step;
  final bool busy;
  final VoidCallback onSaveDraft;
  final VoidCallback onContinue;
  final bool continueEnabled;
  final String? continueHint;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (continueHint != null) ...[
            Text(
              continueHint!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: SharedButton(
                  onPressed: busy ? null : onSaveDraft,
                  label: const Text('Save as draft'),
                  type: ButtonType.outlined,
                  borderColor: Colors.grey,
                  height: 52,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SharedButton(
                  onPressed: busy || !continueEnabled ? null : onContinue,
                  isLoading: busy,
                  label: Text(step == 3 ? 'Submit Application' : 'Continue'),
                  height: 52,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class RegistrationHelperText extends StatelessWidget {
  const RegistrationHelperText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        color: AppTheme.textSecondary,
        height: 1.35,
      ),
    ),
  );
}

class BinaryRegistrationChoice extends StatelessWidget {
  const BinaryRegistrationChoice({
    super.key,
    required this.value,
    required this.yes,
    required this.no,
    required this.onChanged,
  });
  final bool value;
  final String yes;
  final String no;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primary.withValues(alpha: .05),
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primary.withValues(alpha: .2)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: value,
                onChanged: (selected) => onChanged(selected ?? false),
                activeColor: AppColors.primary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      yes,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      no,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
