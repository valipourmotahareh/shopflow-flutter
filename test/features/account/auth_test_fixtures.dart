import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final values = <String, Object>{};
  final control = PreferencesControl();

  @override
  Future<String?> getString(String key) async {
    control.reads++;
    if (!control.readStarted.isCompleted) control.readStarted.complete();
    await control.readGate?.future;
    if (control.failRead) throw StateError('read failed');
    final value = values[key];
    if (value == null || value is String) return value as String?;
    throw StateError('not a string');
  }

  @override
  Future<void> setString(String key, String value) => _write(() {
    values[key] = value;
  });

  @override
  Future<void> remove(String key) => _write(() {
    values.remove(key);
  });

  Future<void> _write(void Function() apply) async {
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
        if (control.commitBeforeFailure) apply();
        throw StateError('write failed');
      }
      apply();
    } finally {
      control.activeWrites--;
    }
  }

  @override
  Future<List<String>?> getStringList(String key) async {
    final value = values[key];
    if (value == null) return null;
    if (value is List<String>) return List<String>.of(value);
    throw StateError('not a string list');
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    values[key] = List<String>.of(value);
  }
}
