import 'package:material_ui/material_ui.dart';

/// App Colors based on the COPRAMIS design system
/// Matches copramis_mobile color scheme for consistency
class AppColors {
  // Primary Brand Colors
  static const Color primary = Color(0xFFCC8900); // Brown/Gold
  static const Color primaryForeground = Color(0xFFFFFFFF);
  static const Color primaryLight = Color(0xFFD99A33);
  static const Color primaryDark = Color(0xFFA67100);

  // Secondary Brand Colors
  static const Color secondary = Color(0xFF2D7A3E); // Green
  static const Color secondaryForeground = Color(0xFFFFFFFF);
  static const Color secondaryLight = Color(0xFF66BB6A);
  static const Color secondaryDark = Color(0xFF388E3C);

  // Background Colors
  static const Color background = Color(0xFFFFFFFF);
  static const Color foreground = Color(0xFF0A0A0A);

  // Surface Colors
  static const Color card = Color(0xFFFAFAFA);
  static const Color cardForeground = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F5F5);

  // Muted Colors
  static const Color muted = Color(0xFFF5F5F5);
  static const Color mutedForeground = Color(0xFF737373);

  // Accent Colors
  static const Color accent = Color(0xFFE8F5E9);
  static const Color accentForeground = Color(0xFF1B5E20);

  // Status Colors
  static const Color destructive = Color(0xFFDC2626);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);

  // Border & Input
  static const Color border = Color(0xFFE5E5E5);
  static const Color input = Color(0xFFFFFFFF);
  static const Color ring = Color(0xFFCC8900);

  // Text Colors
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);

  // Gradient colors for background
  static LinearGradient get backgroundGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primary.withValues(alpha: 0.05),
      secondary.withValues(alpha: 0.05),
    ],
  );
}
