import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/catalog_text.dart';
import '../../../../core/telemetry/analytics.dart';

import '../../domain/models/product_details.dart';
import 'product_details_status.dart';

final class ProductDetailsCubit extends Cubit<ProductDetailsStatus> {
  ProductDetailsCubit({
    required Future<ProductDetails?> Function(String productId) loadDetails,
    Analytics analytics = const Analytics(),
  }) : _analytics = analytics,
       _loadDetails = loadDetails,
       super(const ProductDetailsInitial());

  final Future<ProductDetails?> Function(String productId) _loadDetails;
  final Analytics _analytics;
  final Set<String> _viewedProducts = {};
  int _requestVersion = 0;

  Future<void> load(String productId) async {
    if (isClosed) return;
    final version = ++_requestVersion;
    emit(const ProductDetailsLoading());
    try {
      final details = await _loadDetails(productId);
      if (isClosed || version != _requestVersion) return;
      emit(
        details == null
            ? const ProductDetailsNotFound()
            : ProductDetailsSuccess(details),
      );
      if (details != null && _viewedProducts.add(details.product.id)) {
        _analytics.track(
          AnalyticsEvent.productView,
          parameters: {'product_id': details.product.id},
        );
      }
    } catch (_) {
      if (isClosed || version != _requestVersion) return;
      emit(
        const ProductDetailsFailure(
          CatalogText.detailsFailed,
        ),
      );
    }
  }
}
