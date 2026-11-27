import '../entities/favorites.dart';

abstract interface class FavoritesRepository {
  Future<Favorites> load();
  Future<void> save(Favorites favorites);
}
