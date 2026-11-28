import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/presentation/widgets/product_thumbnail.dart';
import 'package:shopflow/features/catalog/data/sources/product_image_pool.dart';
import 'package:shopflow/l10n/app_localizations.dart';

void main() {
  for (final (limit, expectedWidth, expectedHeight) in [
    (2.0, 360, 288),
    (null, 540, 432),
  ]) {
    testWidgets('thumbnail respects decode density limit $limit', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1080, 1920);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                height: 144,
                child: ProductThumbnail(
                  assetPath: productThumbnailPath('item-0', 'skincare'),
                  maxDecodePixelRatio: limit,
                ),
              ),
            ),
          ),
        ),
      );
      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect(provider, isA<ResizeImage>());
      final resizeImage = provider as ResizeImage;
      expect(resizeImage.width, expectedWidth);
      expect(resizeImage.height, expectedHeight);
      expect(resizeImage.policy, ResizeImagePolicy.fit);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
