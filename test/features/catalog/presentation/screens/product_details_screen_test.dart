import 'package:shopflow/l10n/app_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_details.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:shopflow/features/catalog/presentation/cubit/product_details_cubit.dart';
import 'package:shopflow/features/catalog/presentation/formatters/format_toman.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_gallery.dart';
import 'package:shopflow/features/catalog/presentation/widgets/fullscreen_product_gallery.dart';
import 'package:shopflow/features/cart/presentation/widgets/add_to_cart_button.dart';
import 'package:shopflow/features/favorites/presentation/widgets/favorite_button.dart';
import 'package:shopflow/main.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';

class EmptyCartRepository implements CartRepository {
  @override
  Future<Cart> load() async => Cart();
  @override
  Future<void> save(Cart cart) async {}
}

class EmptyFavoritesRepository extends Fake implements FavoritesRepository {
  @override
  Future<Favorites> load() async => Favorites();

  @override
  Future<void> save(Favorites favorites) async {}
}

class MissingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode test manifest'));
    }
    throw FlutterError('Image intentionally absent: $key');
  }
}

ProductDetails details({int imageCount = 300, int stock = 3}) => ProductDetails(
  product: Product(
    id: 'cream',
    name: 'کرم نمایشی',
    price: 1234567,
    categoryId: 'skincare',
    stock: stock,
    thumbnailPath: 'assets/cream.webp',
    createdAt: DateTime.utc(2026),
  ),
  description: 'توضیحات محصول نمایشی',
  categoryName: 'مراقبت پوست',
  specifications: {'نوع پوست': 'نمونهٔ نمایشی'},
  images: List.generate(
    imageCount,
    (i) => ProductImageReference(
      id: 'image-${i + 1}',
      assetPath: 'assets/image-${i % 4}.webp',
      label: 'تصویر نمایشی ${i + 1}',
    ),
  ),
);

Widget withoutAssets(Widget child) =>
    DefaultAssetBundle(bundle: MissingAssetBundle(), child: child);

Widget galleryApp(ProductDetails value) => withoutAssets(
  MaterialApp(
    locale: const Locale('fa'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: SizedBox(
            width: 360,
            child: ProductGallery(images: value.images),
          ),
        ),
      ),
    ),
  ),
);

Widget screenApp(ProductDetailsCubit cubit, {TextScaler? textScaler}) =>
    withoutAssets(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => CartCubit(
              cartRepository: EmptyCartRepository(),
              productRepository: MockProductRepository(products: []),
            )..restore(),
          ),
          BlocProvider(
            create: (_) => FavoritesCubit(
              initialUserId: 'test-user',
              favoritesRepository: EmptyFavoritesRepository(),
              productRepository: MockProductRepository(products: []),
            )..restore(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fa'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider.value(
            value: cubit,
            child: textScaler == null
                ? const ProductDetailsScreen(productId: 'cream')
                : Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: textScaler),
                      child: const ProductDetailsScreen(productId: 'cream'),
                    ),
                  ),
          ),
        ),
      ),
    );

void main() {
  testWidgets(
    'inline gallery builds only nearby contained images and has no zoom',
    (tester) async {
      await tester.pumpWidget(galleryApp(details()));
      await tester.pumpAndSettle();

      expect(find.text('1 / 300'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(
        tester.widget<PageView>(find.byType(PageView)).allowImplicitScrolling,
        isTrue,
      );
      expect(find.byType(Image).evaluate().length, inInclusiveRange(1, 3));
      expect(find.byKey(const ValueKey('image-300')), findsNothing);
      expect(find.byIcon(Icons.image_outlined), findsWidgets);
      final image = tester.widget<Image>(find.byType(Image).first);
      expect(image.fit, BoxFit.contain);
      expect(
        image.image,
        isA<ResizeImage>()
            .having(
              (provider) => provider.width,
              'decode width',
              lessThanOrEqualTo(1200),
            )
            .having(
              (provider) => provider.policy,
              'resize policy',
              ResizeImagePolicy.fit,
            ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty and single-image galleries keep their boundaries', (
    tester,
  ) async {
    await tester.pumpWidget(galleryApp(details(imageCount: 0)));
    expect(find.text('تصویری در دسترس نیست.'), findsOneWidget);
    expect(find.byType(PageView), findsNothing);

    await tester.pumpWidget(galleryApp(details(imageCount: 1)));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    await tester.tap(find.byTooltip('نمایش تمام‌صفحه'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    await tester.tap(find.byTooltip('بستن گالری'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid paging displays only the selected image', (tester) async {
    await tester.pumpWidget(galleryApp(details(imageCount: 300)));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<PageView>(find.byType(PageView))
        .controller!;
    for (final index in [150, 299, 0, 1]) {
      controller.jumpToPage(index);
      await tester.pumpAndSettle();
      expect(find.text('${index + 1} / 300'), findsOneWidget);
      expect(find.byKey(ValueKey('image-${index + 1}')), findsOneWidget);
      expect(find.byType(Image).evaluate().length, lessThanOrEqualTo(3));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('RTL paging and full-screen close preserve the selected image', (
    tester,
  ) async {
    await tester.pumpWidget(galleryApp(details()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 300'), findsOneWidget);

    await tester.tap(find.byTooltip('نمایش تمام‌صفحه'));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenProductGallery), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(FullscreenProductGallery))),
      TextDirection.rtl,
    );
    expect(find.text('2 / 300'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 / 300'), findsOneWidget);

    await tester.tap(find.byTooltip('بستن گالری'));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenProductGallery), findsNothing);
    expect(find.text('3 / 300'), findsOneWidget);
    expect(find.byKey(const ValueKey('image-3')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('image-3')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(280, 0));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenProductGallery), findsNothing);
    expect(find.text('4 / 300'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'zoom and pan stay in full screen and reset before changing page',
    (tester) async {
      await tester.pumpWidget(galleryApp(details()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('نمایش تمام‌صفحه'));
      await tester.pumpAndSettle();
      final firstViewer = find.ancestor(
        of: find.byKey(const ValueKey('image-1')),
        matching: find.byType(InteractiveViewer),
      );
      final center = tester.getCenter(firstViewer);

      final first = await tester.startGesture(
        center - const Offset(40, 0),
        pointer: 1,
      );
      final second = await tester.startGesture(
        center + const Offset(40, 0),
        pointer: 2,
      );
      await tester.pump();
      await first.moveTo(center - const Offset(100, 0));
      await second.moveTo(center + const Offset(100, 0));
      await tester.pump();
      await first.moveTo(center - const Offset(140, 0));
      await second.moveTo(center + const Offset(140, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pumpAndSettle();

      final viewer = tester.widget<InteractiveViewer>(firstViewer);
      expect(
        viewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1),
      );
      expect(viewer.panEnabled, isTrue);
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<NeverScrollableScrollPhysics>(),
      );
      await tester.drag(firstViewer, const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(find.text('1 / 300'), findsOneWidget);

      await tester.tap(find.byTooltip('بازنشانی بزرگ‌نمایی'));
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
      await tester.tap(firstViewer);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(firstViewer);
      await tester.pumpAndSettle();
      expect(
        viewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1),
      );
      await tester.tap(firstViewer);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(firstViewer);
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
      await tester.drag(find.byType(PageView), const Offset(280, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 300'), findsOneWidget);
      expect(
        tester
            .widget<InteractiveViewer>(
              find.ancestor(
                of: find.byKey(const ValueKey('image-2')),
                matching: find.byType(InteractiveViewer),
              ),
            )
            .transformationController!
            .value
            .getMaxScaleOnAxis(),
        1,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vertical drag on inline gallery scrolls the details content', (
    tester,
  ) async {
    await tester.pumpWidget(
      withoutAssets(
        MaterialApp(
          locale: const Locale('fa'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ProductGallery(images: details(imageCount: 3).images),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ProductGallery), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      greaterThan(0),
    );
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'details show loading then product information, description and specifications',
    (tester) async {
      final response = Completer<ProductDetails?>();
      final cubit = ProductDetailsCubit(loadDetails: (_) => response.future);
      addTearDown(cubit.close);
      final loading = cubit.load('cream');
      await tester.pumpWidget(screenApp(cubit));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      response.complete(details());
      await loading;
      await tester.pumpAndSettle();

      expect(find.text('کرم نمایشی'), findsOneWidget);
      expect(find.text('۱۲۳٬۴۵۶٫۷ تومان'), findsOneWidget);
      expect(find.text('مراقبت پوست'), findsOneWidget);
      expect(find.text('موجودی: 3'), findsOneWidget);
      expect(find.text('توضیحات محصول نمایشی'), findsOneWidget);
      expect(find.text('مشخصات'), findsOneWidget);
      expect(find.text('نوع پوست'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(ProductGallery))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fixed cart action remains visible with long text and larger fonts',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final base = details(imageCount: 3);
      final value = ProductDetails(
        product: base.product,
        categoryName: base.categoryName,
        description: List.filled(70, 'توضیح طولانی محصول').join(' '),
        specifications: {
          'مشخصات بسیار طولانی محصول': List.filled(20, 'مقدار').join(' '),
        },
        images: base.images,
      );
      final cubit = ProductDetailsCubit(loadDetails: (_) async => value);
      addTearDown(cubit.close);
      await cubit.load('cream');
      await tester.pumpWidget(
        screenApp(cubit, textScaler: const TextScaler.linear(1.8)),
      );
      await tester.pumpAndSettle();

      final action = find.byType(AddToCartButton);
      expect(action, findsOneWidget);
      final before = tester.getTopLeft(action);
      await tester.drag(
        find.byKey(const ValueKey('product-details-scroll')),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(action), before);
      expect(find.text('مشخصات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing product is explicit and does not show a gallery', (
    tester,
  ) async {
    final cubit = ProductDetailsCubit(loadDetails: (_) async => null);
    addTearDown(cubit.close);
    await cubit.load('cream');
    await tester.pumpWidget(screenApp(cubit));

    expect(find.text('محصول پیدا نشد.'), findsOneWidget);
    expect(find.byType(ProductGallery), findsNothing);
    expect(find.byType(FavoriteButton), findsNothing);
    expect(find.byType(AddToCartButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'details failure can retry the same ID and show an out-of-stock product',
    (tester) async {
      final ids = <String>[];
      final cubit = ProductDetailsCubit(
        loadDetails: (id) async {
          ids.add(id);
          if (ids.length == 1) throw StateError('lookup failed');
          return details(stock: 0);
        },
      );
      addTearDown(cubit.close);
      await cubit.load('cream');
      await tester.pumpWidget(screenApp(cubit));

      expect(find.text('تلاش دوباره'), findsOneWidget);
      await tester.tap(find.text('تلاش دوباره'));
      await tester.pumpAndSettle();
      expect(ids, ['cream', 'cream']);
      expect(find.text('ناموجود'), findsOneWidget);
      expect(find.byType(ProductGallery), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Catalog card opens its details using the same repository and preserves Catalog on back',
    (tester) async {
      await tester.pumpWidget(withoutAssets(const ShopFlowApp()));
      await tester.pumpAndSettle();
      final catalogContext = tester.element(find.byType(CatalogScreen));
      final repository = catalogContext.read<ProductRepository>();
      final catalogCubit = catalogContext.read<CatalogCubit>();
      final before = catalogCubit.state;
      final firstCard = find.byType(ProductCard).first;
      final selected = tester.widget<ProductCard>(firstCard).product;

      await tester.ensureVisible(firstCard);
      await tester.pumpAndSettle();
      await tester.tap(firstCard);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
            .productId,
        selected.id,
      );
      final detailsContext = tester.element(find.byType(ProductDetailsScreen));
      expect(detailsContext.read<ProductRepository>(), same(repository));
      expect(find.text(selected.name), findsOneWidget);
      expect(find.text(formatToman(selected.price)), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(catalogCubit.state, same(before));
      expect(tester.takeException(), isNull);
    },
  );
}
