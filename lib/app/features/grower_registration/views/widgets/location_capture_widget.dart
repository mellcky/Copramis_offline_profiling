import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/core/themes/app_theme.dart';
import 'package:copramis_tool/app/shared/services/location_service.dart';

/// Widget for capturing GPS coordinates
class LocationCaptureWidget extends StatefulWidget {
  final Function(double latitude, double longitude) onLocationCaptured;
  final String label;

  const LocationCaptureWidget({
    super.key,
    required this.onLocationCaptured,
    this.label = 'Farm Location',
  });

  @override
  State<LocationCaptureWidget> createState() => _LocationCaptureWidgetState();
}

class _LocationCaptureWidgetState extends State<LocationCaptureWidget> {
  double? _latitude;
  double? _longitude;
  bool _isCapturing = false;

  Future<void> _captureLocation() async {
    setState(() => _isCapturing = true);

    final result = await LocationService.getCurrentLocation();

    setState(() => _isCapturing = false);

    if (!mounted) return;

    if (result.isSuccess) {
      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
      });
      widget.onLocationCaptured(result.latitude!, result.longitude!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location captured successfully'),
          backgroundColor: AppTheme.primary,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error!),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = _latitude != null && _longitude != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isCapturing ? null : _captureLocation,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _isCapturing
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primary,
                        ),
                      )
                    : const Icon(
                        Icons.my_location_outlined,
                        color: AppTheme.primary,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isCapturing
                          ? 'Capturing current coordinates…'
                          : hasLocation
                          ? '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}'
                          : 'Capture current GPS coordinates',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                hasLocation ? Icons.refresh_outlined : Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
