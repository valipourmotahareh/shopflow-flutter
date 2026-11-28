import '../../../../core/errors/app_message_code.dart';
import 'package:equatable/equatable.dart';

import '../../domain/demo_account.dart';

sealed class AuthSessionStatus extends Equatable {
  const AuthSessionStatus();

  @override
  List<Object?> get props => const [];
}

final class AuthInitial extends AuthSessionStatus {
  const AuthInitial();
}

final class AuthRestoring extends AuthSessionStatus {
  const AuthRestoring();
}

final class AuthAnonymous extends AuthSessionStatus {
  const AuthAnonymous();
}

final class AuthAuthenticated extends AuthSessionStatus {
  const AuthAuthenticated(this.user);

  final DemoUser user;

  @override
  List<Object?> get props => [user];
}

final class AuthRestoreFailure extends AuthSessionStatus {
  const AuthRestoreFailure(this.code);

  final AppMessageCode code;

  @override
  List<Object?> get props => [code];
}

enum AuthOperation { login, logout }

sealed class AuthOperationStatus extends Equatable {
  const AuthOperationStatus();

  @override
  List<Object?> get props => const [];
}

final class AuthOperationIdle extends AuthOperationStatus {
  const AuthOperationIdle();
}

final class AuthOperationLoading extends AuthOperationStatus {
  const AuthOperationLoading(this.operation);

  final AuthOperation operation;

  @override
  List<Object?> get props => [operation];
}

final class AuthOperationSuccess extends AuthOperationStatus {
  const AuthOperationSuccess(this.operation);

  final AuthOperation operation;

  @override
  List<Object?> get props => [operation];
}

final class AuthOperationFailure extends AuthOperationStatus {
  const AuthOperationFailure(this.operation, this.code);

  final AuthOperation operation;
  final AppMessageCode code;

  @override
  List<Object?> get props => [operation, code];
}

final class AuthState extends Equatable {
  const AuthState({
    this.session = const AuthInitial(),
    this.operation = const AuthOperationIdle(),
  });

  final AuthSessionStatus session;
  final AuthOperationStatus operation;

  DemoUser? get user => switch (session) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  AuthState copyWith({
    AuthSessionStatus? session,
    AuthOperationStatus? operation,
  }) => AuthState(
    session: session ?? this.session,
    operation: operation ?? this.operation,
  );

  @override
  List<Object?> get props => [session, operation];
}
