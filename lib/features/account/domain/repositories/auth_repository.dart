import '../demo_account.dart';

abstract interface class AuthRepository {
  Future<DemoUser?> restore();
  Future<DemoUser> login({required String email, required String password});
  Future<void> logout();
}
