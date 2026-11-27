import 'package:equatable/equatable.dart';

enum AppSection {
  catalog,
  favorites,
  notifications,
  account,
  login,
  profile,
  cart,
}

sealed class AppDestination extends Equatable {
  const AppDestination();

  String get routeName;
}

final class SectionDestination extends AppDestination {
  const SectionDestination(this.section);

  final AppSection section;

  @override
  String get routeName =>
      section == AppSection.catalog ? '/' : '/${section.name}';

  @override
  List<Object?> get props => [section];
}

final class ProductDestination extends AppDestination {
  const ProductDestination(this.productId);

  final String productId;

  @override
  String get routeName => '/products/${Uri.encodeComponent(productId)}';

  @override
  List<Object?> get props => [productId];
}

final class InvalidDestination extends AppDestination {
  const InvalidDestination();

  @override
  String get routeName => '/invalid-link';

  @override
  List<Object?> get props => const [];
}
