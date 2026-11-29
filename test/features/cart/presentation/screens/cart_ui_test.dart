import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/data/repositories/shared_preferences_cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/cart/presentation/screens/cart_screen.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/presentation/formatters/format_toman.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';

import '../../../account/auth_test_fixtures.dart';

class ControlledStorage implements CartRepository {
  Cart stored = Cart();
  int reads = 0;
  int writes = 0;
  bool failRead = false;
  bool failWrite = false;
  bool commitBeforeFailure = false;
  Completer<void>? readGate;
  Completer<void>? writeGate;

  @override
  Future<Cart> load() async {
    reads++;
    await readGate?.future;
    if (failRead) throw StateError('read failed');
    return stored;
  }

  @override
  Future<void> save(Cart cart) async {
    writes++;
    await writeGate?.future;
    if (!failWrite || commitBeforeFailure) stored = cart;
    if (failWrite) throw StateError('write failed');
  }
}

class MissingImages extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode manifest'));
    }
    throw FlutterError('Missing test asset: $key');
  }
}

Product product(String id, {int stock = 3}) => Product(
  id: id,
  name: 'محصول $id',
  price: 123450,
  categoryId: 'skincare',
  stock: stock,
  thumbnailPath: 'missing-$id.webp',
  createdAt: DateTime.utc(2026),
);

void main() {
  late ControlledStorage storage;
  late MockProductRepository products;
  late MemoryPreferences preferences;
  late Product cream;
  setUp(() {
    storage = ControlledStorage();
    preferences = MemoryPreferences();
    cream = product('cream');
    products = MockProductRepository(
      products: [cream, product('sold-out', stock: 0)],
    );
  });

  Widget app() => DefaultAssetBundle(
    bundle: MissingImages(),
    child: ShopFlowApp(
      createCompositionRoot: (locale) => AppCompositionRoot(
        locale: locale,
        productRepository: products,
        cartRepository: storage,
        authRepository: SharedPreferencesAuthRepository(
          preferences: preferences,
        ),
        favoritesRepository: SharedPreferencesFavoritesRepository(
          userId: 'test-user',
          preferences: preferences,
          productRepository: products,
        ),
      ),
    ),
  );

  Future<void> openCart(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('cart-access')));
    await tester.pumpAndSettle();
    expect(find.byType(CartScreen), findsOneWidget);
  }

  testWidgets(
    'restores once, shows loading and shared persisted total quantity',
    (tester) async {
      storage.stored = Cart().addProduct(cream).addProduct(cream);
      storage.readGate = Completer<void>();
      await tester.pumpWidget(app());
      await tester.pump();
      expect(storage.reads, 1);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('cart-add-cream')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('cart-access')));
      await tester.pump();
      final route = ModalRoute.of(
        tester.element(find.byType(CartScreen, skipOffstage: false)),
      );
      await tester.pump(route?.transitionDuration ?? Duration.zero);
      expect(find.byType(CartScreen), findsOneWidget);
      expect(find.bySemanticsLabel('بازیابی سبد خرید'), findsOneWidget);
      // Finish the controlled read, rather than waiting for an arbitrary delay.
      storage.readGate?.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('سبد خرید، 2 کالا')), findsOneWidget);
      expect(find.text('تعداد: 2'), findsOneWidget);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(storage.reads, 1);
      expect(find.byType(Navigator), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'catalog, details and cart share additions, stock cap and badge updates',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final shared = tester
          .element(find.byType(CatalogScreen))
          .read<CartCubit>();
      await tester.ensureVisible(find.byKey(const ValueKey('cart-add-cream')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cart-add-cream')));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(shared.state.totalItemCount, 1);
      await tester.ensureVisible(find.text(cream.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(cream.name));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(ProductDetailsScreen)).read<CartCubit>(),
        same(shared),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('cart-add-cream')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cart-add-cream')));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('سبد خرید، 2 کالا')), findsOneWidget);
      await openCart(tester);
      expect(
        tester.element(find.byType(CartScreen)).read<CartCubit>(),
        same(shared),
      );
      expect(
        find.text('قیمت واحد: ${formatToman(cream.price)}'),
        findsOneWidget,
      );
      expect(
        find.text('جمع این محصول: ${formatToman(cream.price * 2)}'),
        findsOneWidget,
      );
      expect(
        find.text('مبلغ کل: ${formatToman(cream.price * 2)}'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('cart-increment-cream')));
      await tester.pumpAndSettle();
      expect(find.text('تعداد: 3'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('cart-increment-cream')),
            )
            .onPressed,
        isNull,
      );
      expect(
        ModalRoute.of(tester.element(find.byType(CartScreen)))?.isFirst,
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('سقف موجودی'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('سقف موجودی'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('سبد خرید، 3 کالا')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'quantity controls, remove and decrement at one respect existing rules',
    (tester) async {
      final other = product('shampoo');
      products = MockProductRepository(products: [cream, other]);
      storage.stored = Cart()
          .addProduct(cream)
          .addProduct(cream)
          .addProduct(other);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openCart(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('cart-remove-shampoo')),
      );
      await tester.tap(find.byKey(const ValueKey('cart-remove-shampoo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cart-item-shampoo')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('cart-decrement-cream')));
      await tester.pumpAndSettle();
      expect(find.text('تعداد: 1'), findsOneWidget);
      expect(find.text('مبلغ کل: ${formatToman(cream.price)}'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cart-decrement-cream')));
      await tester.pumpAndSettle();
      expect(find.text('سبد خرید شما خالی است.'), findsOneWidget);
      expect(find.byKey(const ValueKey('cart-total')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('سبد خرید، 0 کالا')), findsOneWidget);
      expect(storage.stored.items, isEmpty);
    },
  );

  testWidgets('sold out products cannot be added from catalog or details', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    FilledButton button() => tester.widget<FilledButton>(
      find.byKey(const ValueKey('cart-add-sold-out')),
    );
    expect(button().onPressed, isNull);
    await tester.ensureVisible(find.text('محصول sold-out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('محصول sold-out'));
    await tester.pumpAndSettle();
    expect(button().onPressed, isNull);
    expect(storage.writes, 0);
  });

  testWidgets(
    'rapid catalog taps and quantity taps enqueue only one pending mutation',
    (tester) async {
      storage.writeGate = Completer<void>();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final add = tester
          .widget<FilledButton>(find.byKey(const ValueKey('cart-add-cream')))
          .onPressed;
      add?.call();
      add?.call();
      await tester.pump();
      expect(storage.writes, 1);
      await tester.pump();
      expect(storage.stored.items, isEmpty);
      storage.writeGate?.complete();
      await tester.pumpAndSettle();
      expect(storage.stored.totalItemCount, 1);
      await openCart(tester);
      storage.writeGate = Completer<void>();
      final increment = tester
          .widget<IconButton>(
            find.byKey(const ValueKey('cart-increment-cream')),
          )
          .onPressed;
      increment?.call();
      increment?.call();
      await tester.pump();
      expect(storage.writes, 2);
      expect(find.text('تعداد: 1'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.byKey(const ValueKey('cart-remove-cream')))
            .onPressed,
        isNull,
      );
      storage.writeGate?.complete();
      await tester.pumpAndSettle();
      expect(storage.stored.totalItemCount, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'restore failure has an explicit retry and returns to empty state',
    (tester) async {
      storage.failRead = true;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openCart(tester);
      expect(
        find.text('بازیابی سبد خرید انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      storage.failRead = false;
      await tester.tap(find.byKey(const ValueKey('cart-restore')));
      await tester.pumpAndSettle();
      expect(storage.reads, 2);
      expect(find.byKey(const ValueKey('cart-restore')), findsNothing);
      expect(find.text('سبد خرید شما خالی است.'), findsOneWidget);
    },
  );

  testWidgets(
    'failed write retains confirmed contents and retry reconciles without replaying increment',
    (tester) async {
      storage.stored = Cart().addProduct(cream);
      storage.failWrite = true;
      storage.commitBeforeFailure = true;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openCart(tester);
      await tester.tap(find.byKey(const ValueKey('cart-increment-cream')));
      await tester.pumpAndSettle();
      expect(find.text('تعداد: 1'), findsOneWidget);
      expect(
        find.text('انجام عملیات سبد خرید ممکن نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('cart-increment-cream')),
            )
            .onPressed,
        isNull,
      );
      storage.failWrite = false;
      await tester.tap(find.byKey(const ValueKey('cart-restore')));
      await tester.pumpAndSettle();
      expect(find.text('تعداد: 2'), findsOneWidget);
      expect(storage.writes, 1);
      expect(find.bySemanticsLabel(RegExp('سبد خرید، 2 کالا')), findsOneWidget);
    },
  );

  testWidgets(
    'phone layout supports large text and missing images without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      storage.stored = Cart().addProduct(cream);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openCart(tester);
      expect(find.byIcon(Icons.image_outlined), findsOneWidget);
      expect(find.text(cream.name), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'persistence error and recovery remain reachable on a narrow phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 650);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      storage.stored = Cart().addProduct(cream);
      storage.failWrite = true;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openCart(tester);
      await tester
          .element(find.byType(CartScreen))
          .read<CartCubit>()
          .incrementQuantity('cream');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('cart-restore')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('cart-restore')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cart-restore')), findsNothing);
      expect(storage.stored.totalItemCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'default storage initialization errors reach the cart failure UI',
    (tester) async {
      final repository = SharedPreferencesCartRepository(
        productRepository: products,
      );
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: MissingImages(),
          child: ShopFlowApp(
            createCompositionRoot: (locale) => AppCompositionRoot(
              locale: locale,
              productRepository: products,
              cartRepository: repository,
              authRepository: SharedPreferencesAuthRepository(
                preferences: preferences,
              ),
              favoritesRepository: SharedPreferencesFavoritesRepository(
                userId: 'test-user',
                preferences: preferences,
                productRepository: products,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openCart(tester);
      expect(
        find.text('بازیابی سبد خرید انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
