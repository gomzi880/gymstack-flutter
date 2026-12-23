import 'package:flutter/material.dart';

/// Exact color palette mirrored from Kotlin `res/values/colors.xml`.
class AppColors {
  AppColors._();

  // Core Colors
  static const Color headerWarmLight = Color(0xFFF5F0E4); // Light tint of Add Member button (#775A19)
  static const Color primaryBlue = Color(0xFF162839); // Slate Primary
  static const Color primaryBlueDark = Color(0xFF0B1C30); // Midnight Blue
  static const Color accentBlue = Color(0xFFE5EEFF); // Light-blue accent
  static const Color backgroundLight = Color(0xFFF8F9FF); // Soft Light Canvas
  static const Color surfaceWhite = Color(0xFFFFFFFF); // Pure White Surface
  static const Color textMain = Color(0xFF0B1C30); // Midnight Blue Text
  static const Color textMuted = Color(0xFF43474C); // Slate Grey Muted Text
  static const Color borderLight = Color(0xFFC4C6CD); // Outline border
  static const Color successGreen = Color(0xFF10B981);
  static const Color errorRed = Color(0xFFBA1A1A);
  static const Color warningYellow = Color(0xFF775A19); // Gold Accent
  static const Color slateDeep = Color(0xFF0F172A); // Dialog header slate
  static const Color goldMetallic = Color(0xFF9B7E36); // Lighter Gold Accent

  // Welcome & Bento Palette
  static const Color welcomeBg = Color(0xFFF8F9FF);
  static const Color welcomePrimary = Color(0xFF162839);
  static const Color welcomePrimaryContainer = Color(0xFF775A19);
  static const Color welcomeTextMain = Color(0xFF0B1C30);
  static const Color welcomeTextMuted = Color(0xFF43474C);
  static const Color welcomeSurfaceContainer = Color(0xFFEFF4FF);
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
