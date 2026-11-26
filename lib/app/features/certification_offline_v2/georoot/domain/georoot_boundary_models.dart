import 'package:copramis_tool/app/features/grower_registration/views/widgets/farm_boundary_card.dart';

class GeoRootBoundaryValidation {
  const GeoRootBoundaryValidation({
    required this.isValid,
    this.issues = const [],
    this.checkedByEditor = false,
  });

  final bool isValid;
  final List<String> issues;
  final bool checkedByEditor;

  factory GeoRootBoundaryValidation.fromJson(
    Object? value, {
    bool checkedByEditor = false,
  }) {
    final json = value is Map ? value : const <String, Object?>{};
    final issues = json['issues'] is List
        ? (json['issues'] as List).whereType<String>().toList(growable: false)
        : const <String>[];
    return GeoRootBoundaryValidation(
      isValid: json['valid'] == true,
      issues: issues,
      checkedByEditor: checkedByEditor,
    );
  }
}

class GeoRootBoundaryCaptureResult {
  const GeoRootBoundaryCaptureResult({
    required this.points,
    required this.validation,
  });

  final List<BoundaryPoint> points;
  final GeoRootBoundaryValidation validation;
}
