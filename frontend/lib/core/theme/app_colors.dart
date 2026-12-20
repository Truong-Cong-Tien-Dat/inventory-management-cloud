import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Pure Corporate Blue primary palette (zero purple/indigo seed bleed)
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primarySoftStrong = Color(0xFFDBEAFE);
  static const Color secondary = Color(0xFF14B8A6);
  static const Color secondarySoft = Color(0xFFCCFBF1);
  static const Color skyAccent = Color(0xFF0284C7);
  static const Color skySoft = Color(0xFFE0F2FE);

  // Clean minimal Light SaaS surfaces
  static const Color background = Color(0xFFF6F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFE5E7EB);
  static const Color chartGrid = Color(0xFFF1F5F9);
  static const Color chartZeroBar = Color(0xFFE2E8F0);

  // Ultra-subtle SaaS card shadows
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 14,
      offset: Offset(0, 3),
    ),
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];
  static const List<BoxShadow> cardShadowSubtle = [
    BoxShadow(
      color: Color(0x080F172A),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  // Revenue bar gradient: clean blue #3B82F6 -> #2563EB (no purple undertone)
  static const LinearGradient chartRevenueGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
  );

  // Typography colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic status colors (preserved)
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningTextDark = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningBgTint = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerTextDark = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBgTint = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0EA5E9);
  static const Color infoSoft = Color(0xFFF0F9FF);
}
