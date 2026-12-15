import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The WCAG contrast ratio between two opaque colours, from 1 (identical) to
/// 21 (black on white).
///
/// WCAG 2.2 asks for at least 4.5:1 for text (1.4.3) and 3:1 for the parts of
/// a control you need to see to use it, such as a field's border (1.4.11).
/// The theme tests use this, so the numbers in the README come from the same
/// formula that guards the palette.
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
