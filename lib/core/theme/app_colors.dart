import 'package:flutter/material.dart';

/// Soft pastel palette inspired by modern Indian SaaS gym apps.
///
/// Key idea: lilac canvas + white cards + pastel category colors. The whole
/// app reads as friendly and approachable, while staying readable and
/// professional for both Indian and foreign markets.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF6457F9); // vivid indigo-violet
  static const primaryDark = Color(0xFF3F33D2);
  static const primarySoft = Color(0xFFE9E5FF); // background tint
  static const primaryFaint = Color(0xFFF4F2FF); // card tint

  // Status / categorical
  static const accent = Color(0xFFF97316); // orange — keep for accents
  static const success = Color(0xFF12B886); // teal-green
  static const warning = Color(0xFFF59E0B); // amber
  static const error = Color(0xFFE5484D);

  // Pastel categorical tones (used for stat tiles, transaction bars)
  static const pastelPurple = Color(0xFFDDD6FE);
  static const pastelMint = Color(0xFFB7F1D8);
  static const pastelBlue = Color(0xFFCFE6FF);
  static const pastelPink = Color(0xFFFFD9E2);
  static const pastelAmber = Color(0xFFFDE4B5);
  static const pastelLilac = Color(0xFFE0DAFB);

  // Surfaces
  static const background = Color(0xFFEDEAFE); // soft lilac canvas
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF6F4FF);
  static const border = Color(0xFFE6E2F7);
  static const divider = Color(0xFFEEEAFA);

  // Text
  static const textPrimary = Color(0xFF14141B);
  static const textSecondary = Color(0xFF5A5A6B);
  static const textMuted = Color(0xFF9695A8);

  // Gradients
  static const gradientStart = Color(0xFF6457F9);
  static const gradientEnd = Color(0xFF9D8DFB);
}
