import 'package:shopflow/l10n/app_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';

class RecordingProducts extends Fake implements ProductRepository {
  final queries = <ProductQuery>[];
  final pending = <Completer<ProductPage>>[];
  bool hold = false;
  bool paginated = false;

  @override
  Future<ProductPage> getProducts(ProductQuery query) async {
    queries.add(query);
    if (hold) {
      final request = Completer<ProductPage>();
      pending.add(request);
      return request.future;
    }
    return ProductPage(
      items: paginated
          ? List.generate(
              query.page == 1 ? 20 : 2,
              (index) => Product(
                id: 'page-${query.page}-$index',
                name: 'محصول نمایشی $index',
                price: 100000,
                categoryId: 'skincare',
                stock: 2,
                thumbnailPath: 'missing.webp',
                createdAt: DateTime.utc(2026),
              ),
            )
          : [],
      hasMore: paginated && query.page == 1,
      totalCount: paginated ? 22 : 0,
    );
  }
}

class EmptyCartStorage implements CartRepository {
  @override
  Future<Cart> load() async => Cart();
  @override
  Future<void> save(Cart cart) async {}
}

class EmptyFavoriteStorage implements FavoritesRepository {
  @override
  Future<Favorites> load() async => Favorites();
  @override
  Future<void> save(Favorites favorites) async {}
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

Future<void> openFilters(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('catalog-filters')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('catalog-filters')));
  await tester.pumpAndSettle();
}

Future<void> select(WidgetTester tester, String key, String label) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> applyFilters(WidgetTester tester) async {
  await tester.ensureVisible(
    find.byKey(const ValueKey('catalog-apply-filters')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('catalog-apply-filters')));
  await tester.pumpAndSettle();
}

void main() {
  late RecordingProducts repository;
  late CatalogCubit cubit;
  setUp(() async {
    repository = RecordingProducts();
    cubit = CatalogCubit(repository: repository);
    await cubit.loadInitial();
  });
  tearDown(() => cubit.close());

  Widget app() => DefaultAssetBundle(
    bundle: MissingImages(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider(
          create: (_) => CartCubit(
            cartRepository: EmptyCartStorage(),
            productRepository: repository,
          )..restore(),
        ),
        BlocProvider(
          create: (_) => FavoritesCubit(
            initialUserId: 'test-user',
            favoritesRepository: EmptyFavoriteStorage(),
            productRepository: repository,
          )..restore(),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('fa'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CatalogScreen(),
      ),
    ),
  );

  testWidgets(
    'search waits 350ms after the latest keystroke and clear cancels pending input',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('catalog-search'));
      await tester.enterText(search, 'c');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(search, ' cream ');
      await tester.pump(const Duration(milliseconds: 349));
      expect(repository.queries.length, 1);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(repository.queries.last.search, 'cream');
      expect(repository.queries.length, 2);
      await tester.enterText(search, 'pending');
      await tester.tap(find.byKey(const ValueKey('catalog-search-clear')));
      await tester.pumpAndSettle();
      expect(repository.queries.last.search, isNull);
      final count = repository.queries.length;
      await tester.pump(const Duration(milliseconds: 350));
      expect(repository.queries.length, count);
      expect(tester.widget<TextField>(search).controller?.text, '');
    },
  );

  testWidgets(
    'combined category price and sort filters preserve the latest search',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'cream',
      );
      await openFilters(tester);
      await select(tester, 'catalog-category', 'مراقبت پوست');
      await tester.enterText(
        find.byKey(const ValueKey('catalog-min-price')),
        '۱۲٫۵',
      );
      await tester.enterText(
        find.byKey(const ValueKey('catalog-max-price')),
        '٢٠',
      );
      await select(tester, 'catalog-sort', 'ارزان‌ترین');
      await applyFilters(tester);
      expect(
        repository.queries.last,
        const ProductQuery(
          search: 'cream',
          categoryId: 'skincare',
          minPrice: 125,
          maxPrice: 200,
          sort: ProductSort.priceAscending,
        ),
      );
      for (final key in ['search', 'category', 'min', 'max', 'sort']) {
        expect(find.byKey(ValueKey('catalog-active-$key')), findsOneWidget);
      }
      expect(find.text('محصولی پیدا نشد.'), findsOneWidget);
      expect(find.text('0 نتیجه · 0 نمایش داده شده'), findsOneWidget);
    },
  );

  testWidgets('all four existing sort modes update the query', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    const labels = {
      ProductSort.priceAscending: 'ارزان‌ترین',
      ProductSort.priceDescending: 'گران‌ترین',
      ProductSort.oldestFirst: 'قدیمی‌ترین',
      ProductSort.newestFirst: 'جدیدترین',
    };
    for (final entry in labels.entries) {
      await openFilters(tester);
      await select(tester, 'catalog-sort', entry.value);
      await applyFilters(tester);
      expect(repository.queries.last.sort, entry.key);
      expect(repository.queries.last.page, 1);
    }
  });

  testWidgets('invalid prices and reversed ranges do not dispatch queries', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openFilters(tester);
    for (final value in [
      '-1',
      '1.23',
      'abc',
      '1,,000',
      '999999999999999999999999999999',
    ]) {
      await tester.enterText(
        find.byKey(const ValueKey('catalog-min-price')),
        value,
      );
      await applyFilters(tester);
      expect(repository.queries.length, 1);
      expect(
        find.text('مبلغ نامنفی معتبر با حداکثر یک رقم اعشار وارد کنید.'),
        findsOneWidget,
      );
    }
    await tester.enterText(
      find.byKey(const ValueKey('catalog-min-price')),
      '20',
    );
    await tester.enterText(
      find.byKey(const ValueKey('catalog-max-price')),
      '10',
    );
    await applyFilters(tester);
    expect(find.text('حداکثر قیمت نباید کمتر از حداقل باشد.'), findsOneWidget);
    expect(repository.queries.length, 1);
    await tester.enterText(
      find.byKey(const ValueKey('catalog-min-price')),
      '۱٬۰۰۰',
    );
    await tester.enterText(
      find.byKey(const ValueKey('catalog-max-price')),
      '1,000',
    );
    await applyFilters(tester);
    expect(repository.queries.last.minPrice, 10000);
    expect(repository.queries.last.maxPrice, 10000);
  });

  testWidgets(
    'reset clears filters sort and pending search, including form controllers',
    (tester) async {
      await cubit.updateQuery(
        const ProductQuery(
          search: 'cream',
          categoryId: 'haircare',
          minPrice: 5,
          maxPrice: 99,
          sort: ProductSort.oldestFirst,
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'pending',
      );
      await tester.tap(find.byKey(const ValueKey('catalog-reset')));
      await tester.pumpAndSettle();
      expect(repository.queries.last, const ProductQuery());
      final count = repository.queries.length;
      await tester.pump(const Duration(milliseconds: 350));
      expect(repository.queries.length, count);
      expect(
        find.byKey(const ValueKey('catalog-active-category')),
        findsNothing,
      );
      await openFilters(tester);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('catalog-min-price')),
            )
            .controller
            ?.text,
        '',
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('catalog-max-price')),
            )
            .controller
            ?.text,
        '',
      );
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(
              find.byKey(const ValueKey('catalog-category')),
            )
            .initialValue,
        '',
      );
      expect(
        tester
            .widget<DropdownButtonFormField<ProductSort>>(
              find.byKey(const ValueKey('catalog-sort')),
            )
            .initialValue,
        ProductSort.newestFirst,
      );
    },
  );

  testWidgets(
    'removing active filter chips clears only their selected nullable fields',
    (tester) async {
      await cubit.updateQuery(
        const ProductQuery(
          search: 'cream',
          categoryId: 'skincare',
          minPrice: 100,
          maxPrice: 500,
          sort: ProductSort.priceDescending,
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final category = tester.widget<InputChip>(
        find.byKey(const ValueKey('catalog-active-category')),
      );
      category.onDeleted?.call();
      await tester.pumpAndSettle();
      expect(
        repository.queries.last,
        const ProductQuery(
          search: 'cream',
          minPrice: 100,
          maxPrice: 500,
          sort: ProductSort.priceDescending,
        ),
      );
      tester
          .widget<InputChip>(find.byKey(const ValueKey('catalog-active-min')))
          .onDeleted
          ?.call();
      await tester.pumpAndSettle();
      expect(repository.queries.last.minPrice, isNull);
      expect(repository.queries.last.maxPrice, 500);
      tester
          .widget<InputChip>(find.byKey(const ValueKey('catalog-active-max')))
          .onDeleted
          ?.call();
      await tester.pumpAndSettle();
      expect(repository.queries.last.maxPrice, isNull);
      expect(repository.queries.last.search, 'cream');
      expect(repository.queries.last.sort, ProductSort.priceDescending);
    },
  );

  testWidgets(
    'rapid requests ignore stale results and disposal cancels the debounce',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      repository.hold = true;
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'first',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'second',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(repository.pending.length, 2);
      repository.pending[1].complete(ProductPage(items: [], hasMore: false));
      await tester.pumpAndSettle();
      repository.pending[0].completeError(StateError('stale failure'));
      await tester.pumpAndSettle();
      expect(cubit.state.query.search, 'second');
      expect(find.text('محصولی پیدا نشد.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'never dispatch',
      );
      final count = repository.queries.length;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 350));
      expect(repository.queries.length, count);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'matching total stays stable while loaded count grows and query changes reset page two',
    (tester) async {
      repository.paginated = true;
      await cubit.loadInitial();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('22 نتیجه · 20 نمایش داده شده'), findsOneWidget);
      await cubit.loadMore();
      await tester.pumpAndSettle();
      expect(cubit.state.query.page, 2);
      expect(find.text('22 نتیجه · 22 نمایش داده شده'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-search')),
        'cream',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(repository.queries.last.page, 1);
      expect(cubit.state.products.length, 20);
      expect(find.text('22 نتیجه · 20 نمایش داده شده'), findsOneWidget);
    },
  );

  testWidgets(
    'filter form fits narrow RTL phones and dismissing drafts changes nothing',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openFilters(tester);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-min-price')),
        '500',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(repository.queries.length, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
