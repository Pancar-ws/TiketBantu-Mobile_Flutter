import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/role.dart';
import '../../domain/models/feed_query.dart';
import '../../domain/models/ticket.dart';
import '../../domain/models/user.dart' as domain;
import '../../providers.dart';
import '../feed/feed_notifier.dart';
import '../profile/my_tickets_notifier.dart';

class AdminActionState {
  const AdminActionState({
    this.isSubmitting = false,
    this.errorMessage,
  });

  final bool isSubmitting;
  final String? errorMessage;
}

class AdminNotifier extends Notifier<AdminActionState> {
  @override
  AdminActionState build() => const AdminActionState();

  void clearError() {
    if (state.errorMessage != null) {
      state = const AdminActionState();
    }
  }

  Future<domain.User?> createUser({
    required String name,
    required String email,
    String? nimNip,
    required String password,
    required Role role,
  }) async {
    state = const AdminActionState(isSubmitting: true);
    try {
      final created = await ref.read(userRepositoryProvider).createUserByAdmin(
            name: name.trim(),
            email: email.trim(),
            nimNip: nimNip?.trim().isEmpty ?? true ? null : nimNip!.trim(),
            password: password,
            role: role,
          );
      ref.invalidate(allUsersProvider);
      state = const AdminActionState(isSubmitting: false);
      return created;
    } catch (error) {
      state = AdminActionState(
        isSubmitting: false,
        errorMessage: _extractError(error),
      );
      return null;
    }
  }

  Future<bool> toggleUserActive({
    required int userId,
    required bool isActive,
  }) async {
    state = const AdminActionState(isSubmitting: true);
    try {
      final session = ref.read(sessionProvider);
      if (userId == session.userId && !isActive) {
        throw StateError('Anda tidak dapat menonaktifkan akun sendiri.');
      }
      await ref.read(userRepositoryProvider).setUserActive(
            userId: userId,
            isActive: isActive,
          );
      ref.invalidate(allUsersProvider);
      state = const AdminActionState(isSubmitting: false);
      return true;
    } catch (error) {
      state = AdminActionState(
        isSubmitting: false,
        errorMessage: _extractError(error),
      );
      return false;
    }
  }

  Future<bool> createCategory(String name) async {
    state = const AdminActionState(isSubmitting: true);
    try {
      await ref.read(ticketRepositoryProvider).createCategory(name.trim());
      ref.invalidate(categoriesProvider);
      ref.invalidate(monitoringStatsProvider);
      state = const AdminActionState(isSubmitting: false);
      return true;
    } catch (error) {
      state = AdminActionState(
        isSubmitting: false,
        errorMessage: _extractError(error),
      );
      return false;
    }
  }

  Future<bool> softDeleteCategory(int categoryId) async {
    state = const AdminActionState(isSubmitting: true);
    try {
      await ref.read(ticketRepositoryProvider).softDeleteCategory(categoryId);
      ref.invalidate(categoriesProvider);
      ref.invalidate(monitoringStatsProvider);
      ref.invalidate(feedProvider);
      state = const AdminActionState(isSubmitting: false);
      return true;
    } catch (error) {
      state = AdminActionState(
        isSubmitting: false,
        errorMessage: _extractError(error),
      );
      return false;
    }
  }

  Future<bool> softDeleteTicket(int ticketId) async {
    state = const AdminActionState(isSubmitting: true);
    try {
      await ref
          .read(ticketRepositoryProvider)
          .softDeleteTicket(ticketId: ticketId);
      ref.invalidate(feedProvider);
      ref.invalidate(monitoringStatsProvider);
      ref.invalidate(adminActiveTicketsProvider);
      ref.invalidate(myTicketsListProvider);
      state = const AdminActionState(isSubmitting: false);
      return true;
    } catch (error) {
      state = AdminActionState(
        isSubmitting: false,
        errorMessage: _extractError(error),
      );
      return false;
    }
  }

  String _extractError(Object error) {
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

final adminProvider = NotifierProvider<AdminNotifier, AdminActionState>(
  AdminNotifier.new,
);

/// Active tickets for Admin location distribution & soft-delete moderation.
final adminActiveTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  return ref.watch(ticketRepositoryProvider).getFeedPage(
        query: const FeedQuery(),
        page: 1,
        pageSize: 200,
      );
});
