import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/navigation/app_destination.dart';
import 'package:shopflow/core/navigation/app_link_parser.dart';

void main() {
  test('internal and external links resolve all supported sections', () {
    for (final section in AppSection.values) {
      expect(parseAppLink('/${section.name}'), SectionDestination(section));
      expect(
        parseAppLink('shopflow://${section.name}'),
        SectionDestination(section),
      );
    }
    expect(parseAppLink('/'), const SectionDestination(AppSection.catalog));
  });

  test('product IDs are decoded once and round trip safely', () {
    const target = ProductDestination('کرم-1');
    expect(parseAppLink(target.routeName), target);
    expect(
      parseAppLink('shopflow://products/cream-1'),
      const ProductDestination('cream-1'),
    );
  });

  for (final link in [
    '',
    'not-a-link',
    'https://products/cream',
    '//profile',
    'shopflow://unknown',
    '/products',
    '/products/id/extra',
    '/products/%',
    '/products/%FF',
    '/products/%2F',
    '/products/../profile',
    '/products/%2e%2e/profile',
    'shopflow://user@profile',
    'shopflow://profile:80',
    '/profile?redirect=https://example.com',
    '/profile#fragment',
    '/products/%00',
    '/products/%5c',
    '/products/ id',
  ]) {
    test('rejects unsafe or unsupported link $link', () {
      expect(parseAppLink(link), const InvalidDestination());
    });
  }
}
