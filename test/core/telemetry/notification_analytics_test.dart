import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/notifications/data/sources/demo_notifications.dart';
import 'package:shopflow/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:shopflow/main.dart';

import 'telemetry_test_fixtures.dart';

void main() {
  testWidgets(
    'local receipt is once per ingestion, and rebuilds do not log opens',
    (tester) async {
      final service = RecordingAnalytics();
      final analytics = Analytics(service);
      final products = MockProductRepository(products: []);
      final favorites = MemoryFavorites();
      final auth = MemoryAuth();
      Widget app() => MyApp(
        analytics: analytics,
        productRepository: products,
        favoritesRepository: favorites,
        authRepository: auth,
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(service.recorded, [
        for (final notification in demoNotifications.where(
          (n) => n.type.name != 'account',
        ))
          {
            'name': 'notification_received',
            'parameters': {
              'notification_id': notification.id,
              'notification_type': notification.type.name,
            },
          },
      ]);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notifications-access')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(service.events.length, 2);
      service.fail = true;
      await tester.tap(find.byKey(const ValueKey('demo-product-001')));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      expect(service.recorded.last, {
        'name': 'notification_open',
        'parameters': {
          'notification_id': 'demo-product-001',
          'notification_type': 'product',
        },
      });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(service.events.length, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'general notification tracks after returning to catalog despite sync analytics failure',
    (tester) async {
      final service = RecordingAnalytics();
      await tester.pumpWidget(
        MyApp(
          analytics: Analytics(service),
          productRepository: MockProductRepository(products: []),
          favoritesRepository: MemoryFavorites(),
          authRepository: MemoryAuth(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notifications-access')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('demo-general-001')),
      );
      service.throwSynchronously = true;
      await tester.tap(find.byKey(const ValueKey('demo-general-001')));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
