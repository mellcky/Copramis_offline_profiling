import 'package:material_ui/material_ui.dart';
import 'package:copramis_tool/app/core/themes/app_colors.dart';
import 'package:copramis_tool/app/features/grower_registration/models/lat_lng.dart';

/// Polygon drawing canvas widget for farm boundary drawing
class PolygonDrawingCanvas extends StatelessWidget {
  final List<LatLng> boundaryPoints;
  final Function(LatLng) onPointAdded;
  final VoidCallback onClear;

  const PolygonDrawingCanvas({
    super.key,
    required this.boundaryPoints,
    required this.onPointAdded,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Drawing Area
        Container(
          height: 300,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: GestureDetector(
              onTapDown: (details) {
                final RenderBox box = context.findRenderObject() as RenderBox;
                final localPosition = box.globalToLocal(details.globalPosition);
                final normalized = LatLng(
                  localPosition.dy / 300,
                  localPosition.dx / box.size.width,
                );
                onPointAdded(normalized);
              },
              child: CustomPaint(
                size: const Size(double.infinity, 300),
                painter: PolygonPainter(points: boundaryPoints),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Points Info and Clear Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: boundaryPoints.length >= 3
                    ? AppColors.success.withValues(alpha: 0.1)
                    : AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    boundaryPoints.length >= 3
                        ? Icons.check_circle
                        : Icons.warning,
                    size: 16,
                    color: boundaryPoints.length >= 3
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${boundaryPoints.length} points',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: boundaryPoints.length >= 3
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
            if (boundaryPoints.isNotEmpty)
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear_all, size: 16),
                label: const Text('Clear All'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.destructive,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Custom painter for drawing polygon
class PolygonPainter extends CustomPainter {
  final List<LatLng> points;

  PolygonPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      _drawHelperText(canvas, size);
      return;
    }

    _drawPolygon(canvas, size);
    _drawPoints(canvas, size);
  }

  void _drawHelperText(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Tap to add boundary points',
        style: TextStyle(color: Colors.grey, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  void _drawPolygon(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (points.length >= 3) {
      final path = Path();
      path.moveTo(
        points[0].longitude * size.width,
        points[0].latitude * size.height,
      );
      for (int i = 1; i < points.length; i++) {
        path.lineTo(
          points[i].longitude * size.width,
          points[i].latitude * size.height,
        );
      }
      path.close();
      canvas.drawPath(path, paint);
      canvas.drawPath(path, strokePaint);
    } else if (points.length == 2) {
      canvas.drawLine(
        Offset(
          points[0].longitude * size.width,
          points[0].latitude * size.height,
        ),
        Offset(
          points[1].longitude * size.width,
          points[1].latitude * size.height,
        ),
        strokePaint,
      );
    }
  }

  void _drawPoints(Canvas canvas, Size size) {
    final pointPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var point in points) {
      final offset = Offset(
        point.longitude * size.width,
        point.latitude * size.height,
      );
      canvas.drawCircle(offset, 6, pointPaint);
      canvas.drawCircle(offset, 6, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PolygonPainter oldDelegate) =>
      oldDelegate.points != points;
}
