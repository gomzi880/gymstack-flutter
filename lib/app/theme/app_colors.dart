import 'package:flutter/material.dart';

/// Exact color palette mirrored from Kotlin `res/values/colors.xml`.
class AppColors {
  AppColors._();

  // Unified Brand Color Palette: Primary Dark Navy + Emerald Positive + Amber/Gold Highlight
  static const Color headerPrimary = primaryBlue; // Unified Dark Navy Header
  static const Color primaryBlue = Color(0xFF162839); // Primary Dark Navy
  static const Color primaryBlueDark = Color(0xFF0B1C30); // Deep Navy Surface
  static const Color accentBlue = Color(0xFFE8EEF5); // Soft Navy Tint
  static const Color backgroundLight = Color(0xFFF6F8FC); // Clean Soft Canvas
  static const Color surfaceWhite = Color(0xFFFFFFFF); // Pure White Card Surface
  static const Color textMain = Color(0xFF0B1C30); // Midnight Navy Text
  static const Color textMuted = Color(0xFF475467); // Soft Slate Grey Text
  static const Color borderLight = Color(0xFFD0D5DD); // Subtle Neutral Border
  static const Color successGreen = Color(0xFF059669); // Emerald Positive Accent
  static const Color successSoftBg = Color(0xFFECFDF5);
  static const Color successSoftBorder = Color(0xFFA7F3D0);
  static const Color errorRed = Color(0xFFB42318); // Soft Eye-Friendly Rose-Red
  static const Color warningYellow = Color(0xFFC58B2A); // Warm Amber/Gold Highlight
  static const Color bottomNavActive = Color(0xFFFBBF24); // High-Contrast Luminous Amber on Dark Navy
  static const Color bottomNavInactive = Color(0xFFCBD5E1); // Clean Light Slate on Dark Navy
  static const Color slateDeep = Color(0xFF0F172A);
  static const Color goldMetallic = Color(0xFFC58B2A);

  // Dashboard & Bento Tokens
  static const Color welcomeBg = Color(0xFFF6F8FC);
  static const Color welcomePrimary = Color(0xFF162839);
  static const Color welcomePrimaryContainer = Color(0xFFC58B2A); // Warm Amber/Gold CTA
  static const Color welcomeTextMain = Color(0xFF0B1C30);
  static const Color welcomeTextMuted = Color(0xFF475467);
  static const Color welcomeSurfaceContainer = Color(0xFFEEF2F7);
  static const Color welcomeSurfaceLowest = Color(0xFFFFFFFF);

  // Status & Badge Surfaces observed in layouts/adapters
  static const Color badgeActiveBg = Color(0xFFEAF7EB);
  static const Color badgeActiveText = Color(0xFF4E6700);
  static const Color badgeExpiredBg = Color(0xFFFFDAD6);
  static const Color badgeNeutralBg = Color(0xFFEFEDED);
  static const Color badgeNeutralText = Color(0xFF636262);
  static const Color badgePaidBg = Color(0xFFD1FAE5);
  static const Color badgePaidText = Color(0xFF065F46);
  static const Color dueAlertBg = Color(0xFFFFF0F0);
  static const Color dueAlertBorder = Color(0xFFFFC1C1);
  static const Color dashboardDueBg = Color(0xFFFEF2F2);
  static const Color dashboardDueText = Color(0xFF991B1B);
  static const Color cartSummaryBg = Color(0xFFEFF6FF);
  static const Color mutedIconGrey = Color(0xFF78828A);
  static const Color sectionHeaderBg = Color(0xFFF8F9FA);
  static const Color receiptTintBg = Color(0xFFFCF6EC);
}
