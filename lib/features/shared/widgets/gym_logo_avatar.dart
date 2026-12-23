import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/image_url_helper.dart';

/// Fixed-size Gym Logo badge used in Top Header and Side Menu Drawer.
/// Preserves original logo aspect ratio cleanly inside a fixed square frame.
class GymLogoAvatar extends StatelessWidget {
  final String? logoPath;
  final double size;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final Color fallbackIconColor;

  const GymLogoAvatar({
    super.key,
    required this.logoPath,
    this.size = 32,
    this.borderRadius = 8,
    this.backgroundColor = Colors.white,
    this.borderColor = const Color(0x40FFFFFF),
    this.fallbackIconColor = AppColors.welcomePrimaryContainer,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrlHelper.resolveLogoUrl(logoPath);

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: resolvedUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                (borderRadius - 2).clamp(2, borderRadius),
              ),
              child: CachedNetworkImage(
                imageUrl: resolvedUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) => _fallbackIcon(),
                errorWidget: (_, __, ___) => _fallbackIcon(),
              ),
            )
          : _fallbackIcon(),
    );
  }

  Widget _fallbackIcon() {
    return Center(
      child: Icon(
        Icons.fitness_center_rounded,
        size: size * 0.56,
        color: fallbackIconColor,
      ),
    );
  }
}
