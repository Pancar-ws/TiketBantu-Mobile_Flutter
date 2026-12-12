import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/user.dart';
import '../../providers.dart';

class AuthState {
  const AuthState({
    this.isLoading = false,
    this.errorMessage,
  });

  final bool isLoading;
  final String? errorMessage;

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<User?> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final userRepo = ref.read(userRepositoryProvider);
      final user = await userRepo.login(
        email: email.trim(),
        password: password,
      );
      await ref.read(sessionProvider.notifier).setAuthenticatedUser(user);
      state = const AuthState(isLoading: false);
      return user;
    } catch (error) {
      final message = _extractErrorMessage(error);
      state = AuthState(isLoading: false, errorMessage: message);
      return null;
    }
  }

  Future<User?> registerPelapor({
    required String name,
    required String email,
    String? nimNip,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final userRepo = ref.read(userRepositoryProvider);
      final user = await userRepo.registerPelapor(
        name: name.trim(),
        email: email.trim(),
        nimNip: nimNip?.trim().isEmpty ?? true ? null : nimNip!.trim(),
        password: password,
      );
      state = const AuthState(isLoading: false);
      return user;
    } catch (error) {
      final message = _extractErrorMessage(error);
      state = AuthState(isLoading: false, errorMessage: message);
      return null;
    }
  }

  String _extractErrorMessage(Object error) {
    if (error is ArgumentError && error.message != null) {
      return error.message.toString();
    }
    if (error is StateError) {
      return error.message;
    }
    final raw = error.toString();
    for (final prefix in [
      'Bad state: ',
      'Invalid argument(s): ',
      'Exception: ',
    ]) {
      if (raw.startsWith(prefix)) {
        return raw.substring(prefix.length);
      }
    }
    return raw.isEmpty ? 'Terjadi kesalahan. Silakan coba lagi.' : raw;
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
