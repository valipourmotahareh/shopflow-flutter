import 'real_product_images.dart';

/// Existing synthetic IDs remain valid for persisted cart/favorites entries.
const benchmarkGalleryCounts = <String, int>{
  'synthetic-beauty-009817': 100,
  'synthetic-beauty-009818': 200,
  'synthetic-beauty-009819': 300,
};

const benchmarkProductNames = <String, String>{
  'synthetic-beauty-009817': 'آزمون گالری ۱۰۰ عکس — محصولات متفاوت (Benchmark)',
  'synthetic-beauty-009818': 'آزمون گالری ۲۰۰ عکس — محصولات متفاوت (Benchmark)',
  'synthetic-beauty-009819': 'آزمون گالری ۳۰۰ عکس — محصولات متفاوت (Benchmark)',
};

final _distinctPaths = {
  for (final paths in realProductImagePaths.values) ...paths,
}.toList()..sort();

/// These are cross-product test datasets, never a branded product's gallery.
final benchmarkGalleryPaths = Map<String, List<String>>.unmodifiable({
  for (final entry in benchmarkGalleryCounts.entries)
    entry.key: _benchmarkPaths(entry.value),
});

List<String> _benchmarkPaths(int count) {
  if (_distinctPaths.length < count) {
    throw StateError('Not enough distinct local photographs for benchmark');
  }
  return List<String>.unmodifiable(_distinctPaths.take(count));
}
