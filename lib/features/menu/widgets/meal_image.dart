import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Meal picture from TheMealDB, cached on disk (also visible offline once seen).
class MealImage extends StatelessWidget {
  const MealImage({super.key, required this.url, this.width, this.height});

  final String url;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      placeholder: (_, __) => ColoredBox(color: scheme.surfaceVariant),
      errorWidget: (_, __, ___) => ColoredBox(
        color: scheme.surfaceVariant,
        child: Icon(Icons.restaurant, color: scheme.onSurfaceVariant),
      ),
    );
  }
}
