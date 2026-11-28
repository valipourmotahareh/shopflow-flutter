import '../../../../core/errors/app_message_code.dart';
import 'package:equatable/equatable.dart';

import '../../domain/models/product_details.dart';

sealed class ProductDetailsStatus extends Equatable {
  const ProductDetailsStatus();

  @override
  List<Object?> get props => const [];
}

final class ProductDetailsInitial extends ProductDetailsStatus {
  const ProductDetailsInitial();
}

final class ProductDetailsLoading extends ProductDetailsStatus {
  const ProductDetailsLoading();
}

final class ProductDetailsSuccess extends ProductDetailsStatus {
  const ProductDetailsSuccess(this.details);

  final ProductDetails details;

  @override
  List<Object?> get props => [details];
}

final class ProductDetailsNotFound extends ProductDetailsStatus {
  const ProductDetailsNotFound();
}

final class ProductDetailsFailure extends ProductDetailsStatus {
  const ProductDetailsFailure(this.code);

  final AppMessageCode code;

  @override
  List<Object?> get props => [code];
}
