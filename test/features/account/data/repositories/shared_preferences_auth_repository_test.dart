import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';

import '../../auth_test_fixtures.dart';

void main() {
  late MemoryPreferences preferences;
  late SharedPreferencesAuthRepository repository;
  const key = SharedPreferencesAuthRepository.sessionKey;

  setUp(() {
    preferences = MemoryPreferences();
    repository = SharedPreferencesAuthRepository(preferences: preferences);
  });

  test(
    'fresh preferences restore an anonymous session without writing',
    () async {
      expect(await repository.restore(), isNull);
      expect(preferences.control.writes, 0);
    },
  );

  test(
    'valid fictional credentials persist only the non-sensitive user ID',
    () async {
      final user = await repository.login(
        email: '  DEMO@SHOPFLOW.EXAMPLE ',
        password: demoPassword,
      );
      expect(user, demoUser);
      expect(preferences.values, {key: demoUser.id});
      expect(preferences.values.values, isNot(contains(demoPassword)));
      expect(await repository.restore(), demoUser);
    },
  );

  const invalidInputs = [
    (email: '', password: demoPassword, message: 'ایمیل را وارد کنید.'),
    (email: demoEmail, password: '', message: 'رمز عبور را وارد کنید.'),
    (email: demoEmail, password: '   ', message: 'رمز عبور را وارد کنید.'),
    (
      email: 'not-an-email',
      password: demoPassword,
      message: 'یک ایمیل معتبر وارد کنید.',
    ),
    (
      email: demoEmail,
      password: 'wrong',
      message: 'ایمیل یا رمز عبور آزمایشی نادرست است.',
    ),
    (
      email: 'other@shopflow.example',
      password: demoPassword,
      message: 'ایمیل یا رمز عبور آزمایشی نادرست است.',
    ),
    (
      email: demoEmail,
      password: ' $demoPassword ',
      message: 'ایمیل یا رمز عبور آزمایشی نادرست است.',
    ),
  ];
  for (var index = 0; index < invalidInputs.length; index++) {
    final input = invalidInputs[index];
    test(
      'invalid input case $index produces a clear error without persisting',
      () async {
        await expectLater(
          repository.login(email: input.email, password: input.password),
          throwsA(
            isA<DemoLoginException>().having(
              (error) => error.message,
              'message',
              input.message,
            ),
          ),
        );
        expect(preferences.values, isEmpty);
        expect(preferences.control.writes, 0);
      },
    );
  }

  test('a new repository restores a previously persisted session', () async {
    await repository.login(email: demoEmail, password: demoPassword);
    final restarted = SharedPreferencesAuthRepository(preferences: preferences);
    expect(await restarted.restore(), demoUser);
  });

  test(
    'logout removes only the session and preserves Cart/Favorites preferences',
    () async {
      preferences.values['shopflow.cart.v1'] = '{"cream":2}';
      preferences.values['shopflow.favorites.v1'] = ['cream'];
      await repository.login(email: demoEmail, password: demoPassword);
      await repository.logout();
      expect(preferences.values, {
        'shopflow.cart.v1': '{"cream":2}',
        'shopflow.favorites.v1': ['cream'],
      });
      expect(await repository.restore(), isNull);
    },
  );

  test(
    'unknown stored IDs are discarded rather than accepted as authenticated',
    () async {
      preferences.values[key] = 'unknown-user';
      expect(await repository.restore(), isNull);
      expect(preferences.values.containsKey(key), isFalse);
    },
  );

  test(
    'read and unknown-ID cleanup failures do not return a successful restore',
    () async {
      preferences.control.failRead = true;
      await expectLater(repository.restore(), throwsStateError);
      preferences.control.failRead = false;
      preferences.values[key] = 'unknown-user';
      preferences.control.failedWritesRemaining = 1;
      await expectLater(repository.restore(), throwsStateError);
      expect(preferences.values[key], 'unknown-user');
    },
  );

  test(
    'failed login write and logout removal propagate without claiming success',
    () async {
      preferences.control.failedWritesRemaining = 1;
      await expectLater(
        repository.login(email: demoEmail, password: demoPassword),
        throwsStateError,
      );
      expect(preferences.values, isEmpty);
      await repository.login(email: demoEmail, password: demoPassword);
      preferences.control.failedWritesRemaining = 1;
      await expectLater(repository.logout(), throwsStateError);
      expect(preferences.values[key], demoUser.id);
    },
  );
}
