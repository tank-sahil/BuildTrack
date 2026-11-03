import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand Core
  static const Color primary = Color(0xFF102B4E);        // Deep Blueprint Navy
  static const Color secondary = Color(0xFFD8B88A);      // Warm Architectural Sand

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF8F6F1);     // Soft warm background
  static const Color white = Colors.white;
  static const Color surface = Colors.white;
  static const Color card = Colors.white;

  // Text
  static const Color textPrimary = Color(0xFF17202A);
  static const Color textSecondary = Color(0xFF737373);
  static const Color textMuted = Color(0xFFA3A3A3);
  static const Color textOnPrimary = Colors.white;

  // Borders & Dividers
  static const Color border = Color(0xFFE3E0DA);
  static const Color divider = Color(0xFFECEAE5);

  // Status & Progress (vital for Construction Tracking)
  static const Color success = Color(0xFF4D9468);       // Completed / Paid
  static const Color warning = Color(0xFFE5A93C);       // In Progress / Pending
  static const Color error = Color(0xFFD9534F);         // Delayed / Rejected
  static const Color info = Color(0xFF3B82F6);          // Updates / Notes

  // Form & Component States
  static const Color disabled = Color(0xFFD1CFCA);
  static const Color shimmerBase = Color(0xFFECEAE4);
}