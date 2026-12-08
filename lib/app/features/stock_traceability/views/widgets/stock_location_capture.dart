import 'package:material_ui/material_ui.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_theme.dart';

class StockLocationCapture extends StatelessWidget {
  const StockLocationCapture({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.isCapturing,
    this.error,
    this.onRetry,
  });

  final double? latitude;
  final double? longitude;
  final bool isCapturing;
  final String? error;
  final VoidCallback? onRetry;

  bool get _hasCoordinates => latitude != null && longitude != null;
  bool get _canRetry => error != null && !isCapturing && onRetry != null;

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 74, maxWidth: 112),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isCapturing)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(_icon, color: color, size: 19),
                const SizedBox(height: 2),
                Text(
                  _status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (_canRetry) ...[
            const SizedBox(width: 2),
            IconButton(
              tooltip: 'Retry location',
              icon: const Icon(Icons.refresh_rounded, size: 18),
              color: AppColors.destructive,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }

  Color get _color {
    if (_hasCoordinates) return AppColors.success;
    if (isCapturing) return AppColors.primary;
    if (error != null) return AppColors.destructive;
    return AppTheme.textSecondary;
  }

  IconData get _icon {
    if (_hasCoordinates) return Icons.location_on_rounded;
    if (error != null) return Icons.location_off_rounded;
    return Icons.location_searching_rounded;
  }

  String get _status {
    if (isCapturing) return 'Capturing';
    if (_hasCoordinates) return 'Captured';
    if (error != null) return 'Failed';
    return 'Preparing';
  }
}
