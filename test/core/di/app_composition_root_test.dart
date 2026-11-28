import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';

void main() {
  test('each app gets isolated dependencies and disposes its Cubits', () async {
    final firstRepository = MockProductRepository(products: const []);
    final secondRepository = MockProductRepository(products: const []);
    final first = AppCompositionRoot(productRepository: firstRepository);
    final second = AppCompositionRoot(productRepository: secondRepository);
    final firstCatalog = first.catalog;
    final secondCatalog = second.catalog;

    expect(first.products, same(firstRepository));
    expect(second.products, same(secondRepository));
    expect(first.catalog, same(firstCatalog));
    expect(second.catalog, same(secondCatalog));
    expect(firstCatalog, isNot(same(secondCatalog)));

    await first.dispose();
    expect(firstCatalog.isClosed, isTrue);
    await second.dispose();
    expect(secondCatalog.isClosed, isTrue);
  });
}
