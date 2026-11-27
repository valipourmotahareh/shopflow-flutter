import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopflow/features/account/domain/demo_account.dart';
import 'package:shopflow/features/account/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopflow/features/catalog/domain/entities/product.dart';
import 'package:shopflow/features/catalog/domain/models/product_page.dart';
import 'package:shopflow/features/catalog/domain/models/product_query.dart';
import 'package:shopflow/features/catalog/domain/repositories/product_repository.dart';

Product favoriteProduct(String id, {int stock = 3, int price = 1234567}) =>
    Product(
      id: id,
      name: 'محصول نمایشی $id',
      price: price,
      categoryId: 'skincare',
      stock: stock,
      thumbnailPath: 'assets/$id.webp',
      createdAt: DateTime.utc(2026),
    );

class PreferencesControl {
  bool failRead = false;
  int failedWritesRemaining = 0;
  bool commitBeforeFailure = false;
  int reads = 0;
  int writes = 0;
  int activeWrites = 0;
  int maxConcurrentWrites = 0;
  Completer<void>? readGate;
  Completer<void>? writeGate;
  final readStarted = Completer<void>();
  final writeStarted = Completer<void>();
}

class MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final values = <String, List<String>>{};
  final control = PreferencesControl();

  @override
  Future<List<String>?> getStringList(String key) async {
    control.reads++;
    if (!control.readStarted.isCompleted) control.readStarted.complete();
    await control.readGate?.future;
    if (control.failRead) throw StateError('read failed');
    final value = values[key];
    return value == null ? null : List<String>.of(value);
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    control.writes++;
    control.activeWrites++;
    if (control.activeWrites > control.maxConcurrentWrites) {
      control.maxConcurrentWrites = control.activeWrites;
    }
    if (!control.writeStarted.isCompleted) control.writeStarted.complete();
    try {
      await control.writeGate?.future;
      if (control.failedWritesRemaining > 0) {
        control.failedWritesRemaining--;
        if (control.commitBeforeFailure) values[key] = List<String>.of(value);
        throw StateError('write failed');
      }
      values[key] = List<String>.of(value);
    } finally {
      control.activeWrites--;
    }
  }
}

final class LookupOnlyProductRepository implements ProductRepository {
  LookupOnlyProductRepository(List<Product> products)
    : productsById = {for (final product in products) product.id: product};

  final Map<String, Product> productsById;
  final requestedIds = <String>[];
  bool failLookup = false;

  @override
  Future<Product?> getProductById(String id) async {
    requestedIds.add(id);
    if (failLookup) throw StateError('lookup failed');
    return productsById[id];
  }

  @override
  Future<ProductPage> getProducts(ProductQuery query) =>
      throw StateError('Favorites must not query catalog pages');
}

class SignedInDemoRepository implements AuthRepository {
  @override
  Future<DemoUser?> restore() async => demoUser;
  @override
  Future<DemoUser> login({
    required String email,
    required String password,
  }) async => authenticateDemoAccount(email: email, password: password);
  @override
  Future<void> logout() async {}
}
