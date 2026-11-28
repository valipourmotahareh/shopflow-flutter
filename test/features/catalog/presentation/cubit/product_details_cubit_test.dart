import 'package:shopflow/core/errors/app_message_code.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_details.dart';
import 'package:shopflow/features/catalog/presentation/cubit/product_details_cubit.dart';
import 'package:shopflow/features/catalog/presentation/cubit/product_details_status.dart';

ProductDetails details() => ProductDetails(
  product: Product(
    id: 'cream',
    name: 'کرم',
    price: 100,
    categoryId: 'skincare',
    stock: 1,
    thumbnailPath: 'assets/cream.webp',
    createdAt: DateTime.utc(2026),
  ),
  description: 'شرح نمایشی',
  categoryName: 'مراقبت پوست',
  specifications: {'نوع': 'نمایشی'},
  images: const [
    ProductImageReference(
      id: '1',
      assetPath: 'assets/cream.webp',
      label: 'تصویر اول',
    ),
  ],
);

void main() {
  test(
    'load transitions from initial through loading to successful details',
    () async {
      final response = Completer<ProductDetails?>();
      final cubit = ProductDetailsCubit(
        loadDetails: (id) {
          expect(id, 'cream');
          return response.future;
        },
      );
      addTearDown(cubit.close);
      expect(cubit.state, const ProductDetailsInitial());

      final loading = cubit.load('cream');
      expect(cubit.state, const ProductDetailsLoading());
      final result = details();
      response.complete(result);
      await loading;
      expect(cubit.state, ProductDetailsSuccess(result));
    },
  );

  test('null lookup emits explicit not-found status', () async {
    final cubit = ProductDetailsCubit(loadDetails: (_) async => null);
    addTearDown(cubit.close);
    await cubit.load('missing');
    expect(cubit.state, const ProductDetailsNotFound());
  });

  test('failure exposes a typed message and retry can succeed', () async {
    var calls = 0;
    final cubit = ProductDetailsCubit(
      loadDetails: (_) async {
        if (++calls == 1) throw StateError('lookup failed');
        return details();
      },
    );
    addTearDown(cubit.close);
    await cubit.load('cream');
    expect(
      cubit.state,
      const ProductDetailsFailure(AppMessageCode.catalogDetailsFailed),
    );
    await cubit.load('cream');
    expect(cubit.state, ProductDetailsSuccess(details()));
    expect(calls, 2);
  });

  for (final failOld in [false, true]) {
    test(
      'a stale ${failOld ? 'failure' : 'success'} cannot overwrite the current product',
      () async {
        final old = Completer<ProductDetails?>();
        final cubit = ProductDetailsCubit(
          loadDetails: (id) => id == 'old' ? old.future : Future.value(null),
        );
        addTearDown(cubit.close);
        final first = cubit.load('old');
        await cubit.load('missing');
        if (failOld) {
          old.completeError(StateError('stale'));
        } else {
          old.complete(details());
        }
        await first;
        expect(cubit.state, const ProductDetailsNotFound());
      },
    );

    test(
      'completion after close ignores ${failOld ? 'failure' : 'success'}',
      () async {
        final response = Completer<ProductDetails?>();
        var calls = 0;
        final cubit = ProductDetailsCubit(
          loadDetails: (_) {
            calls++;
            return response.future;
          },
        );
        final loading = cubit.load('cream');
        await cubit.close();
        if (failOld) {
          response.completeError(StateError('closed'));
        } else {
          response.complete(details());
        }
        await loading;
        await cubit.load('cream');
        expect(calls, 1);
        expect(cubit.state, const ProductDetailsLoading());
      },
    );
  }
}
