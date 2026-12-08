import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copramis_tool/app/core/providers/data_providers.dart';
import 'package:copramis_tool/app/shared/widgets/navigation/horizontal_stepper_widget.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';

/// AppBar for registration page with stepper
class RegistrationAppBar extends ConsumerWidget
    implements PreferredSizeWidget {
  const RegistrationAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 70);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(activeServiceProvider).value;
    final registrationTarget = service?.registrationTarget;

    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Text(
        registrationTarget == null ? 'Register' : 'Register $registrationTarget',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Column(
          children: [
            const HorizontalStepperWidget(),
            Container(height: 1, color: Colors.grey.shade200),
          ],
        ),
      ),
    );
  }
}
