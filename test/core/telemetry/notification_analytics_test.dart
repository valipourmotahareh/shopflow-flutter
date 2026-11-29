import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';

import '../../features/account/auth_test_fixtures.dart';
import '../../features/notifications/notification_test_fixtures.dart';
import 'telemetry_test_fixtures.dart';

void main() {
  for (final product in [true, false]) {
    testWidgets(
      'receipt requires delivery; explicit ${product ? 'product' : 'general'} tap survives analytics failure',
      (tester) async {
        final service = RecordingAnalytics();
        final preferences = MemoryPreferences();
        final repository = SharedPreferencesNotificationRepository(
          preferences: preferences,
        );
        final gateway = FakeSystemNotifications();
        Widget app() => ShopFlowApp(
          createCompositionRoot: (locale) => AppCompositionRoot(
            locale: locale,
            analytics: Analytics(service),
            productRepository: MockProductRepository(products: []),
            favoritesRepository: MemoryFavorites(),
            authRepository: MemoryAuth(),
            notificationRepository: repository,
            notificationGateway: gateway,
          ),
        );
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        await tester.pumpWidget(app());
        await tester.tap(find.byKey(const ValueKey('notifications-access')));
        await tester.pumpAndSettle();
        expect(service.recorded, isEmpty);
        await tester.tap(
          find.byKey(const ValueKey('notification-demo-controls')),
        );
        await tester.pumpAndSettle();
        final type = product ? 'product' : 'general';
        await tester.tap(find.byKey(ValueKey('deliver-$type')));
        await tester.pumpAndSettle();
        expect(service.recorded, [
          {
            'name': 'notification_received',
            'parameters': {
              'notification_id': 'demo-$type-001',
              'notification_type': type,
            },
          },
        ]);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        service.fail = product;
        service.throwSynchronously = !product;
        await tester.tap(find.byKey(ValueKey('demo-$type-001')));
        await tester.pumpAndSettle();
        expect(
          find.byType(product ? ProductDetailsScreen : CatalogScreen),
          findsOneWidget,
        );
        if (product) {
          expect(service.recorded.last, {
            'name': 'notification_open',
            'parameters': {
              'notification_id': 'demo-$type-001',
              'notification_type': type,
            },
          });
        }
        expect((await repository.load(null)).single.isRead, isTrue);
        final count = service.recorded.length;
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(service.recorded.length, count);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
