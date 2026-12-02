/// Reusable brand app icon badge.
library app_icon_badge;

import 'package:flutter/material.dart';

/// Renders the official Autopilot app icon with
/// smooth squircle clipping, subtle gradient border, and optional shadow.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    this.size = 48,
    this.borderRadius,
    this.elevation = 0,
    this.showBorder = true,
    this.heroTag,
  });

  /// The width and height of the icon.
  final double size;

  /// Custom corner radius. If null, a proportional 22% radius is used.
  final double? borderRadius;

  /// Shadow elevation for 3D depth.
  final double elevation;

  /// Whether to render a subtle border matching the theme.
  final bool showBorder;

  /// Optional Hero tag for screen transitions.
  final String? heroTag;

  static const String assetPath = 'assets/icons/app_icon.png';
  static const String transparentAssetPath = 'assets/icons/app_icon_transparent.png';

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? (size * 0.22);
    final cs = Theme.of(context).colorScheme;

    Widget badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        boxShadow: elevation > 0
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: elevation * 4,
                  offset: Offset(0, elevation * 1.5),
                ),
                BoxShadow(
                  color: cs.primary.withValues(alpha: 0.12),
                  blurRadius: elevation * 2,
                  offset: Offset(0, elevation * 0.8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(effectiveRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: cs.primary,
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: size * 0.55,
                  color: cs.onPrimary,
                ),
              ),
            ),
            if (showBorder)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(effectiveRadius),
                    border: Border.all(
                      color: cs.onSurface.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (heroTag != null) {
      badge = Hero(tag: heroTag!, child: badge);
    }

    return badge;
  }
}
