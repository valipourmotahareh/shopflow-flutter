import 'real_product_images.dart';
import 'benchmark_product_images.dart';

const _imageHashModulus = 65521;

String _normalizedName(String name) => name
    .replaceAll('‌', ' ')
    .replaceAll('ٔ', '')
    .replaceAll(RegExp(r'\s+'), ' ');

// Specific forms precede broader ones; this only chooses a relevant shared photo,
// never changes the synthetic product's name, category, price or stock.
const _sharedPhotoTypes = <String, List<String>>{
  'شامپو بدن': ['شامپو بدن'],
  'لوسیون بدن': ['لوسیون بدن', 'کرم دست و بدن'],
  'کرم بدن': ['کرم بدن', 'کرم دست و بدن'],
  'کرم پودر': ['سی سی کرم', 'بی بی کرم', 'دی دی کرم'],
  'مداد چشم': ['خط چشم ماژیکی', 'خط چشم'],
  'رژ لب': ['رژ لب مایع'],
  'تینت لب': ['رژ لب مایع'],
  'ماسک مو': ['ماسک مو'],
  'نرم کننده': ['نرم کننده', 'ماسک مو'],
  'شامپو': ['شامپو'],
  'ژل شست': ['ژل شست', 'فوم شستشو'],
  'ماسک': ['ماسک'],
  'کرم مرطوب': ['کرم'],
  'ضدآفتاب': ['ضدآفتاب', 'ضد آفتاب'],
  'ادو تویلت': ['پرفیوم'],
  'ادو پرفیوم': ['پرفیوم'],
  'بادی میست': ['بادی میست'],
};

// Normalize each real name once; preserve the original type priority and order.
final _normalizedDonorNames = {
  for (final entry in realImageDonorNames.entries)
    entry.key: _normalizedName(entry.value),
};

final _donorsByCategoryAndType = {
  for (final category in realCategoryDonorIds.entries)
    category.key: {
      for (final type in _sharedPhotoTypes.entries)
        type.key: _candidatesForType(category.value, type.value),
    },
};

List<String> _candidatesForType(List<String> donors, List<String> kinds) {
  for (final kind in kinds) {
    final candidates = donors
        .where((id) => (_normalizedDonorNames[id] ?? '').contains(kind))
        .toList();
    if (candidates.isNotEmpty) return List<String>.unmodifiable(candidates);
  }
  return donors;
}

int productImageOffset(String productId) => productId.codeUnits.fold<int>(
  0,
  (value, codeUnit) => (value * 31 + codeUnit) % _imageHashModulus,
);

bool hasExactProductPhotos(String productId) =>
    realProductImagePaths.containsKey(productId);

String productImageDonorId(
  String productId,
  String categoryId, {
  String? productName,
}) {
  if (hasExactProductPhotos(productId)) return productId;
  var donors =
      realCategoryDonorIds[categoryId] ??
      realCategoryDonorIds['skincare'] ??
      const <String>[];
  if (donors.isEmpty) {
    throw StateError('No validated local product photos for $categoryId');
  }
  if (productId.startsWith('synthetic-beauty-') && productName != null) {
    final name = _normalizedName(productName);
    for (final entry in _sharedPhotoTypes.entries) {
      if (!name.contains(entry.key)) continue;
      donors =
          (_donorsByCategoryAndType[categoryId] ??
              _donorsByCategoryAndType['skincare'])?[entry.key] ??
          donors;
      break;
    }
  }
  return donors[productImageOffset(productId) % donors.length];
}

List<String> productGalleryPaths(
  String productId,
  String categoryId, {
  String? productName,
}) {
  final benchmark = benchmarkGalleryPaths[productId];
  if (benchmark != null) return benchmark;
  final donor = productImageDonorId(
    productId,
    categoryId,
    productName: productName,
  );
  final images = realProductImagePaths[donor] ?? const <String>[];
  if (images.isEmpty) {
    throw StateError('Missing validated photo set for $donor');
  }
  return images;
}

String productThumbnailPath(
  String productId,
  String categoryId, {
  String? productName,
}) =>
    productGalleryPaths(productId, categoryId, productName: productName).first;

final _categoryImagePaths = {
  for (final entry in realCategoryDonorIds.entries)
    entry.key: List<String>.unmodifiable({
      for (final id in entry.value) ...?realProductImagePaths[id],
    }),
};

/// Compatibility helper for category image references; assets are stored once.
String productImagePath(String categoryId, int index) {
  final images =
      _categoryImagePaths[categoryId] ??
      _categoryImagePaths['skincare'] ??
      const <String>[];
  if (images.isEmpty) throw StateError('Missing validated category image pool');
  return images[index % images.length];
}
