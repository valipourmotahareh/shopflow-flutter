import 'package:shopflow/core/errors/app_message_code.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:shopflow/features/catalog/presentation/cubit/catalog_state.dart';

// Explicit completion order makes response races deterministic without timers.
final class ControlledProductRepository implements ProductRepository {
  @override
  Future<Product?> getProductById(String id) async => null;

  final queries = <ProductQuery>[];
  final responses = <Completer<ProductPage>>[];

  @override
  Future<ProductPage> getProducts(ProductQuery query) {
    queries.add(query);
    final response = Completer<ProductPage>();
    responses.add(response);
    return response.future;
  }
}

List<Product> products(int count, {int start = 0}) => List.generate(
  count,
  (i) => Product(
    id: '${start + i}',
    name: 'Demo cream ${start + i}',
    price: 100,
    categoryId: 'skincare',
    stock: 1,
    thumbnailPath: 'assets/cream.webp',
    createdAt: DateTime.utc(2026),
  ),
);

void main() {
  late ControlledProductRepository repository;
  late CatalogCubit cubit;

  setUp(() {
    repository = ControlledProductRepository();
    cubit = CatalogCubit(repository: repository);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('initial loading emits loading then success for page one', () async {
    final emitted = <CatalogState>[];
    final subscription = cubit.stream.listen(emitted.add);
    addTearDown(subscription.cancel);
    expect(cubit.state, CatalogState());
    final items = products(20);

    final loading = cubit.loadInitial();
    expect(cubit.state.status, const CatalogLoading());
    expect(repository.queries.single, const ProductQuery(page: 1));
    repository.responses.single.complete(
      ProductPage(items: items, hasMore: true),
    );
    await loading;
    await Future<void>.delayed(Duration.zero);

    expect(emitted, [
      CatalogState(status: const CatalogLoading()),
      CatalogState(
        status: const CatalogSuccess(),
        products: items,
        hasMore: true,
        totalCount: 20,
      ),
    ]);
    expect(cubit.state.products, hasLength(20));
    expect(cubit.state.paginationStatus, const PaginationIdle());
  });

  test(
    'empty results emit empty with idle pagination and cannot load more',
    () async {
      final loading = cubit.loadInitial();
      repository.responses.single.complete(
        ProductPage(items: [], hasMore: false),
      );
      await loading;

      expect(cubit.state.status, const CatalogEmpty());
      expect(cubit.state.paginationStatus, const PaginationIdle());
      expect(cubit.state.products, isEmpty);
      await cubit.loadMore();
      expect(repository.queries, hasLength(1));
    },
  );

  test(
    'initial failure has a typed message and loadInitial retries page one',
    () async {
      final loading = cubit.loadInitial();
      repository.responses.single.completeError(
        Exception('private backend detail'),
      );
      await loading;

      expect(
        cubit.state.status,
        const CatalogFailure(AppMessageCode.catalogLoadFailed),
      );
      expect(cubit.state.paginationStatus, const PaginationIdle());
      expect(cubit.state.products, isEmpty);
      await cubit.loadMore();
      expect(repository.queries, hasLength(1));

      final retry = cubit.loadInitial();
      expect(cubit.state.status, const CatalogLoading());
      expect(repository.queries.last.page, 1);
      repository.responses.last.complete(
        ProductPage(items: products(1), hasMore: false),
      );
      await retry;
      expect(cubit.state.status, const CatalogSuccess());
    },
  );

  test(
    'pagination preserves products, rejects duplicates, appends once and stops',
    () async {
      final firstItems = products(20);
      final nextItems = products(3, start: 20);
      final initial = cubit.loadInitial();
      await cubit.loadMore();
      expect(repository.queries, hasLength(1));
      repository.responses[0].complete(
        ProductPage(items: firstItems, hasMore: true),
      );
      await initial;
      final firstState = cubit.state;

      final more = cubit.loadMore();
      expect(
        cubit.state,
        firstState.copyWith(paginationStatus: const PaginationLoading()),
      );
      await cubit.loadMore();
      expect(repository.queries, hasLength(2));
      expect(repository.queries.last.page, 2);
      repository.responses[1].complete(
        ProductPage(items: nextItems, hasMore: false),
      );
      await more;

      expect(
        cubit.state.products,
        orderedEquals([...firstItems, ...nextItems]),
      );
      expect(cubit.state.query.page, 2);
      expect(cubit.state.paginationStatus, const PaginationIdle());
      expect(cubit.state.hasMore, isFalse);
      expect(firstState.products, orderedEquals(firstItems));
      await cubit.loadMore();
      expect(repository.queries, hasLength(2));
    },
  );

  test(
    'pagination failure preserves success and retry requests the same page',
    () async {
      final initial = cubit.loadInitial();
      repository.responses[0].complete(
        ProductPage(items: products(20), hasMore: true),
      );
      await initial;
      final before = cubit.state;

      final more = cubit.loadMore();
      repository.responses[1].completeError(Exception('page failed'));
      await more;

      expect(
        cubit.state,
        before.copyWith(
          paginationStatus: const PaginationFailure(
            AppMessageCode.catalogLoadMoreFailed,
          ),
        ),
      );
      final retry = cubit.loadMore();
      expect(cubit.state.paginationStatus, const PaginationLoading());
      expect(repository.queries.last, repository.queries[1]);
      repository.responses[2].complete(
        ProductPage(items: products(2, start: 20), hasMore: false),
      );
      await retry;

      expect(cubit.state.products.map((p) => p.id).toSet(), hasLength(22));
      expect(cubit.state.products, hasLength(22));
      expect(cubit.state.query.page, 2);
      expect(cubit.state.paginationStatus, const PaginationIdle());
    },
  );

  test(
    'query changes reset products, page and pagination and forward all criteria',
    () async {
      final initial = cubit.loadInitial();
      repository.responses[0].complete(
        ProductPage(items: products(20), hasMore: true),
      );
      await initial;
      final more = cubit.loadMore();
      repository.responses[1].completeError(Exception('failed page'));
      await more;

      const changedQuery = ProductQuery(
        search: 'cream',
        categoryId: 'skin',
        minPrice: 10,
        maxPrice: 200,
        sort: ProductSort.oldestFirst,
        page: 7,
      );
      final changed = cubit.updateQuery(changedQuery);
      expect(
        cubit.state,
        CatalogState(
          status: const CatalogLoading(),
          query: changedQuery.copyWith(page: 1),
        ),
      );
      expect(repository.queries.last, changedQuery.copyWith(page: 1));
      repository.responses[2].complete(
        ProductPage(items: products(1), hasMore: false),
      );
      await changed;

      final clearedQuery = cubit.state.query.copyWith(
        clearSearch: true,
        clearCategoryId: true,
        clearMinPrice: true,
        clearMaxPrice: true,
      );
      final cleared = cubit.updateQuery(clearedQuery);
      expect(
        repository.queries.last,
        const ProductQuery(sort: ProductSort.oldestFirst),
      );
      repository.responses[3].complete(ProductPage(items: [], hasMore: false));
      await cleared;
      expect(cubit.state.status, const CatalogEmpty());
    },
  );

  for (final failOld in [false, true]) {
    test(
      'rapid queries ignore stale initial ${failOld ? 'failure' : 'success'}',
      () async {
        final oldest = cubit.loadInitial();
        final middle = cubit.updateQuery(const ProductQuery(search: 'middle'));
        final latest = cubit.updateQuery(const ProductQuery(search: 'latest'));
        repository.responses[1].complete(
          ProductPage(items: products(2), hasMore: true),
        );
        await middle;
        expect(cubit.state.status, const CatalogLoading());
        expect(cubit.state.query.search, 'latest');
        repository.responses[2].complete(
          ProductPage(items: products(1), hasMore: false),
        );
        await latest;
        final latestState = cubit.state;

        if (failOld) {
          repository.responses[0].completeError(Exception('stale'));
        } else {
          repository.responses[0].complete(
            ProductPage(items: products(20), hasMore: true),
          );
        }
        await oldest;
        expect(cubit.state, same(latestState));
      },
    );

    test(
      'stale pagination ${failOld ? 'failure' : 'success'} cannot clear a newer request',
      () async {
        final initial = cubit.loadInitial();
        repository.responses[0].complete(
          ProductPage(items: products(20), hasMore: true),
        );
        await initial;
        final oldMore = cubit.loadMore();
        final latest = cubit.updateQuery(const ProductQuery(search: 'latest'));
        repository.responses[2].complete(
          ProductPage(items: products(1, start: 100), hasMore: true),
        );
        await latest;
        final latestMore = cubit.loadMore();
        final pendingState = cubit.state;

        if (failOld) {
          repository.responses[1].completeError(Exception('old page'));
        } else {
          repository.responses[1].complete(
            ProductPage(items: products(20, start: 20), hasMore: false),
          );
        }
        await oldMore;
        expect(cubit.state, same(pendingState));
        await cubit.loadMore();
        expect(repository.queries, hasLength(4));
        repository.responses[3].complete(
          ProductPage(items: products(1, start: 101), hasMore: false),
        );
        await latestMore;
        expect(cubit.state.products.map((p) => p.id), ['100', '101']);
        expect(
          cubit.state.query,
          const ProductQuery(search: 'latest', page: 2),
        );
      },
    );

    for (final paginate in [false, true]) {
      test(
        'closure ignores pending ${paginate ? 'pagination' : 'initial'} ${failOld ? 'failure' : 'success'}',
        () async {
          var pending = cubit.loadInitial();
          if (paginate) {
            repository.responses[0].complete(
              ProductPage(items: products(20), hasMore: true),
            );
            await pending;
            pending = cubit.loadMore();
          }
          final beforeClose = cubit.state;
          await cubit.close();
          if (failOld) {
            repository.responses.last.completeError(Exception('after close'));
          } else {
            repository.responses.last.complete(
              ProductPage(items: products(1), hasMore: false),
            );
          }
          await pending;
          expect(cubit.state, same(beforeClose));
          final requestCount = repository.queries.length;
          await cubit.loadInitial();
          await cubit.updateQuery(const ProductQuery(search: 'closed'));
          await cubit.loadMore();
          expect(repository.queries, hasLength(requestCount));
        },
      );
    }
  }
}
