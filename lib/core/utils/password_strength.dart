import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class PasswordStrengthResult {
  final int score; // 0..4
  final String label;
  final double progress;
  final Color color;
  final bool hasMinLength;
  final bool hasRecommendedLength;
  final bool hasMixedCase;
  final bool hasDigit;
  final bool hasSpecial;

  const PasswordStrengthResult({
    required this.score,
    required this.label,
    required this.progress,
    required this.color,
    required this.hasMinLength,
    required this.hasRecommendedLength,
    required this.hasMixedCase,
    required this.hasDigit,
    required this.hasSpecial,
  });
}

/// Evaluates password strength across length, casing, numbers, and symbols.
PasswordStrengthResult evaluatePasswordStrength(String password) {
  final hasMinLength = password.length >= 6;
  final hasRecommendedLength = password.length >= 8;
  final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
  final hasLower = RegExp(r'[a-z]').hasMatch(password);
  final hasMixedCase = hasUpper && hasLower;
  final hasDigit = RegExp(r'[0-9]').hasMatch(password);
  final hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(password);

  if (password.isEmpty) {
    return PasswordStrengthResult(
      score: 0,
      label: 'Enter a password',
      progress: 0.0,
      color: AppColors.borderLight,
      hasMinLength: hasMinLength,
      hasRecommendedLength: hasRecommendedLength,
      hasMixedCase: hasMixedCase,
      hasDigit: hasDigit,
      hasSpecial: hasSpecial,
    );
  }

  var normalizedScore = 1;
  if (hasMinLength) {
    final categories = (hasRecommendedLength ? 1 : 0) +
        (hasMixedCase ? 1 : 0) +
        (hasDigit ? 1 : 0) +
        (hasSpecial ? 1 : 0);
    if (categories >= 4) {
      normalizedScore = 4;
    } else if (categories >= 3) {
      normalizedScore = 3;
    } else {
      normalizedScore = 2;
    }
  }

  switch (normalizedScore) {
    case 4:
      return PasswordStrengthResult(
        score: 4,
        label: 'Strong',
        progress: 1.0,
        color: AppColors.successGreen,
        hasMinLength: hasMinLength,
        hasRecommendedLength: hasRecommendedLength,
        hasMixedCase: hasMixedCase,
        hasDigit: hasDigit,
        hasSpecial: hasSpecial,
      );
    case 3:
      return PasswordStrengthResult(
        score: 3,
        label: 'Good',
        progress: 0.75,
        color: AppColors.primaryBlue,
        hasMinLength: hasMinLength,
        hasRecommendedLength: hasRecommendedLength,
        hasMixedCase: hasMixedCase,
        hasDigit: hasDigit,
        hasSpecial: hasSpecial,
      );
    case 2:
      return PasswordStrengthResult(
        score: 2,
        label: 'Fair',
        progress: 0.5,
        color: AppColors.warningYellow,
        hasMinLength: hasMinLength,
        hasRecommendedLength: hasRecommendedLength,
        hasMixedCase: hasMixedCase,
        hasDigit: hasDigit,
        hasSpecial: hasSpecial,
      );
    default:
      return PasswordStrengthResult(
        score: 1,
        label: 'Weak',
        progress: 0.25,
        color: AppColors.errorRed,
        hasMinLength: hasMinLength,
        hasRecommendedLength: hasRecommendedLength,
        hasMixedCase: hasMixedCase,
        hasDigit: hasDigit,
        hasSpecial: hasSpecial,
      );
  }
}
