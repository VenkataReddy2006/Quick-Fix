import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  final Color color;
  final bool showNumber;
  final TextStyle? textStyle;

  const RatingStars({
    super.key,
    required this.rating,
    this.size = 14,
    this.color = AppTheme.warning,
    this.showNumber = true,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            if (index < rating.floor()) {
              return Icon(Icons.star_rounded, color: color, size: size);
            } else if (index < rating && (rating - index) >= 0.1) {
              return Icon(Icons.star_half_rounded, color: color, size: size);
            } else {
              return Icon(Icons.star_outline_rounded, color: color.withOpacity(0.3), size: size);
            }
          }),
        ),
        if (showNumber) ...[
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: textStyle ?? TextStyle(
              fontSize: size * 0.8,
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
