import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Connectivity status enum
enum InternetStatus {
  connected,
  disconnected,
  reconnecting,
  pausedAfterConnected,
  pausedAfterDisconnected,
}

/// Options describing a host to check using a low-level TCP dial.
class InternetCheckOption {
  const InternetCheckOption({
    required this.host,
    this.port = 53,
    this.timeout = const Duration(seconds: 3),
  });

  final String host;
  final int port;
  final Duration timeout;
}

/// A hybrid connectivity checker that combines:
/// 1. Event-driven network change detection (instant, zero battery drain)
/// 2. TCP verification to confirm actual internet access
/// 3. Retry logic with reconnecting state
class InternetConnectionChecker {
  InternetConnectionChecker.createInstance({
    required this._checkInterval,
    required List<InternetCheckOption> options,
    this.retryDelay = const Duration(seconds: 2),
    this.maxRetries = 1,
  }) : _internetCheckOptions = options {
    _statusStreamController.onListen = _startListening;
    _statusStreamController.onCancel = _stopListening;
  }

  Stream<InternetStatus> get onStatusChange => _statusStreamController.stream;

  final Duration _checkInterval;
  final List<InternetCheckOption> _internetCheckOptions;
  final Duration retryDelay;
  final int maxRetries;

  InternetStatus? _lastStatus;
  Timer? _fallbackTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  final _statusStreamController = StreamController<InternetStatus>.broadcast();
  final _connectivity = Connectivity();

  /// Triggers an immediate connectivity check
  Future<void> checkNow() async {
    await _verifyAndEmitStatus();
  }

  void _startListening() {
    debugPrint('[Internet] Starting hybrid listener (event-driven + fallback)');

    try {
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _onNetworkChanged,
        onError: (error) {
          debugPrint('[Internet] Connectivity stream error: $error');
          _handleStreamError(error);
        },
      );
    } catch (e) {
      debugPrint('[Internet] Could not listen to connectivity events: $e');
      _handleStreamError(e);
    }

    _verifyAndEmitStatus();
    _startFallbackTimer();
  }

  void _handleStreamError(dynamic error) {
    debugPrint('[Internet] Handling stream error: $error');
    _statusStreamController.addError(error);
    _startFallbackTimer();
  }

  void _stopListening() {
    debugPrint('[Internet] Stopping listener');
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _lastStatus = null;
  }

  void _onNetworkChanged(List<ConnectivityResult> results) {
    debugPrint('[Internet] Network changed: $results');

    final hasNetwork =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);

    if (hasNetwork) {
      _verifyAndEmitStatus();
    } else {
      _emitStatus(InternetStatus.disconnected);
    }
  }

  Future<void> _verifyAndEmitStatus({int retryCount = 0}) async {
    final hasInternet = await _hasInternetAccess();

    if (hasInternet) {
      _emitStatus(InternetStatus.connected);
    } else if (retryCount < maxRetries) {
      debugPrint(
        '[Internet] Check failed, retrying in ${retryDelay.inSeconds}s '
        '(attempt ${retryCount + 1}/$maxRetries)',
      );
      _emitStatus(InternetStatus.reconnecting);

      await Future.delayed(retryDelay);
      await _verifyAndEmitStatus(retryCount: retryCount + 1);
      return;
    } else {
      debugPrint('[Internet] All retries exhausted, marking as disconnected');
      _emitStatus(InternetStatus.disconnected);
    }

    _startFallbackTimer();
  }

  void _emitStatus(InternetStatus status) {
    if (_lastStatus != status) {
      debugPrint('[Internet] Status changed: $status');
      _statusStreamController.add(status);
      _lastStatus = status;
    }
  }

  void _startFallbackTimer() {
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(_checkInterval, _verifyAndEmitStatus);
  }

  Future<bool> _hasInternetAccess() async {
    final results = await Future.wait(
      _internetCheckOptions.map((option) => _dialHost(option)),
    );
    return results.any((success) => success);
  }

  Future<bool> _dialHost(InternetCheckOption option) async {
    final host = _extractHost(option.host);
    debugPrint(
      '[Internet] dial start: $host:${option.port} (timeout ${option.timeout.inSeconds}s)',
    );
    try {
      final socket = await Socket.connect(
        host,
        option.port,
        timeout: option.timeout,
      );
      await socket.close();
      debugPrint('[Internet] dial success: $host:${option.port}');
      return true;
    } catch (error) {
      debugPrint('[Internet] dial failed: $host:${option.port} - $error');
      return false;
    }
  }

  String _extractHost(String input) {
    final uri = Uri.tryParse(input);
    if (uri == null || uri.host.isEmpty) {
      return input;
    }
    return uri.host;
  }
}
