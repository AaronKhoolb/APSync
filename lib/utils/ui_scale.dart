import 'package:flutter/widgets.dart';

class UiScale {
  UiScale._();

  static const double _referenceWidth = 500;

  static double of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return (width / _referenceWidth).clamp(0.65, 1.25);
  }

  static double withText(BuildContext context) {
    final screenScale = of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return (screenScale * (0.7 + 0.3 * textScale)).clamp(0.78, 1.4);
  }
}
