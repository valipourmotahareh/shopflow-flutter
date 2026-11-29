import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_cubit.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_state.dart';
import 'package:shopflow/features/account/presentation/screens/login_screen.dart';
import 'package:shopflow/features/account/presentation/screens/profile_screen.dart';
import 'package:shopflow/features/catalog/data/repositories/mock_product_repository.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:shopflow/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:shopflow/features/catalog/presentation/widgets/product_card.dart';
import 'package:shopflow/features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'package:shopflow/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:shopflow/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:shopflow/core/di/app_composition_root.dart';
import 'package:shopflow/main.dart';

import '../auth_test_fixtures.dart';

class NoImages extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{}) ??
          (throw StateError('Could not encode manifest'));
    }
    throw FlutterError('No images in auth tests: $key');
  }
}

Widget app(MemoryPreferences preferences, MockProductRepository products) =>
    DefaultAssetBundle(
      bundle: NoImages(),
      child: ShopFlowApp(
        createCompositionRoot: (locale) => AppCompositionRoot(
          locale: locale,
          productRepository: products,
          favoritesRepository: SharedPreferencesFavoritesRepository(
            userId: 'demo-user-001',
            preferences: preferences,
            productRepository: products,
          ),
          authRepository: SharedPreferencesAuthRepository(
            preferences: preferences,
          ),
        ),
      ),
    );

Future<void> login(
  WidgetTester tester, {
  String password = demoPassword,
}) async {
  await tester.enterText(find.byKey(const ValueKey('login-email')), demoEmail);
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    password,
  );
  await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
  await tester.tap(find.byKey(const ValueKey('login-submit')));
  await tester.pumpAndSettle();
}

void main() {
  late MemoryPreferences preferences;
  late MockProductRepository products;
  const key = SharedPreferencesAuthRepository.sessionKey;

  setUp(() {
    preferences = MemoryPreferences();
    products = MockProductRepository(
      products: [
        Product(
          id: 'cream',
          name: 'کرم نمایشی',
          price: 100000,
          categoryId: 'skincare',
          stock: 3,
          thumbnailPath: 'assets/cream.webp',
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
  });

  testWidgets(
    'startup displays splash until the session restoration completes',
    (tester) async {
      preferences.values[key] = demoUser.id;
      preferences.control.readGate = Completer<void>();
      await tester.pumpWidget(app(preferences, products));
      await tester.pump();
      expect(find.text('در حال بازیابی نشست آزمایشی…'), findsOneWidget);
      expect(find.byType(CatalogScreen), findsNothing);
      expect(find.byKey(const ValueKey('account-access')), findsNothing);

      preferences.control.readGate?.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      final shared = tester
          .element(find.byType(CatalogScreen))
          .read<AuthCubit>();
      expect(shared.state.user, demoUser);
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(
        tester.element(find.byType(ProfileScreen)).read<AuthCubit>(),
        same(shared),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'login validates empty inputs and invalid credentials then shows profile',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('ایمیل: $demoEmail\nرمز عبور: $demoPassword'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('ایمیل را وارد کنید.'), findsOneWidget);
      expect(find.text('رمز عبور را وارد کنید.'), findsOneWidget);
      expect(preferences.control.writes, 0);
      await login(tester, password: 'wrong');
      expect(
        find.text('ایمیل یا رمز عبور آزمایشی نادرست است.'),
        findsOneWidget,
      );
      expect(find.byType(ProfileScreen), findsNothing);

      await login(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(demoUser.name), findsOneWidget);
      expect(find.text(demoEmail), findsOneWidget);
      expect(preferences.values[key], demoUser.id);
      expect(preferences.values.values, isNot(contains(demoPassword)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'logout preserves Cart/Favorites and existing navigation and shared Cubits',
    (tester) async {
      preferences.values['shopflow.cart.v1'] = '{"cream":2}';
      preferences.values[SharedPreferencesFavoritesRepository.storageKeyForUser(
        demoUser.id,
      )] = [
        'cream',
      ];
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(CatalogScreen));
      final auth = context.read<AuthCubit>();
      final favorites = context.read<FavoritesCubit>();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      await login(tester);
      await tester.tap(find.byKey(const ValueKey('logout-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(auth.state.session, const AuthAnonymous());
      expect(preferences.values['shopflow.cart.v1'], '{"cream":2}');
      expect(
        preferences
            .values[SharedPreferencesFavoritesRepository.storageKeyForUser(
          demoUser.id,
        )],
        ['cream'],
      );
      expect(favorites.state.isFavorite('cream'), isFalse);
      expect(preferences.values.containsKey(key), isFalse);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      expect(
        tester.element(find.byType(ProductDetailsScreen)).read<AuthCubit>(),
        same(auth),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-favorites')));
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesScreen), findsOneWidget);
      expect(
        tester.element(find.byType(FavoritesScreen)).read<FavoritesCubit>(),
        same(favorites),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a new app instance restores the persisted session and opens profile directly',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      final original = tester
          .element(find.byType(CatalogScreen))
          .read<AuthCubit>();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      await login(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();

      final restored = tester
          .element(find.byType(CatalogScreen))
          .read<AuthCubit>();
      expect(restored, isNot(same(original)));
      expect(original.isClosed, isTrue);
      expect(restored.state.user, demoUser);
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed login persistence stays on login and a retry can succeed',
    (tester) async {
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      preferences.control.failedWritesRemaining = 1;
      await login(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('ذخیرهٔ نشست انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(preferences.values.containsKey(key), isFalse);
      await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed logout keeps the profile visible until removal succeeds',
    (tester) async {
      preferences.values[key] = demoUser.id;
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      preferences.control.failedWritesRemaining = 1;
      await tester.tap(find.byKey(const ValueKey('logout-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(
        find.text('خروج از حساب ذخیره نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(preferences.values[key], demoUser.id);
      await tester.tap(find.byKey(const ValueKey('logout-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(preferences.values.containsKey(key), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'restore failure remains explicit while public browsing and retry stay available',
    (tester) async {
      preferences.control.failRead = true;
      await tester.pumpWidget(app(preferences, products));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);
      expect(
        find.text('بازیابی نشست آزمایشی انجام نشد. دوباره تلاش کنید.'),
        findsOneWidget,
      );
      expect(
        tester
            .element(find.byType(CatalogScreen))
            .read<AuthCubit>()
            .state
            .session,
        isA<AuthRestoreFailure>(),
      );
      preferences.control.failRead = false;
      await tester.tap(find.text('بازیابی نشست'));
      await tester.pumpAndSettle();
      expect(
        find.text('بازیابی نشست آزمایشی انجام نشد. دوباره تلاش کنید.'),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('account-access')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
