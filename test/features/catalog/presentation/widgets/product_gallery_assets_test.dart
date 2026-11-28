import 'package:shopflow/l10n/app_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/presentation/widgets/product_thumbnail.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/benchmark_product_images.dart';
import 'package:shopflow/features/catalog/data/sources/mock_product_details_source.dart';
import 'package:shopflow/features/catalog/presentation/cubit/product_details_cubit.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_gallery.dart';
import 'package:shopflow/features/catalog/presentation/widgets/fullscreen_product_gallery.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';

class EmptyCartStorage implements CartRepository {
  @override
  Future<Cart> load() async => Cart();
  @override
  Future<void> save(Cart cart) async {}
}

class EmptyFavoritesStorage implements FavoritesRepository {
  @override
  Future<Favorites> load() async => Favorites();
  @override
  Future<void> save(Favorites favorites) async {}
}

// Await an actual decoded frame, rather than assuming pumpAndSettle waits for IO.
Future<void> expectDecodedFrame(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  final widget = tester.widget<Image>(finder);
  await tester.runAsync(() async {
    final ready = Completer<void>();
    final stream = widget.image.resolve(
      createLocalImageConfiguration(tester.element(finder)),
    );
    final listener = ImageStreamListener(
      (_, _) {
        if (!ready.isCompleted) ready.complete();
      },
      onError: (Object error, StackTrace? stack) {
        if (!ready.isCompleted) ready.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    try {
      await ready.future.timeout(const Duration(seconds: 15));
    } finally {
      stream.removeListener(listener);
    }
  });
  await tester.pump();
  final raw = tester.widget<RawImage>(
    find.descendant(of: finder, matching: find.byType(RawImage)),
  );
  expect(raw.image, isNotNull);
}

void main() {
  for (final entry in benchmarkGalleryCounts.entries) {
    testWidgets(
      'real ${entry.value}-image benchmark decodes and pages lazily',
      (tester) async {
        final repository = MockProductRepository();
        final source = MockProductDetailsSource(productRepository: repository);
        final details = await source.getDetails(entry.key);
        expect(details, isNotNull);
        if (details == null) return;
        expect(details.images.length, entry.value);
        expect(
          details.images.map((image) => image.assetPath).toSet().length,
          entry.value,
        );
        expect(details.description, contains('محصولات متفاوت'));
        expect(details.product.name, contains('Benchmark'));
        expect(() => details.images.clear(), throwsUnsupportedError);
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fa'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  child: ProductGallery(images: details.images),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image).evaluate().length, inInclusiveRange(1, 3));
        expect(find.byKey(ValueKey(details.images.last.id)), findsNothing);
        expect(
          tester.widget<PageView>(find.byType(PageView)).allowImplicitScrolling,
          isTrue,
        );
        await expectDecodedFrame(tester, ValueKey(details.images.first.id));
        await tester.drag(find.byType(PageView), const Offset(-280, 0));
        await tester.pumpAndSettle();
        await expectDecodedFrame(tester, ValueKey(details.images[1].id));
        final inlineFinder = find.byKey(ValueKey(details.images[1].id));
        final inlineProvider = tester.widget<Image>(inlineFinder).image;
        final inlineKey = await tester.runAsync(
          () => inlineProvider.obtainKey(
            createLocalImageConfiguration(tester.element(inlineFinder)),
          ),
        );
        if (entry.value == 300) {
          await tester.tap(find.byTooltip('نمایش تمام‌صفحه'));
          await tester.pumpAndSettle();
          expect(find.byType(FullscreenProductGallery), findsOneWidget);
          expect(
            tester
                .widget<PageView>(find.byType(PageView))
                .allowImplicitScrolling,
            isTrue,
          );
          final imageFinder = find.byKey(ValueKey(details.images[1].id));
          final viewerFinder = find.ancestor(
            of: imageFinder,
            matching: find.byType(InteractiveViewer),
          );
          final fullscreenProvider = tester.widget<Image>(imageFinder).image;
          final fullscreenKey = await tester.runAsync(
            () => fullscreenProvider.obtainKey(
              createLocalImageConfiguration(tester.element(imageFinder)),
            ),
          );
          expect(fullscreenKey, inlineKey);
          expect(tester.widget<Image>(imageFinder).gaplessPlayback, isTrue);
          final viewer = tester.widget<InteractiveViewer>(viewerFinder);
          viewer.transformationController!.value = Matrix4.diagonal3Values(
            2,
            2,
            1,
          );
          await tester.pump();
          viewer.onInteractionEnd?.call(ScaleEndDetails());
          await tester.pump();
          final selected = tester.widget<Image>(imageFinder);
          expect((selected.image as ResizeImage).width, 1600);
          expect(
            (selected.image as ResizeImage).width,
            greaterThan((inlineProvider as ResizeImage).width!),
          );
          expect(find.byType(Image).evaluate().length, lessThanOrEqualTo(3));
          await expectDecodedFrame(tester, ValueKey(details.images[1].id));
          await tester.tap(find.byTooltip('بازنشانی بزرگ‌نمایی'));
          await tester.pumpAndSettle();
          expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
          final resetProvider = tester.widget<Image>(imageFinder).image;
          final resetKey = await tester.runAsync(
            () => resetProvider.obtainKey(
              createLocalImageConfiguration(tester.element(imageFinder)),
            ),
          );
          expect(resetKey, inlineKey);
          await tester.tap(find.byTooltip('بستن گالری'));
          await tester.pumpAndSettle();
          expect(find.text('2 / 300'), findsOneWidget);
        }
        final controller = tester
            .widget<PageView>(find.byType(PageView))
            .controller;
        controller?.jumpToPage(entry.value - 1);
        await tester.pumpAndSettle();
        await expectDecodedFrame(tester, ValueKey(details.images.last.id));
        expect(find.text('${entry.value} / ${entry.value}'), findsOneWidget);
        expect(find.byType(Image).evaluate().length, lessThanOrEqualTo(3));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
      },
    );
  }

  testWidgets(
    'benchmark uses the normal Details screen with explicit labeling',
    (tester) async {
      final repository = MockProductRepository();
      final source = MockProductDetailsSource(productRepository: repository);
      const id = 'synthetic-beauty-009819';
      final cubit = ProductDetailsCubit(loadDetails: source.getDetails);
      addTearDown(cubit.close);
      await cubit.load(id);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => CartCubit(
                cartRepository: EmptyCartStorage(),
                productRepository: repository,
              )..restore(),
            ),
            BlocProvider(
              create: (_) => FavoritesCubit(
                initialUserId: 'test-user',
                favoritesRepository: EmptyFavoritesStorage(),
                productRepository: repository,
              )..restore(),
            ),
            BlocProvider.value(value: cubit),
          ],
          child: MaterialApp(
            locale: const Locale('fa'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProductDetailsScreen(productId: id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(benchmarkProductNames[id] ?? ''), findsOneWidget);
      expect(find.byType(ProductGallery), findsOneWidget);
      expect(find.text('1 / 300'), findsOneWidget);
      await expectDecodedFrame(tester, const ValueKey('$id-image-1'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'shared thumbnail contains the real packshot and respects layout bounds',
    (tester) async {
      final path = benchmarkGalleryPaths.values.first.first;
      for (final size in [const Size(72, 72), const Size(150, 120)]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fa'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Center(
              child: SizedBox.fromSize(
                size: size,
                child: ProductThumbnail(assetPath: path),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final image = tester.widget<Image>(find.byType(Image));
        expect(image.fit, BoxFit.contain);
        expect(tester.getSize(find.byType(ProductThumbnail)), size);
        final provider = image.image as ResizeImage;
        expect(provider.width, lessThanOrEqualTo(1600));
        expect(provider.height, lessThanOrEqualTo(1600));
        expect(tester.takeException(), isNull);
      }
    },
  );
}
