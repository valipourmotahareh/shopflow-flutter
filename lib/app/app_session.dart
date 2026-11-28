import 'dart:async';

import 'package:flutter/material.dart';

import '../core/di/app_composition_root.dart';
import '../features/account/presentation/cubit/auth_cubit.dart';
import '../features/account/presentation/screens/login_screen.dart';
import '../features/notifications/domain/entities/notification_tap.dart';

/// Owns app-scoped initialization and the account-scoped feature bindings.
final class AppSession {
  AppSession(this._compositionRoot);

  final AppCompositionRoot _compositionRoot;
  StreamSubscription<String?>? _accountChanges;
  late final Future<void> restoration;
  bool _disposed = false;

  bool get isActive => !_disposed;

  void start() {
    unawaited(_compositionRoot.cart.restore());
    unawaited(_compositionRoot.catalog.loadInitial());
    _accountChanges = _compositionRoot.auth.stream
        .map((state) => state.user?.id)
        .distinct()
        .listen((id) {
          unawaited(_compositionRoot.favorites.setUser(id));
          unawaited(_compositionRoot.notifications.setUser(id));
        });
    restoration = _compositionRoot.auth.restore();
  }

  void initializeNotifications(void Function(NotificationTap) onTap) {
    unawaited(_compositionRoot.notifications.initialize(onTap));
  }

  Future<void> dispose() async {
    _disposed = true;
    final cancellation = _accountChanges?.cancel();
    final disposal = _compositionRoot.dispose();
    if (cancellation != null) await cancellation;
    await disposal;
  }
}

/// Coalesces requests for the same login route and reports cancellation.
final class AppAuthentication {
  AppAuthentication({
    required this.auth,
    required this.restoration,
    required this.navigatorKey,
    required this.isActive,
  });

  final AuthCubit auth;
  final Future<void> restoration;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool Function() isActive;
  Future<bool>? _pendingLogin;

  bool get isLoginPending => _pendingLogin != null;

  void cancelForPublicDestination() {
    if (isLoginPending) {
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  Future<bool> authenticate() async {
    await restoration;
    if (!isActive()) return false;
    if (auth.state.user != null) return true;
    final pending = _pendingLogin;
    if (pending != null) return pending;
    final navigator = navigatorKey.currentState;
    if (navigator == null) return false;
    final future = navigator
        .push<bool>(
          MaterialPageRoute<bool>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const LoginScreen(returnOnSuccess: true),
          ),
        )
        .then((result) => result == true && auth.state.user != null);
    _pendingLogin = future;
    try {
      return await future;
    } finally {
      _pendingLogin = null;
    }
  }
}
