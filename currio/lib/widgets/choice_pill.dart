import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// A selectable chip. Yellow when [selected].
///
/// Used for quick amounts (10, 50, 100…), History filters, recent
/// currencies and the 1D/1W/1M range buttons. Use a big [radius] (999)
/// for a fully rounded "stadium" shape.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 44,
    this.radius = 12,
    this.horizontalPadding = 16,
    this.unselectedColor = AppColors.surface,
    this.bordered = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double radius;
  final double horizontalPadding;
  final Color unselectedColor;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final showBorder = bordered && !selected;
    return Semantics(
      button: true,
      selected: selected,
      child: Container(
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.accentLight, AppColors.accent],
                )
              : null,
          color: selected ? null : unselectedColor,
          borderRadius: BorderRadius.circular(radius),
          border: showBorder ? Border.all(color: AppColors.border) : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                // widthFactor: 1 makes the chip as wide as its text when it
                // is not inside an Expanded.
                child: Center(
                  widthFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppText.chip.copyWith(
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
