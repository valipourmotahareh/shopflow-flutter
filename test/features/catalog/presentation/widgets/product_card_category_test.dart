import 'package:shopflow/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/data/sources/product_image_pool.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_category.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/features/favorites/presentation/widgets/favorite_button.dart';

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

void main() {
  for (final category in {
    ...catalogCategoryLabels,
    'unknown': 'سایر محصولات',
  }.entries) {
    testWidgets(
      'card shows Persian category ${category.key} without overflow or losing actions',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final product = Product(
          id: 'long-name',
          name:
              'محصول نمایشی با نام طولانی برای بررسی نمایش چندخطی نام و دسته‌بندی فارسی',
          price: 1234567890,
          categoryId: category.key,
          stock: 3,
          thumbnailPath: productThumbnailPath('long-name', category.key),
          createdAt: DateTime.utc(2026),
        );
        final products = MockProductRepository(products: [product]);
        var opens = 0;
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => CartCubit(
                  cartRepository: EmptyCartStorage(),
                  productRepository: products,
                )..restore(),
              ),
              BlocProvider(
                create: (_) => FavoritesCubit(
                  initialUserId: 'test-user',
                  favoritesRepository: EmptyFavoritesStorage(),
                  productRepository: products,
                )..restore(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('fa'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 150,
                      height: 600,
                      child: ProductCard(
                        product: product,
                        onTap: () => opens++,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(category.value), findsOneWidget);
        final label = tester.widget<Text>(
          find.byKey(const ValueKey('product-category-long-name')),
        );
        expect(label.maxLines, 1);
        expect(label.overflow, TextOverflow.ellipsis);
        expect(find.byType(FavoriteButton), findsOneWidget);
        expect(
          find.byKey(const ValueKey('cart-add-long-name')),
          findsOneWidget,
        );
        await tester.tap(find.text(product.name));
        await tester.pumpAndSettle();
        expect(opens, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
