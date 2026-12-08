import 'package:copramis_tool/app/core/services/device_security/device_security_service.dart';
import 'package:copramis_tool/app/shared/widgets/buttons/shared_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

class DeviceSecurityGate extends ConsumerStatefulWidget {
  const DeviceSecurityGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DeviceSecurityGate> createState() => _DeviceSecurityGateState();
}

class _DeviceSecurityGateState extends ConsumerState<DeviceSecurityGate>
    with WidgetsBindingObserver {
  DeviceSecurityAssessment? _assessment;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkDevice());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkDevice();
  }

  Future<void> _checkDevice() async {
    final service = ref.read(deviceSecurityServiceProvider);
    if (!service.enforcementEnabled || _isChecking) return;

    setState(() => _isChecking = true);
    final assessment = await service.assess();
    if (!mounted) return;

    setState(() {
      _assessment = assessment;
      _isChecking = false;
    });
  }

  Future<void> _openSecuritySettings() async {
    await ref.read(deviceSecurityServiceProvider).openSecuritySettings();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(deviceSecurityServiceProvider);
    if (!service.enforcementEnabled ||
        !ref.watch(deviceSecurityStartupProvider)) {
      return widget.child;
    }

    final assessment = _assessment;
    if (assessment == null || !assessment.isBlocked) return widget.child;

    return DeviceSecurityBlockedPage(
      assessment: assessment,
      isChecking: _isChecking,
      onCheckAgain: _checkDevice,
      onOpenSecuritySettings: assessment.canOpenSecuritySettings
          ? _openSecuritySettings
          : null,
    );
  }
}

class DeviceSecurityBlockedPage extends StatelessWidget {
  const DeviceSecurityBlockedPage({
    required this.assessment,
    required this.isChecking,
    required this.onCheckAgain,
    this.onOpenSecuritySettings,
    super.key,
  });

  final DeviceSecurityAssessment assessment;
  final bool isChecking;
  final VoidCallback onCheckAgain;
  final VoidCallback? onOpenSecuritySettings;

  static const _supportNumber = '0800117777';

  Future<void> _callSupport(BuildContext context) async {
    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: _supportNumber),
        mode: LaunchMode.externalApplication,
      );
      if (launched || !context.mounted) return;
    } on Object {
      if (!context.mounted) return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to start the call. Dial 0800 117 777.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final issues = assessment.issues;
    final issue = issues.contains(DeviceSecurityIssue.developerOptions)
        ? DeviceSecurityIssue.developerOptions
        : issues.first;
    final copy = switch (issue) {
      DeviceSecurityIssue.developerOptions => (
        title: 'Developer options detected',
        message: issues.contains(DeviceSecurityIssue.usbDebugging)
            ? 'Turn off Developer options and USB debugging in your phone '
                  'settings to continue.'
            : 'Turn off Developer options in your phone settings to continue.',
      ),
      DeviceSecurityIssue.usbDebugging => (
        title: 'USB debugging detected',
        message: 'Turn off USB debugging in your phone settings to continue.',
      ),
      DeviceSecurityIssue.simulator => (
        title: 'Simulator detected',
        message: 'Use a physical phone or tablet to continue.',
      ),
      DeviceSecurityIssue.compromisedDevice => (
        title: 'Modified device detected',
        message: 'Use a device with its original software to continue.',
      ),
      DeviceSecurityIssue.developmentBuild => (
        title: 'Development build detected',
        message: 'Install the official COPRA MIS app to continue.',
      ),
      DeviceSecurityIssue.checkUnavailable => (
        title: 'Unable to verify this device',
        message: 'Restart the app and try again.',
      ),
    };
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  image: true,
                  label: 'Device security warning',
                  child: SvgPicture.asset(
                    'assets/svg/wallet_icon_wallet_noaccess.svg',
                    width: 164,
                    height: 164,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.16,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  copy.message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Divider(height: 32, color: Colors.grey.shade300),
                const SizedBox(height: 40),
                Row(
                  children: [
                    if (onOpenSecuritySettings != null) ...[
                      Expanded(
                        child: SharedButton(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          onPressed: onOpenSecuritySettings,
                          label: const Text('Open settings'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: SharedButton(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: isChecking ? null : onCheckAgain,
                        type: ButtonType.outlined,
                        borderColor: primaryColor,
                        color: primaryColor,
                        label: Text(isChecking ? 'Checking...' : 'Check again'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Need assistance?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _callSupport(context),
                  style: TextButton.styleFrom(foregroundColor: primaryColor),
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text('Call us toll-free 0800 117 777'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
