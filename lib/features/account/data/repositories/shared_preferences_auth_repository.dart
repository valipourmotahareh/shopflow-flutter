import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/demo_account.dart';
import '../../domain/repositories/auth_repository.dart';

final class SharedPreferencesAuthRepository implements AuthRepository {
  SharedPreferencesAuthRepository({SharedPreferencesAsync? preferences})
    : _providedPreferences = preferences;

  static const sessionKey = 'shopflow.session.demo-user-id.v1';
  final SharedPreferencesAsync? _providedPreferences;
  late final SharedPreferencesAsync _preferences =
      _providedPreferences ?? SharedPreferencesAsync();

  @override
  Future<DemoUser?> restore() async {
    final userId = await _preferences.getString(sessionKey);
    if (userId == demoUser.id) return demoUser;
    if (userId != null) await _preferences.remove(sessionKey);
    return null;
  }

  @override
  Future<DemoUser> login({
    required String email,
    required String password,
  }) async {
    final user = authenticateDemoAccount(email: email, password: password);
    await _preferences.setString(sessionKey, user.id);
    return user;
  }

  @override
  Future<void> logout() async {
    // Never clear preferences globally: Cart and Favorites outlive the demo session.
    await _preferences.remove(sessionKey);
  }
}
