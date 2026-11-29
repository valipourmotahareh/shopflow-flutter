import 'package:shopflow/l10n/app_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shopflow/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:shopflow/features/notifications/data/repositories/shared_preferences_notification_repository.dart';
import 'notification_test_fixtures.dart';
import 'package:shopflow/features/notifications/domain/entities/notification_tap.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/presentation/screens/login_screen.dart';
import 'package:shopflow/features/account/presentation/screens/profile_screen.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/notifications/data/sources/demo_notifications.dart';
import 'package:shopflow/features/notifications/domain/entities/demo_notification.dart';
import 'package:shopflow/features/notifications/presentation/screens/notifications_screen.dart';

import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';
import 'package:shopflow/features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import '../account/auth_test_fixtures.dart';

class NoImages extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode manifest'));
    }
    throw FlutterError('Missing test image: $key');
  }
}

Widget app(
  MemoryPreferences preferences,
  MockProductRepository products, {
  FakeSystemNotifications? gateway,
}) => DefaultAssetBundle(
  bundle: NoImages(),
  child: ShopFlowApp(
    createCompositionRoot: (locale) => AppCompositionRoot(
      locale: locale,
      notificationRepository: SharedPreferencesNotificationRepository(
        preferences: preferences,
      ),
      notificationGateway: gateway ?? FakeSystemNotifications(),
      productRepository: products,
      favoritesRepository: SharedPreferencesFavoritesRepository(
        userId: 'test-user',
        preferences: preferences,
        productRepository: products,
      ),
      authRepository: SharedPreferencesAuthRepository(preferences: preferences),
    ),
  ),
);

Future<void> login(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('login-email')), demoEmail);
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    demoPassword,
  );
  await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
  await tester.tap(find.byKey(const ValueKey('login-submit')));
  await tester.pumpAndSettle();
}

Future<void> sendLink(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': link}),
    ),
    null,
  );
  await tester.pumpAndSettle();
}

void main() {
  late MemoryPreferences preferences;
  late MockProductRepository products;
  setUp(() async {
    preferences = MemoryPreferences();
    await seedNotificationHistory(preferences);
    products = MockProductRepository(
      products: [
        Product(
          id: 'liateam-p01-01',
          name: 'شویندهٔ نمایشی',
          price: 120000,
          categoryId: 'skincare',
          stock: 3,
          thumbnailPath: 'missing.webp',
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
  });

  test(
    'demo inbox has stable unique IDs, all types and immutable ordering',
    () {
      expect(demoNotifications.map((n) => n.id).toSet().length, 3);
      expect(
        demoNotifications.map((n) => n.type).toSet(),
        DemoNotificationType.values.toSet(),
      );
      expect(demoNotifications.first.timestamp, DateTime.utc(2026, 11, 26, 12));
      expect(() => demoNotifications.clear(), throwsUnsupportedError);
      expect(demoNotifications.first.title, isNotEmpty);
      expect(demoNotifications.first.message, isNotEmpty);
    },
  );

  testWidgets('inbox has a stable empty state', (tester) async {
    final cubit = NotificationsCubit(
      repository: SharedPreferencesNotificationRepository(
        preferences: MemoryPreferences(),
      ),
      platform: FakeSystemNotifications(),
    );
    await cubit.initialize((_) {});
    await cubit.setUser(null);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          locale: const Locale('fa'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsScreen(),
        ),
      ),
    );
    expect(find.text('اعلانی برای نمایش وجود ندارد.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
  });

  testWidgets('product notification opens details and back restores inbox', (
    tester,
  ) async {
    await tester.pumpWidget(app(preferences, products));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('notifications-access')));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('demo-product-001')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
          .productId,
      'liateam-p01-01',
    );
    expect(find.text('شویندهٔ نمایشی'), findsWidgets);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.byType(Navigator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'account notifications are hidden for guests and route to their signed-in profile',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await sendLink(tester, 'shopflow://notifications');
      expect(find.byKey(const ValueKey('demo-account-001')), findsNothing);
      await sendLink(tester, 'shopflow://profile');
      expect(find.byType(LoginScreen), findsOneWidget);
      await login(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      await sendLink(tester, 'shopflow://notifications');
      await tester.tap(find.byKey(const ValueKey('demo-account-001')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(demoUser.name), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('general notification returns to catalog', (tester) async {
    await tester.pumpWidget(app(preferences, products));
    await tester.pumpAndSettle();
    await sendLink(tester, 'shopflow://notifications');
    await tester.ensureVisible(find.byKey(const ValueKey('demo-general-001')));
    await tester.tap(find.byKey(const ValueKey('demo-general-001')));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogScreen), findsOneWidget);
  });

  testWidgets(
    'demo controls deliver independently without opening a destination',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await sendLink(tester, 'shopflow://notifications');
      await tester.tap(
        find.byKey(const ValueKey('notification-demo-controls')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('deliver-account')),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('deliver-general')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('demo-general-004')), findsOneWidget);
      expect(find.byType(ProductDetailsScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cold system product tap waits for restore, marks read and opens only one route',
    (tester) async {
      final gateway = FakeSystemNotifications()
        ..launchTap = const NotificationTap(id: 'demo-product-001');
      await tester.pumpWidget(app(preferences, products, gateway: gateway));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      expect(
        (await SharedPreferencesNotificationRepository(
          preferences: preferences,
        ).load(null)).where((n) => n.id == 'demo-product-001').single.isRead,
        isTrue,
      );
      gateway.onTap?.call(const NotificationTap(id: 'demo-product-001'));
      gateway.onTap?.call(const NotificationTap(id: 'demo-product-001'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(find.byType(Navigator), findsOneWidget);
    },
  );

  testWidgets('a pending cold tap cannot navigate after app disposal', (
    tester,
  ) async {
    preferences.control.readGate = Completer<void>();
    final gateway = FakeSystemNotifications()
      ..launchTap = const NotificationTap(id: 'demo-product-001');
    await tester.pumpWidget(app(preferences, products, gateway: gateway));
    await tester.pump();
    expect(find.text('در حال بازیابی نشست آزمایشی…'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    preferences.control.readGate?.complete();
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailsScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'private system tap resumes after login and refuses another owner',
    (tester) async {
      final gateway = FakeSystemNotifications()
        ..launchTap = const NotificationTap(
          id: 'demo-account-001',
          ownerId: 'demo-user-001',
        );
      await tester.pumpWidget(app(preferences, products, gateway: gateway));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await login(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      gateway.onTap?.call(
        const NotificationTap(id: 'demo-account-001', ownerId: 'other-user'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('این اعلان در حساب فعلی در دسترس نیست.'),
        findsOneWidget,
      );
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'warm general tap and unread badge use the shared persisted inbox',
    (tester) async {
      final gateway = FakeSystemNotifications();
      await tester.pumpWidget(app(preferences, products, gateway: gateway));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
      await sendLink(tester, 'shopflow://notifications');
      expect(find.text('2 اعلان · 2 خوانده‌نشده'), findsOneWidget);
      gateway.onTap?.call(const NotificationTap(id: 'demo-general-001'));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await sendLink(tester, 'shopflow://notifications');
      expect(find.text('2 اعلان · 1 خوانده‌نشده'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Icon && widget.semanticLabel == 'خوانده‌شده',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'warm links preserve custom URI hosts and safely handle missing or invalid targets',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await sendLink(tester, 'shopflow://products/liateam-p01-01');
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      await sendLink(tester, 'shopflow://products/missing');
      expect(find.text('محصول پیدا نشد.'), findsOneWidget);
      await sendLink(tester, 'https://untrusted.example/profile');
      expect(find.text('لینک نامعتبر'), findsOneWidget);
      await tester.tap(find.text('بازگشت به محصولات'));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(find.byType(Navigator), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final link in [
    'shopflow://products/liateam-p01-01',
    'shopflow://profile',
  ]) {
    testWidgets('cold start restores session before exposing $link', (
      tester,
    ) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = link;
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      preferences.control.readGate = Completer<void>();
      await tester.pumpWidget(app(preferences, products));
      await tester.pump();
      expect(find.text('در حال بازیابی نشست آزمایشی…'), findsOneWidget);
      preferences.control.readGate?.complete();
      await tester.pumpAndSettle();
      if (link.endsWith('profile')) {
        expect(find.byType(LoginScreen), findsOneWidget);
        await login(tester);
        expect(find.byType(ProfileScreen), findsOneWidget);
      } else {
        expect(find.byType(ProductDetailsScreen), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
