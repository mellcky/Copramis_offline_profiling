import 'package:copramis_tool/app/core/services/navigation/app_router.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class DashboardErrorLockBanner extends StatelessWidget {
  const DashboardErrorLockBanner({required this.errorCount, super.key});

  final int errorCount;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.push(Routes.failedGrowers),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.destructive.withValues(alpha: .25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline,
            color: AppColors.destructive,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Registration locked: $errorCount record(s) were rejected by the server. Tap to review.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.destructive,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: AppColors.destructive.withValues(alpha: .6),
            size: 18,
          ),
        ],
      ),
    ),
  );
}
