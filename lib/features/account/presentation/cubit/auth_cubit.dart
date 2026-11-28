import '../../../../core/errors/app_message_code.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/telemetry/analytics.dart';

import '../../domain/demo_account.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

final class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository repository,
    Analytics analytics = const Analytics(),
  }) : _analytics = analytics,
       _repository = repository,
       super(const AuthState());

  final AuthRepository _repository;
  final Analytics _analytics;
  Future<void> _pending = Future<void>.value();
  bool _restored = false;
  bool _closing = false;

  Future<void> restore() => _enqueue(() async {
    await _restore();
  });

  Future<void> login({
    required String email,
    required String password,
  }) => _enqueue(() async {
    if (!_restored && !await _restore()) return;
    emit(
      state.copyWith(
        operation: const AuthOperationLoading(AuthOperation.login),
      ),
    );
    try {
      final user = await _repository.login(email: email, password: password);
      emit(
        state.copyWith(
          session: AuthAuthenticated(user),
          operation: const AuthOperationSuccess(AuthOperation.login),
        ),
      );
      _analytics.track(AnalyticsEvent.login, parameters: {'method': 'demo'});
    } on DemoLoginException catch (error) {
      emit(
        state.copyWith(
          operation: AuthOperationFailure(AuthOperation.login, error.code),
        ),
      );
    } catch (_) {
      _restored = false;
      emit(
        state.copyWith(
          operation: const AuthOperationFailure(
            AuthOperation.login,
            AppMessageCode.accountSessionSaveFailed,
          ),
        ),
      );
    }
  });

  Future<void> logout() => _enqueue(() async {
    if (!_restored && !await _restore()) return;
    emit(
      state.copyWith(
        operation: const AuthOperationLoading(AuthOperation.logout),
      ),
    );
    try {
      await _repository.logout();
      emit(
        state.copyWith(
          session: const AuthAnonymous(),
          operation: const AuthOperationSuccess(AuthOperation.logout),
        ),
      );
      _analytics.track(AnalyticsEvent.logout);
    } catch (_) {
      _restored = false;
      emit(
        state.copyWith(
          operation: const AuthOperationFailure(
            AuthOperation.logout,
            AppMessageCode.accountLogoutSaveFailed,
          ),
        ),
      );
    }
  });

  Future<void> _enqueue(Future<void> Function() action) {
    if (_closing || isClosed) return Future<void>.value();
    final result = _pending.then((_) => action());
    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<bool> _restore() async {
    _restored = false;
    emit(
      state.copyWith(
        session: const AuthRestoring(),
        operation: const AuthOperationIdle(),
      ),
    );
    try {
      final user = await _repository.restore();
      _restored = true;
      emit(
        state.copyWith(
          session: user == null
              ? const AuthAnonymous()
              : AuthAuthenticated(user),
        ),
      );
      return true;
    } catch (_) {
      emit(
        state.copyWith(
          session: const AuthRestoreFailure(
            AppMessageCode.accountSessionRestoreFailed,
          ),
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    // Finish accepted session writes before disposing the shared owner.
    await _pending;
    await super.close();
  }
}
