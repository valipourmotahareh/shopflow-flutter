import 'dart:async';

import 'package:shopflow/core/telemetry/analytics.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/domain/repositories/auth_repository.dart';
import 'package:shopflow/features/cart/domain/entities/cart.dart';
import 'package:shopflow/features/cart/domain/repositories/cart_repository.dart';
import 'package:shopflow/features/favorites/domain/entities/favorites.dart';
import 'package:shopflow/features/favorites/domain/repositories/favorites_repository.dart';

final class RecordingAnalytics implements AnalyticsService {
  final events = <({String name, Map<String, Object> parameters})>[];
  List<Map<String, Object>> get recorded => [
    for (final event in events)
      {'name': event.name, 'parameters': event.parameters},
  ];
  bool fail = false;
  bool throwSynchronously = false;
  Completer<void>? gate;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  }) {
    if (throwSynchronously) throw StateError('analytics sync failure');
    events.add((name: name, parameters: parameters));
    return _complete();
  }

  Future<void> _complete() async {
    await gate?.future;
    if (fail) throw StateError('analytics async failure');
  }
}

final class MemoryFavorites implements FavoritesRepository {
  Favorites stored = Favorites();
  bool fail = false;
  Completer<void>? gate;
  final saving = Completer<void>();

  @override
  Future<Favorites> load() async => stored;
  @override
  Future<void> save(Favorites favorites) async {
    if (!saving.isCompleted) saving.complete();
    await gate?.future;
    if (fail) throw StateError('storage failure');
    stored = favorites;
  }
}

final class MemoryCart implements CartRepository {
  Cart stored = Cart();
  bool fail = false;
  Completer<void>? gate;
  final saving = Completer<void>();

  @override
  Future<Cart> load() async => stored;
  @override
  Future<void> save(Cart cart) async {
    if (!saving.isCompleted) saving.complete();
    await gate?.future;
    if (fail) throw StateError('storage failure');
    stored = cart;
  }
}

final class MemoryAuth implements AuthRepository {
  DemoUser? user;
  bool fail = false;
  Completer<void>? gate;
  final saving = Completer<void>();

  @override
  Future<DemoUser?> restore() async => user;
  @override
  Future<DemoUser> login({
    required String email,
    required String password,
  }) async {
    final result = authenticateDemoAccount(email: email, password: password);
    if (!saving.isCompleted) saving.complete();
    await gate?.future;
    if (fail) throw StateError('storage failure');
    return user = result;
  }

  @override
  Future<void> logout() async {
    if (fail) throw StateError('storage failure');
    user = null;
  }
}
