import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DeviceSecurityIssue {
  developerOptions,
  usbDebugging,
  simulator,
  compromisedDevice,
  developmentBuild,
  checkUnavailable,
}

@immutable
class DeviceSecurityAssessment {
  const DeviceSecurityAssessment({
    required this.isSupportedPlatform,
    required this.enforcementEnabled,
    required this.issues,
  });

  factory DeviceSecurityAssessment.notApplicable() {
    return const DeviceSecurityAssessment(
      isSupportedPlatform: false,
      enforcementEnabled: false,
      issues: [],
    );
  }

  factory DeviceSecurityAssessment.unavailable({
    required bool enforcementEnabled,
  }) {
    return DeviceSecurityAssessment(
      isSupportedPlatform: true,
      enforcementEnabled: enforcementEnabled,
      issues: const [DeviceSecurityIssue.checkUnavailable],
    );
  }

  factory DeviceSecurityAssessment.fromPlatformResult(
    Map<Object?, Object?> values, {
    required bool enforcementEnabled,
  }) {
    final issueCodes = values['issues'];
    if (issueCodes is! List) {
      throw const FormatException('Missing device-security issues list');
    }

    return DeviceSecurityAssessment(
      isSupportedPlatform: true,
      enforcementEnabled: enforcementEnabled,
      issues: List.unmodifiable(issueCodes.map(_issueFromCode)),
    );
  }

  final bool isSupportedPlatform;
  final bool enforcementEnabled;
  final List<DeviceSecurityIssue> issues;

  bool get isBlocked =>
      isSupportedPlatform && enforcementEnabled && issues.isNotEmpty;

  bool get canOpenSecuritySettings =>
      issues.contains(DeviceSecurityIssue.developerOptions) ||
      issues.contains(DeviceSecurityIssue.usbDebugging);

  static DeviceSecurityIssue _issueFromCode(Object? code) {
    return switch (code) {
      'developerOptions' => DeviceSecurityIssue.developerOptions,
      'usbDebugging' => DeviceSecurityIssue.usbDebugging,
      'simulator' => DeviceSecurityIssue.simulator,
      'compromisedDevice' => DeviceSecurityIssue.compromisedDevice,
      'developmentBuild' => DeviceSecurityIssue.developmentBuild,
      'checkUnavailable' => DeviceSecurityIssue.checkUnavailable,
      _ => throw FormatException('Unknown device-security issue: $code'),
    };
  }
}

abstract interface class DeviceSecurityChecker {
  bool get enforcementEnabled;

  Future<DeviceSecurityAssessment> assess();

  Future<bool> openSecuritySettings();
}

class DeviceSecurityService implements DeviceSecurityChecker {
  DeviceSecurityService({
    this._channel = const MethodChannel(_channelName),
    TargetPlatform? platform,
    bool? enforcementEnabled,
  }) : _platform = platform ?? defaultTargetPlatform,
       _enforcementEnabled =
           enforcementEnabled ??
           (kReleaseMode || _forceDeviceSecurityForTesting);

  static const _channelName = 'tz.go.copramis_offline/device_security';
  static const _forceDeviceSecurityForTesting = bool.fromEnvironment(
    'COPRAMIS_ENFORCE_DEVICE_SECURITY',
  );

  final MethodChannel _channel;
  final TargetPlatform _platform;
  final bool _enforcementEnabled;

  bool get _isSupportedPlatform =>
      _platform == TargetPlatform.android || _platform == TargetPlatform.iOS;

  @override
  bool get enforcementEnabled => _isSupportedPlatform && _enforcementEnabled;

  @override
  Future<DeviceSecurityAssessment> assess() async {
    if (!_isSupportedPlatform) return DeviceSecurityAssessment.notApplicable();

    try {
      final values = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getSecurityStatus',
      );
      if (values == null) {
        return DeviceSecurityAssessment.unavailable(
          enforcementEnabled: enforcementEnabled,
        );
      }

      return DeviceSecurityAssessment.fromPlatformResult(
        values,
        enforcementEnabled: enforcementEnabled,
      );
    } on PlatformException catch (error) {
      debugPrint(
        '[DeviceSecurity] Native security check failed: ${error.code}',
      );
      return DeviceSecurityAssessment.unavailable(
        enforcementEnabled: enforcementEnabled,
      );
    } on MissingPluginException {
      debugPrint('[DeviceSecurity] Native security bridge is unavailable');
      return DeviceSecurityAssessment.unavailable(
        enforcementEnabled: enforcementEnabled,
      );
    } on Object catch (error) {
      debugPrint('[DeviceSecurity] Unexpected security check error: $error');
      return DeviceSecurityAssessment.unavailable(
        enforcementEnabled: enforcementEnabled,
      );
    }
  }

  @override
  Future<bool> openSecuritySettings() async {
    if (_platform != TargetPlatform.android) return false;

    try {
      return await _channel.invokeMethod<bool>('openSecuritySettings') ?? false;
    } on PlatformException catch (error) {
      debugPrint(
        '[DeviceSecurity] Could not open security settings: ${error.code}',
      );
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final deviceSecurityServiceProvider = Provider<DeviceSecurityChecker>((ref) {
  return DeviceSecurityService();
});

class DeviceSecurityStartupNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void completeSplash() => state = true;
}

final deviceSecurityStartupProvider =
    NotifierProvider<DeviceSecurityStartupNotifier, bool>(
      DeviceSecurityStartupNotifier.new,
    );
