import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/main.dart';

class _MissingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode the empty test asset manifest'));
    }
    throw FlutterError('Asset intentionally unavailable in startup test: $key');
  }
}

void main() {
  testWidgets('App starts with the Catalog grid and product information', (
    tester,
  ) async {
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _MissingAssetBundle(),
        child: const ShopFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CatalogScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'محصولات'), findsOneWidget);
    final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
    expect(grid.delegate, isA<SliverChildBuilderDelegate>());
    expect(grid.delegate.estimatedChildCount, 20);
    expect(
      grid.gridDelegate,
      isA<SliverGridDelegateWithFixedCrossAxisCount>().having(
        (delegate) => delegate.crossAxisCount,
        'column count',
        2,
      ),
    );

    final firstCard = find.byType(ProductCard).first;
    final product = tester.widget<ProductCard>(firstCard).product;
    expect(
      find.descendant(of: firstCard, matching: find.text(product.name)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.textContaining(RegExp(r'^[۰-۹٬٫]+ تومان$')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.text(product.isAvailable ? 'موجود' : 'ناموجود'),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.image_outlined), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
