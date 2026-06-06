import 'package:flutter/material.dart';

enum SqlCategory {
  basic("Basic"),
  intermediate("Intermediate"),
  advanced("Advanced"),
  functions("Functions");

  final String label;
  const SqlCategory(this.label);
}

extension SqlCategoryExtension on SqlCategory {
  Color get badgeTextColor {
    switch (this) {
      case SqlCategory.basic:
        return Colors.green;
      case SqlCategory.intermediate:
        return Colors.orange;
      case SqlCategory.advanced:
        return Colors.red;
      case SqlCategory.functions:
        return Colors.blue;
    }
  }

  Color get badgeBgColor {
    switch (this) {
      case SqlCategory.basic:
        return Colors.green.withValues(alpha: 0.1);
      case SqlCategory.intermediate:
        return Colors.orange.withValues(alpha: 0.1);
      case SqlCategory.advanced:
        return Colors.red.withValues(alpha: 0.1);
      case SqlCategory.functions:
        return Colors.blue.withValues(alpha: 0.1);
    }
  }
}
