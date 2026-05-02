import 'package:flutter/material.dart';

/// Shared styles and constants to keep the UI code clean.
class AppStyles {
  AppStyles._();

  /// Semi-bold title for sections.
  static const TextStyle sectionTitle = TextStyle(
    fontWeight: FontWeight.w600,
    fontSize: 15,
  );

  /// Bordered box for permission tiles or highligts.
  static BoxDecoration outlineBox(ColorScheme scheme) => BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      );

  /// Colored container for icons.
  static BoxDecoration iconBox(Color bgColor, {double radius = 12}) =>
      BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
      );
}
