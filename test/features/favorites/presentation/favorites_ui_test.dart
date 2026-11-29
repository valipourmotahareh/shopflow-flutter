import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';

import '../favorites_test_fixtures.dart';

class NoImageAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode manifest'));
    }
    throw FlutterError('Image unavailable in test: $key');
  }
}

Widget app(MemoryPreferences preferences, MockProductRepository products) =>
    DefaultAssetBundle(
      bundle: NoImageAssets(),
      child: ShopFlowApp(
        createCompositionRoot: (locale) => AppCompositionRoot(
          locale: locale,
          productRepository: products,
          authRepository: SignedInDemoRepository(),
          favoritesRepository: SharedPreferencesFavoritesRepository(
            userId: 'demo-user-001',
            preferences: preferences,
            productRepository: products,
          ),
        ),
      ),
    );

Finder favorite(String id) => find.byKey(ValueKey('favorite-$id'));

void main() {
  late MemoryPreferences preferences;
  late MockProductRepository products;
  final key = SharedPreferencesFavoritesRepository.storageKeyForUser(
    'demo-user-001',
  );

  setUp(() {
    preferences = MemoryPreferences();
    products = MockProductRepository(
      products: [favoriteProduct('cream'), favoriteProduct('shampoo')],
    );
  });

  testWidgets(
    'Catalog, Details and Favorites share one Cubit and synchronize every remove action',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      final shared = tester
          .element(find.byType(CatalogScreen))
          .read<FavoritesCubit>();
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isFalse);

      await tester.tap(favorite('cream'));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
      expect(preferences.values[key], ['cream']);
      await tester.ensureVisible(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      expect(
        tester
            .element(find.byType(ProductDetailsScreen))
            .read<FavoritesCubit>(),
        same(shared),
      );
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
      await tester.tap(favorite('cream'));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isFalse);

      await tester.tap(favorite('cream'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-favorites')));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(FavoritesScreen)).read<FavoritesCubit>(),
        same(shared),
      );
      expect(find.text('محصول نمایشی cream'), findsOneWidget);
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(
        tester
            .element(find.byType(ProductDetailsScreen))
            .read<FavoritesCubit>(),
        same(shared),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(favorite('cream'));
      await tester.pumpAndSettle();
      expect(find.text('هنوز علاقه‌مندی‌ای ندارید.'), findsOneWidget);
      expect(shared.state.favorites.products, isEmpty);
      expect(preferences.values[key], isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'app restart restores saved IDs and ignores products no longer in the catalog',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await tester.tap(favorite('cream'));
      await tester.pumpAndSettle();
      await tester.tap(favorite('shampoo'));
      await tester.pumpAndSettle();
      final originalCubit = tester
          .element(find.byType(CatalogScreen))
          .read<FavoritesCubit>();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final current = MockProductRepository(
        products: [favoriteProduct('cream', stock: 0, price: 999)],
      );
      await tester.pumpWidget(app(preferences, current));
      await tester.pumpAndSettle();

      final restarted = tester
          .element(find.byType(CatalogScreen))
          .read<FavoritesCubit>();
      expect(restarted, isNot(same(originalCubit)));
      expect(originalCubit.isClosed, isTrue);
      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
      expect(restarted.state.favorites.products['cream']?.price, 999);
      expect(preferences.values[key], ['cream']);
      await tester.tap(find.byKey(const ValueKey('tab-favorites')));
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed persistence keeps confirmed hearts and offers an idempotent retry',
    (tester) async {
      preferences.values[key] = ['cream'];
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      preferences.control.failedWritesRemaining = 1;

      await tester.tap(favorite('shampoo'));
      await tester.pumpAndSettle();

      expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
      expect(
        tester.widget<IconButton>(favorite('shampoo')).isSelected,
        isFalse,
      );
      expect(
        find.text('ذخیرهٔ علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(preferences.values[key], ['cream']);
      await tester.tap(find.widgetWithText(SnackBarAction, 'تلاش دوباره'));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(favorite('shampoo')).isSelected, isTrue);
      expect(preferences.values[key], ['cream', 'shampoo']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Favorites displays loading and read failure before a successful empty retry',
    (tester) async {
      preferences.control.readGate = Completer<void>();
      preferences.control.failRead = true;
      await tester.pumpWidget(app(preferences, products));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('tab-favorites')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(FavoritesScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      preferences.control.readGate?.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('بازیابی علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(find.text('هنوز علاقه‌مندی‌ای ندارید.'), findsNothing);
      preferences.control.failRead = false;
      await tester.tap(find.text('تلاش دوباره'));
      await tester.pumpAndSettle();
      expect(find.text('هنوز علاقه‌مندی‌ای ندارید.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed removal leaves the Favorites row until retry succeeds', (
    tester,
  ) async {
    preferences.values[key] = ['cream'];
    await tester.pumpWidget(app(preferences, products));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-favorites')));
    await tester.pumpAndSettle();
    preferences.control.failedWritesRemaining = 1;

    await tester.tap(favorite('cream'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(tester.widget<IconButton>(favorite('cream')).isSelected, isTrue);
    await tester.tap(favorite('cream'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('هنوز علاقه‌مندی‌ای ندارید.'), findsOneWidget);
    expect(preferences.values[key], isEmpty);
    expect(tester.takeException(), isNull);
  });
}
