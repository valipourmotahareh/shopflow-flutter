import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/navigation/app_destination.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../domain/entities/product.dart';
import 'product_card.dart';

class CatalogProductGrid extends StatelessWidget {
  const CatalogProductGrid({
    super.key,
    required this.products,
    required this.width,
  });

  final List<Product> products;
  final double width;

  static const _padding = 12.0;
  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    final availableWidth = width - _padding * 2;
    final minCardWidth = math.max(
      140.0,
      MediaQuery.textScalerOf(context).scale(14) * 9.5,
    );
    final columns = (availableWidth - _spacing) / 2 >= minCardWidth ? 2 : 1;
    final cardWidth = (availableWidth - (columns - 1) * _spacing) / columns;
    return SliverPadding(
      padding: const EdgeInsets.all(_padding),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: _spacing,
          crossAxisSpacing: _spacing,
          mainAxisExtent: ProductCard.heightFor(context, cardWidth),
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final product = products[index];
          return ProductCard(
            key: ValueKey(product.id),
            product: product,
            onTap: () =>
                AppNavigation.of(context).open(ProductDestination(product.id)),
          );
        }, childCount: products.length),
      ),
    );
  }
}
