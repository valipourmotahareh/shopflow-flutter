import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/demo_account.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  void _submit() {
    final cubit = context.read<AuthCubit>();
    if (cubit.state.operation is AuthOperationLoading) return;
    if (_formKey.currentState?.validate() ?? false) {
      cubit.login(email: _email.text, password: _password.text);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('ورود آزمایشی')),
        body: SafeArea(
          top: false,
          child: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              final busy = state.operation is AuthOperationLoading;
              final failure = state.operation;
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'حساب نمایشی ShopFlow',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'این حساب ساختگی است و ورود به‌صورت آفلاین انجام می‌شود.',
                          ),
                          const SizedBox(height: 8),
                          const SelectableText(
                            'ایمیل: $demoEmail\nرمز عبور: $demoPassword',
                            textDirection: TextDirection.ltr,
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            key: const ValueKey('login-email'),
                            controller: _email,
                            enabled: !busy,
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'ایمیل',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                validateDemoEmail(value ?? ''),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const ValueKey('login-password'),
                            controller: _password,
                            enabled: !busy,
                            textDirection: TextDirection.ltr,
                            obscureText: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'رمز عبور',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                validateDemoPassword(value ?? ''),
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 16),
                          if (failure is AuthOperationFailure) ...[
                            Text(
                              failure.message,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          FilledButton(
                            key: const ValueKey('login-submit'),
                            onPressed: busy ? null : _submit,
                            child: Text(busy ? 'در حال ورود…' : 'ورود'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
