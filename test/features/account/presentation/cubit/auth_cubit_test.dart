import 'package:shopflow/core/errors/app_message_code.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_cubit.dart';
import 'package:shopflow/features/account/presentation/cubit/auth_state.dart';

import '../../auth_test_fixtures.dart';

void main() {
  late MemoryPreferences preferences;
  late AuthCubit cubit;
  const key = SharedPreferencesAuthRepository.sessionKey;

  setUp(() {
    preferences = MemoryPreferences();
    cubit = AuthCubit(
      repository: SharedPreferencesAuthRepository(preferences: preferences),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'restore transitions initial/restoring/authenticated with no credentials in state',
    () async {
      preferences.values[key] = demoUser.id;
      preferences.control.readGate = Completer<void>();
      expect(cubit.state, const AuthState());
      final loading = cubit.restore();
      await preferences.control.readStarted.future;
      expect(cubit.state.session, const AuthRestoring());
      preferences.control.readGate?.complete();
      await loading;
      expect(cubit.state.session, const AuthAuthenticated(demoUser));
      expect(cubit.state.user, demoUser);
    },
  );

  test(
    'login and logout change session only after their writes succeed',
    () async {
      await cubit.restore();
      preferences.control.writeGate = Completer<void>();
      final loggingIn = cubit.login(email: demoEmail, password: demoPassword);
      await preferences.control.writeStarted.future;
      expect(cubit.state.session, const AuthAnonymous());
      expect(
        cubit.state.operation,
        const AuthOperationLoading(AuthOperation.login),
      );
      preferences.control.writeGate?.complete();
      await loggingIn;
      expect(cubit.state.user, demoUser);
      expect(preferences.values[key], demoUser.id);
      await cubit.logout();
      expect(cubit.state.user, isNull);
      expect(cubit.state.session, const AuthAnonymous());
      expect(
        cubit.state.operation,
        const AuthOperationSuccess(AuthOperation.logout),
      );
      expect(preferences.values.containsKey(key), isFalse);
    },
  );

  test(
    'empty and invalid credentials report validation errors without writing',
    () async {
      await cubit.login(email: '', password: '');
      expect(
        cubit.state.operation,
        const AuthOperationFailure(
          AuthOperation.login,
          AppMessageCode.accountEmailRequired,
        ),
      );
      await cubit.login(email: demoEmail, password: 'wrong');
      expect(
        cubit.state.operation,
        const AuthOperationFailure(
          AuthOperation.login,
          AppMessageCode.accountInvalidCredentials,
        ),
      );
      expect(cubit.state.session, const AuthAnonymous());
      expect(preferences.control.writes, 0);
    },
  );

  test(
    'failed login persistence preserves anonymous status and retry can succeed',
    () async {
      preferences.control.failedWritesRemaining = 1;
      await cubit.login(email: demoEmail, password: demoPassword);
      expect(cubit.state.session, const AuthAnonymous());
      expect(
        cubit.state.operation,
        const AuthOperationFailure(
          AuthOperation.login,
          AppMessageCode.accountSessionSaveFailed,
        ),
      );
      await cubit.login(email: demoEmail, password: demoPassword);
      expect(cubit.state.user, demoUser);
      expect(preferences.control.reads, 2);
    },
  );

  test(
    'failed logout preserves the authenticated user and retries the removal',
    () async {
      await cubit.login(email: demoEmail, password: demoPassword);
      preferences.control.failedWritesRemaining = 1;
      await cubit.logout();
      expect(cubit.state.user, demoUser);
      expect(
        cubit.state.operation,
        const AuthOperationFailure(
          AuthOperation.logout,
          AppMessageCode.accountLogoutSaveFailed,
        ),
      );
      expect(preferences.values[key], demoUser.id);
      await cubit.logout();
      expect(cubit.state.session, const AuthAnonymous());
      expect(preferences.values.containsKey(key), isFalse);
    },
  );

  test(
    'failed restoration remains unknown, blocks mutation and can retry',
    () async {
      preferences.control.failRead = true;
      await cubit.login(email: demoEmail, password: demoPassword);
      expect(cubit.state.session, isA<AuthRestoreFailure>());
      expect(preferences.control.writes, 0);
      preferences.control.failRead = false;
      await cubit.restore();
      expect(cubit.state.session, const AuthAnonymous());
    },
  );

  test(
    'conflicting rapid login/logout operations are serialized in request order',
    () async {
      preferences.control.writeGate = Completer<void>();
      final operations = [
        cubit.login(email: demoEmail, password: demoPassword),
        cubit.logout(),
        cubit.login(email: demoEmail, password: demoPassword),
        cubit.logout(),
      ];
      await preferences.control.writeStarted.future;
      expect(preferences.control.writes, 1);
      preferences.control.writeGate?.complete();
      await Future.wait(operations);
      expect(cubit.state.session, const AuthAnonymous());
      expect(
        cubit.state.operation,
        const AuthOperationSuccess(AuthOperation.logout),
      );
      expect(preferences.values.containsKey(key), isFalse);
      expect(preferences.control.maxConcurrentWrites, 1);
      expect(preferences.control.writes, 4);
      expect(preferences.control.reads, 1);
    },
  );

  test('a queued restore cannot overwrite a more recent logout', () async {
    await Future.wait([
      cubit.login(email: demoEmail, password: demoPassword),
      cubit.restore(),
      cubit.logout(),
    ]);
    expect(cubit.state.session, const AuthAnonymous());
    expect(preferences.values.containsKey(key), isFalse);
  });

  test(
    'ambiguous writes report failure and re-read storage before the next action',
    () async {
      preferences.control.failedWritesRemaining = 1;
      preferences.control.commitBeforeFailure = true;
      await cubit.login(email: demoEmail, password: demoPassword);
      expect(cubit.state.session, const AuthAnonymous());
      expect(cubit.state.operation, isA<AuthOperationFailure>());
      expect(preferences.values[key], demoUser.id);
      await cubit.restore();
      expect(cubit.state.user, demoUser);

      preferences.control.failedWritesRemaining = 1;
      await cubit.logout();
      expect(cubit.state.user, demoUser);
      expect(cubit.state.operation, isA<AuthOperationFailure>());
      expect(preferences.values.containsKey(key), isFalse);
      await cubit.logout();
      expect(cubit.state.session, const AuthAnonymous());
    },
  );

  test(
    'closing finishes accepted persistence and refuses new operations',
    () async {
      preferences.control.writeGate = Completer<void>();
      final loggingIn = cubit.login(email: demoEmail, password: demoPassword);
      await preferences.control.writeStarted.future;
      final closing = cubit.close();
      await cubit.logout();
      preferences.control.writeGate?.complete();
      await loggingIn;
      await closing;
      expect(cubit.isClosed, isTrue);
      expect(preferences.values[key], demoUser.id);
      expect(preferences.control.writes, 1);
    },
  );

  test(
    'state value equality and copyWith include session and operation and can clear the user',
    () {
      const state = AuthState(session: AuthAuthenticated(demoUser));
      expect(
        state,
        AuthState(
          session: AuthAuthenticated(
            DemoUser(
              id: demoUser.id,
              name: demoUser.name,
              email: demoUser.email,
            ),
          ),
        ),
      );
      expect(state.copyWith(), state);
      expect(state.copyWith().hashCode, state.hashCode);
      expect(
        state.copyWith(
          operation: const AuthOperationLoading(AuthOperation.logout),
        ),
        isNot(state),
      );
      final loggedOut = state.copyWith(
        session: const AuthAnonymous(),
        operation: const AuthOperationIdle(),
      );
      expect(loggedOut.user, isNull);
      expect(loggedOut, isNot(state));
      expect(
        const AuthOperationFailure(
          AuthOperation.login,
          AppMessageCode.accountSessionRestoreFailed,
        ),
        isNot(
          const AuthOperationFailure(
            AuthOperation.logout,
            AppMessageCode.accountSessionRestoreFailed,
          ),
        ),
      );
      expect(
        const AuthRestoreFailure(AppMessageCode.accountSessionRestoreFailed),
        isNot(
          const AuthRestoreFailure(AppMessageCode.accountSessionSaveFailed),
        ),
      );
    },
  );
}
