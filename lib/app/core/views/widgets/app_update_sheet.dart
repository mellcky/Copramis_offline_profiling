import 'package:copramis_tool/app/core/services/remote_config/app_update_config.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateSheet extends StatelessWidget {
  const AppUpdateSheet({super.key, required this.config});

  final AppUpdateConfig config;

  Future<void> _openStore() async {
    final uri = Uri.tryParse(config.playStoreUrl);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          'assets/svg/action_wallet_appupdate.svg',
          width: 150,
          height: 100,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 16),
        Text(
          config.updateTitle,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          config.updateMessage,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade700, height: 1.45),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: SharedButton(
                onPressed: () => Navigator.pop(context),
                label: const Text('Later'),
                type: ButtonType.outlined,
                color: AppColors.primary,
                borderColor: AppColors.border,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SharedButton(
                onPressed: _openStore,
                label: const Text('Update now'),
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
