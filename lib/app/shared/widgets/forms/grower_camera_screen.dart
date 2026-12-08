/// Grower Camera Screen
/// Full-screen, passport-style custom camera for capturing a grower/farmer photo.
/// Returns a [FileUploadResult] with the image converted to base64.
library;

import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:copramis_tool/app/core/services/file/file_upload_service.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Main Camera Screen
// ─────────────────────────────────────────────────────────────────────────────

class GrowerCameraScreen extends StatefulWidget {
  const GrowerCameraScreen({super.key});

  @override
  State<GrowerCameraScreen> createState() => _GrowerCameraScreenState();
}

class _GrowerCameraScreenState extends State<GrowerCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Full-screen immersive mode for a polished look
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _initCameras();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      c.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _startController(c.description);
    }
  }

  Future<void> _initCameras() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _errorMessage = 'No camera found on this device.';
          });
        }
        return;
      }
      // Prefer back camera for passport-style photo
      final backIdx = cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      await _startController(cameras[backIdx >= 0 ? backIdx : 0]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Failed to access camera: $e';
        });
      }
    }
  }

  Future<void> _startController(CameraDescription camera) async {
    final prev = _controller;
    _controller = null;
    if (mounted) setState(() => _isInitializing = true);
    await prev?.dispose();
    if (!mounted) return;

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _controller = controller;

    try {
      await controller.initialize();
      if (mounted) setState(() => _isInitializing = false);
    } on CameraException catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = e.code == 'CameraAccessDenied'
              ? 'Camera permission denied.\nPlease enable camera access in device settings.'
              : 'Camera error: ${e.description}';
        });
      }
    }
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null ||
        !c.value.isInitialized ||
        _isCapturing ||
        _isInitializing) {
      return;
    }
    setState(() => _isCapturing = true);
    try {
      final xfile = await c.takePicture();
      final file = File(xfile.path);

      // Try post-capture JPEG compression; fall back to raw bytes on any error.
      Uint8List bytes;
      try {
        final compressed = await FlutterImageCompress.compressWithFile(
          file.absolute.path,
          minWidth: 1200,
          minHeight: 1200,
          quality: 85,
          format: CompressFormat.jpeg,
        );
        bytes = compressed ?? await file.readAsBytes();
      } catch (_) {
        bytes = await file.readAsBytes();
      }

      final result = FileUploadResult(
        file: file,
        fileName: xfile.name,
        base64String: base64Encode(bytes),
        mimeType: 'image/jpeg',
        fileSize: bytes.lengthInBytes,
      );
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Capture failed: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraReady =
        _controller != null &&
        _controller!.value.isInitialized &&
        !_isInitializing;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Camera preview ──
            if (cameraReady)
              _buildPreview()
            else if (_errorMessage != null)
              _buildErrorView()
            else
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Starting camera…',
                      style: TextStyle(color: Colors.white60, fontSize: 14),
                    ),
                  ],
                ),
              ),

            // ── Passport overlay (only when ready) ──
            if (cameraReady) const _PassportFrameOverlay(),

            // ── Top bar ──
            _buildTopBar(),

            // ── Bottom shutter controls (only when ready) ──
            if (cameraReady) _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    final previewSize = _controller!.value.previewSize!;
    // previewSize is landscape (width > height).
    // Swap to get the portrait display dimensions and use FittedBox.cover
    // to fill the full screen without black bars.
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewSize.height,
          height: previewSize.width,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white30,
              size: 72,
            ),
            const SizedBox(height: 20),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _CircleIconButton(
            icon: Icons.close_rounded,
            onTap: () => Navigator.pop(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 48),
          child: _ShutterButton(isCapturing: _isCapturing, onTap: _capture),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Passport Frame Overlay
// ─────────────────────────────────────────────────────────────────────────────

class _PassportFrameOverlay extends StatelessWidget {
  const _PassportFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Portrait frame: 85% of screen width, 3:4 passport aspect ratio
        final frameW = w * 1;
        final frameH = frameW * 4 / 3;
        final frameL = (w - frameW) / 2;
        // Slightly above vertical centre to allow headroom
        final frameT = (h - frameH) / 2 - 20;

        final frameRect = Rect.fromLTWH(frameL, frameT, frameW, frameH);

        return Stack(
          children: [
            // Dark overlay + corner brackets
            CustomPaint(size: Size(w, h), painter: _OverlayPainter(frameRect)),

            // "GROWER PHOTO" label above frame
            Positioned(
              top: frameT - 38,
              left: 0,
              right: 0,
              child: const Text(
                'GROWER PHOTO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                ),
              ),
            ),

            // Instruction text below frame
            Positioned(
              top: frameT + frameH + 18,
              left: 32,
              right: 32,
              child: const Text(
                'Position face within the frame\nLook straight at the camera',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Rect frameRect;

  static const double _radius = 10;
  static const double _cornerLen = 30;
  static const double _cornerStroke = 3.0;

  _OverlayPainter(this.frameRect);

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
      frameRect,
      const Radius.circular(_radius),
    );

    // ── Semi-transparent overlay with transparent cutout ──
    canvas.drawPath(
      Path()
        ..addRect(Offset.zero & size)
        ..addRRect(rr)
        ..fillType = PathFillType.evenOdd,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );

    // ── Subtle gold glow border around frame edge ──
    canvas.drawRRect(
      rr,
      Paint()
        ..color = AppTheme.primary.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // ── Bold corner bracket markers ──
    final p = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = _cornerStroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final l = frameRect.left;
    final t = frameRect.top;
    final r = frameRect.right;
    final b = frameRect.bottom;
    const cr = _radius;
    const cl = _cornerLen;

    // Top-left
    canvas.drawLine(Offset(l + cr, t), Offset(l + cl, t), p);
    canvas.drawLine(Offset(l, t + cr), Offset(l, t + cl), p);
    // Top-right
    canvas.drawLine(Offset(r - cr, t), Offset(r - cl, t), p);
    canvas.drawLine(Offset(r, t + cr), Offset(r, t + cl), p);
    // Bottom-left
    canvas.drawLine(Offset(l + cr, b), Offset(l + cl, b), p);
    canvas.drawLine(Offset(l, b - cr), Offset(l, b - cl), p);
    // Bottom-right
    canvas.drawLine(Offset(r - cr, b), Offset(r - cl, b), p);
    canvas.drawLine(Offset(r, b - cr), Offset(r, b - cl), p);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) =>
      old.frameRect != frameRect;
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable Controls
// ─────────────────────────────────────────────────────────────────────────────

class _ShutterButton extends StatelessWidget {
  final bool isCapturing;
  final VoidCallback onTap;

  const _ShutterButton({required this.isCapturing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isCapturing ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isCapturing ? AppTheme.primary : Colors.white,
            width: 3.5,
          ),
        ),
        padding: const EdgeInsets.all(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isCapturing ? AppTheme.primary : Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.black45,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
