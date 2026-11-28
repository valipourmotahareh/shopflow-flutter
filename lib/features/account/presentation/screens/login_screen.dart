import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/account_text.dart';
import '../../domain/demo_account.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.returnOnSuccess = false});

  final bool returnOnSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _hidePassword = true;
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  void _submit() {
    final cubit = context.read<AuthCubit>();
    if (cubit.state.operation is AuthOperationLoading) return;
    if (_formKey.currentState?.validate() ?? false) {
      FocusScope.of(context).unfocus();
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
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          current.user != null &&
          current.operation is AuthOperationSuccess &&
          (current.operation as AuthOperationSuccess).operation ==
              AuthOperation.login &&
          previous.operation != current.operation,
      listener: (context, state) {
        if (widget.returnOnSuccess &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop(true);
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text(AccountText.loginTitle)),
          body: SafeArea(
            top: false,
            child: BlocBuilder<AuthCubit, AuthState>(
              builder: (context, state) {
                final busy = state.operation is AuthOperationLoading;
                final failure = state.operation;
                return PopScope(
                  canPop: !busy,
                  child: Center(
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
                                AccountText.demoAccountTitle,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                AccountText.demoAccountDescription,
                              ),
                              const SizedBox(height: 8),
                              const SelectableText(
                                AccountText.demoCredentials(demoEmail, demoPassword),
                                textDirection: TextDirection.ltr,
                              ),
                              OutlinedButton.icon(
                                onPressed: busy
                                    ? null
                                    : () {
                                        _email.text = demoEmail;
                                        _password.text = demoPassword;
                                      },
                                icon: const Icon(Icons.science_outlined),
                                label: const Text(AccountText.useDemoAccount),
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
                                  labelText: AccountText.email,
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
                                obscureText: _hidePassword,
                                enableSuggestions: false,
                                autocorrect: false,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  suffixIcon: IconButton(
                                    tooltip: AccountText.togglePassword,
                                    onPressed: busy
                                        ? null
                                        : () => setState(
                                            () =>
                                                _hidePassword = !_hidePassword,
                                          ),
                                    icon: Icon(
                                      _hidePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                  labelText: AccountText.password,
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
                                child: Text(busy ? AccountText.signingIn : AccountText.signIn),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
