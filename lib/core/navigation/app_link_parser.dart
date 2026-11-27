import 'app_destination.dart';

/// Accepts internal paths and `shopflow://products/<id>` or section links.
/// External web hosts, redirects, query parameters and fragments are unsupported.
AppDestination parseAppLink(String input) {
  final value = input.trim();
  if (value.isEmpty ||
      value.length > 2048 ||
      RegExp(r'[\x00-\x1f\x7f\\]').hasMatch(value) ||
      RegExp(r'%(?![0-9a-fA-F]{2})').hasMatch(value)) {
    return const InvalidDestination();
  }

  try {
    // Reject dot segments before Uri normalizes them away.
    if (value.split('/').any((part) {
      final decoded = Uri.decodeComponent(part);
      return decoded == '.' || decoded == '..';
    })) {
      return const InvalidDestination();
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty) {
      return const InvalidDestination();
    }
    final List<String> segments;
    if (uri.scheme.isEmpty) {
      if (uri.hasAuthority || !value.startsWith('/')) {
        return const InvalidDestination();
      }
      segments = uri.pathSegments;
    } else {
      if (uri.scheme != 'shopflow' || uri.host.isEmpty) {
        return const InvalidDestination();
      }
      segments = [uri.host, ...uri.pathSegments];
    }

    if (segments.any(
      (segment) =>
          segment.isEmpty ||
          segment.trim() != segment ||
          segment == '.' ||
          segment == '..' ||
          RegExp(r'[\x00-\x1f\x7f/\\]').hasMatch(segment),
    )) {
      return const InvalidDestination();
    }
    return switch (segments) {
      [] || ['catalog'] => const SectionDestination(AppSection.catalog),
      ['cart'] => const SectionDestination(AppSection.cart),
      ['favorites'] => const SectionDestination(AppSection.favorites),
      ['notifications'] => const SectionDestination(AppSection.notifications),
      ['account'] => const SectionDestination(AppSection.account),
      ['login'] => const SectionDestination(AppSection.login),
      ['profile'] => const SectionDestination(AppSection.profile),
      ['products', final productId] => ProductDestination(productId),
      _ => const InvalidDestination(),
    };
  } on FormatException {
    return const InvalidDestination();
  }
}
