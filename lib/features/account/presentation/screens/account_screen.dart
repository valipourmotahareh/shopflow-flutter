import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_text.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) => switch (state.session) {
      AuthAuthenticated(:final user) => ProfileScreen(user: user),
      AuthAnonymous() => const LoginScreen(),
      AuthInitial() || AuthRestoring() => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthRestoreFailure(:final message) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text(AppText.accountTitle)),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: context.read<AuthCubit>().restore,
                    child: const Text(AppText.retry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    },
  );
}
