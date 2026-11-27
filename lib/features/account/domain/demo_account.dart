import 'package:equatable/equatable.dart';

final class DemoUser extends Equatable {
  const DemoUser({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  @override
  List<Object?> get props => [id, name, email];
}

/// Public, fictional credentials for the offline demo only. Never persist the
/// password; this is not a production authentication or credential store.
const demoEmail = 'demo@shopflow.example';
const demoPassword = 'ShopFlowDemo123!';
const demoUser = DemoUser(
  id: 'demo-user-001',
  name: 'کاربر نمایشی شاپ‌فلو',
  email: demoEmail,
);

final class DemoLoginException implements Exception {
  const DemoLoginException(this.message);

  final String message;
}

String? validateDemoEmail(String email) {
  if (email.trim().isEmpty) return 'ایمیل را وارد کنید.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())) {
    return 'یک ایمیل معتبر وارد کنید.';
  }
  return null;
}

String? validateDemoPassword(String password) =>
    password.trim().isEmpty ? 'رمز عبور را وارد کنید.' : null;

DemoUser authenticateDemoAccount({
  required String email,
  required String password,
}) {
  final inputError = validateDemoEmail(email) ?? validateDemoPassword(password);
  if (inputError != null) throw DemoLoginException(inputError);
  if (email.trim().toLowerCase() != demoEmail || password != demoPassword) {
    throw const DemoLoginException('ایمیل یا رمز عبور آزمایشی نادرست است.');
  }
  return demoUser;
}
