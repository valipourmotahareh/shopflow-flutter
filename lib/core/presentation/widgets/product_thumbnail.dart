import 'dart:math';

import 'package:flutter/material.dart';

import '../../localization/localizations_context.dart';

/// Layout supplies finite bounds; decode size follows those bounds and DPR.
class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({
    super.key,
    required this.assetPath,
    this.maxDecodePixelRatio,
  }) : assert(maxDecodePixelRatio == null || maxDecodePixelRatio > 0);

  final String assetPath;
  final double? maxDecodePixelRatio;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = Center(
      child: Icon(
        Icons.image_outlined,
        color: colors.onSurfaceVariant,
        semanticLabel: context.l10n.appImageUnavailable,
      ),
    );
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
          final dpr = min(
            devicePixelRatio,
            maxDecodePixelRatio ?? devicePixelRatio,
          );
          final width = min(1600, max(1, (constraints.maxWidth * dpr).ceil()));
          final height = min(
            1600,
            max(1, (constraints.maxHeight * dpr).ceil()),
          );
          return Image(
            image: ResizeImage(
              AssetImage(assetPath),
              width: width,
              height: height,
              policy: ResizeImagePolicy.fit,
            ),
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, synchronouslyLoaded) =>
                frame == null ? placeholder : child,
            errorBuilder: (context, error, stackTrace) => placeholder,
          );
        },
      ),
    );
  }
}
