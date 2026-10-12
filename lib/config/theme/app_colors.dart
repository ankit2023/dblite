import 'package:flutter/material.dart';

abstract final class AppColors {
  // Standard UI tokens
  static const white = Colors.white;
  static const black = Colors.black;
  static const green = Colors.green;
  static const indigoAccent = Colors.indigoAccent;
  static const grey = Colors.grey;
  static const white70 = Colors.white70;
  static const white12 = Colors.white12;
  static const white60 = Colors.white60;
  static const black12 = Colors.black12;
  static const black54 = Colors.black54;
  static const black87 = Colors.black87;

  // Modern Dark Surface Tokens
  static const darkBackground = Color(0xFF0B0F19);
  static const darkSurface = Color(0xFF111827);
  static const darkSurfaceContainer = Color(0xFF1E293B);
  static const darkBorder = Color(0xFF334155);

  // Modern Light Surface Tokens
  static const lightBackground = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceContainer = Color(0xFFF1F5F9);
  static const lightBorder = Color(0xFFE2E8F0);

  // Curated modern accent colors
  static const List<Color> primaryColors = [
    Color(0xFF6366F1), // Indigo Electric (Default)
    Color(0xFF06B6D4), // Cyber Cyan
    Color(0xFF10B981), // Emerald Aurora
    Color(0xFF8B5CF6), // Royal Violet
    Color(0xFFF43F5E), // Sunset Crimson
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFFF59E0B), // Amber Glow
    Color(0xFF14B8A6), // Deep Teal
    Color(0xFFEC4899), // Neon Pink
    Color(0xFF64748B), // Slate Studio
  ];
}
