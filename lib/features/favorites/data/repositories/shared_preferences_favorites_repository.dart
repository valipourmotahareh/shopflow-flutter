import 'package:shared_preferences/shared_preferences.dart';

import '../../../catalog/domain/entities/product.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../../domain/entities/favorites.dart';
import '../../domain/repositories/favorites_repository.dart';

final class SharedPreferencesFavoritesRepository
    implements FavoritesRepository {
  SharedPreferencesFavoritesRepository({
    required ProductRepository productRepository,
    SharedPreferencesAsync? preferences,
  }) : _productRepository = productRepository,
       _providedPreferences = preferences;

  static const storageKey = 'shopflow.favorites.v1';
  final ProductRepository _productRepository;
  final SharedPreferencesAsync? _providedPreferences;
  // Initialize during load/save so platform initialization errors become
  // asynchronous failures rather than breaking widget construction.
  late final SharedPreferencesAsync _preferences =
      _providedPreferences ?? SharedPreferencesAsync();

  @override
  Future<Favorites> load() async {
    final ids = await _preferences.getStringList(storageKey);
    if (ids == null) return Favorites();
    final products = <Product>[];
    for (final id in ids.toSet()) {
      if (id.isEmpty) continue;
      final product = await _productRepository.getProductById(id);
      if (product != null) products.add(product);
    }
    final favorites = Favorites(products: products);
    if (ids.length != favorites.products.length) await save(favorites);
    return favorites;
  }

  @override
  Future<void> save(Favorites favorites) async {
    await _preferences.setStringList(
      storageKey,
      favorites.products.keys.toList(),
    );
  }
}
