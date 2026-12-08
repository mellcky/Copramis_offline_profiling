import 'package:copramis_tool/app/core/services/remote_config/app_update_config.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateBlockedPage extends StatelessWidget {
  const AppUpdateBlockedPage({super.key, required this.config});

  final AppUpdateConfig config;

  Future<void> _openStore() async {
    final uri = Uri.tryParse(config.playStoreUrl);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final maintenance = config.isInMaintenance;
    final title = maintenance ? config.maintenanceTitle : config.updateTitle;
    final message = maintenance
        ? config.maintenanceMessage
        : config.updateMessage;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      maintenance
                          ? 'assets/svg/action_feed_maintenance.svg'
                          : 'assets/svg/action_wallet_appupdate.svg',
                      width: maintenance ? 220 : 150,
                      height: maintenance ? 120 : 100,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: maintenance ? 48 : 32),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: const Color(0xFF172018),
                            fontWeight: FontWeight.w500,
                            height: 1.12,
                          ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF66706A),
                        height: 1.45,
                      ),
                    ),
                    if (!maintenance) ...[
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: SharedButton(
                          onPressed: _openStore,
                          label: const Text('Update now'),
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
