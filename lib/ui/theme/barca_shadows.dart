import 'package:flutter/material.dart';

/// Barca Design System - Custom Shadows
/// Sombras corporativas para elementos UI
class BarcaShadows {
  /// Shadow pequeña - Para botones y cards pequeños
  static List<BoxShadow> shadow1 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];

  /// Shadow mediana - Para cards principales
  static List<BoxShadow> shadow2 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.15),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  /// Shadow grande - Para modals y elementos elevados
  static List<BoxShadow> shadow3 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.2),
      blurRadius: 12,
      offset: const Offset(0, 6),
    ),
  ];
}
