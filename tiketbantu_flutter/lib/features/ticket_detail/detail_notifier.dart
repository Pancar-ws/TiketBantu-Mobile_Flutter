import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import '../feed/feed_notifier.dart';

class DetailState {
  const DetailState({
    required this.ticket,
    this.isTogglingSupport = false,
    this.isUpdatingStatus = false,
  });

  final Ticket? ticket;
  final bool isTogglingSupport;
  final bool isUpdatingStatus;

  DetailState copyWith({
    Ticket? ticket,
    bool? isTogglingSupport,
    bool? isUpdatingStatus,
  }) {
    return DetailState(
      ticket: ticket ?? this.ticket,
      isTogglingSupport: isTogglingSupport ?? this.isTogglingSupport,
      isUpdatingStatus: isUpdatingStatus ?? this.isUpdatingStatus,
    );
  }
}

class DetailNotifier extends AsyncNotifier<DetailState> {
  DetailNotifier(this.ticketId);

  final int ticketId;
  StreamSubscription<Ticket?>? _subscription;

  @override
  FutureOr<DetailState> build() async {
    final userId = ref.watch(sessionProvider.select((s) => s.userId));
    final repo = ref.watch(ticketRepositoryProvider);

    final completer = Completer<DetailState>();
    _subscription?.cancel();
    _subscription = repo.watchTicket(ticketId, currentUserId: userId).listen(
      (ticket) {
        if (!completer.isCompleted) {
          completer.complete(DetailState(ticket: ticket));
        } else {
          final current = state.value;
          state = AsyncValue.data(
            DetailState(
              ticket: ticket,
              isTogglingSupport: current?.isTogglingSupport ?? false,
              isUpdatingStatus: current?.isUpdatingStatus ?? false,
            ),
          );
          if (ticket != null) {
            ref.read(feedProvider.notifier).syncTicket(ticket);
          }
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) {
          completer.completeError(error, stack);
        } else {
          state = AsyncValue.error(error, stack);
        }
      },
    );

    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    return completer.future;
  }

  Future<void> toggleSupport() async {
    final current = state.value;
    if (current == null ||
        current.ticket == null ||
        current.isTogglingSupport) {
      return;
    }

    final session = ref.read(sessionProvider);
    if (session.role == Role.admin) {
      throw StateError('Admin tidak dapat memberikan dukungan.');
    }
    if (current.ticket!.reporterId == session.userId) {
      throw StateError('Pelapor tidak dapat mendukung aduannya sendiri.');
    }

    state = AsyncValue.data(current.copyWith(isTogglingSupport: true));
    try {
      await ref.read(ticketRepositoryProvider).toggleSupport(
            ticketId: ticketId,
            userId: session.userId,
          );
    } finally {
      final latest = state.value;
      if (latest != null) {
        state = AsyncValue.data(latest.copyWith(isTogglingSupport: false));
      }
    }
  }

  Future<void> claimTicket() async {
    final current = state.value;
    if (current == null || current.ticket == null || current.isUpdatingStatus) {
      return;
    }

    final session = ref.read(sessionProvider);
    if (session.role != Role.agen) {
      throw StateError('Hanya Agen yang dapat mengklaim aduan.');
    }

    state = AsyncValue.data(current.copyWith(isUpdatingStatus: true));
    try {
      await ref.read(ticketRepositoryProvider).claimTicket(
            ticketId: ticketId,
            agentId: session.userId,
          );
      ref.invalidate(feedProvider);
    } finally {
      final latest = state.value;
      if (latest != null) {
        state = AsyncValue.data(latest.copyWith(isUpdatingStatus: false));
      }
    }
  }

  Future<void> updateStatus(TicketStatus next) async {
    final current = state.value;
    if (current == null || current.ticket == null || current.isUpdatingStatus) {
      return;
    }

    final session = ref.read(sessionProvider);
    if (session.role != Role.agen) {
      throw StateError('Hanya Agen yang dapat mengubah status aduan.');
    }

    final ticket = current.ticket!;
    if (!ticket.status.canTransitionTo(next)) {
      throw StateError(
        'Transisi status dari ${ticket.status.label} ke ${next.label} tidak diizinkan.',
      );
    }

    state = AsyncValue.data(current.copyWith(isUpdatingStatus: true));
    try {
      await ref.read(ticketRepositoryProvider).updateStatus(
            ticketId: ticketId,
            next: next,
            agentId: session.userId,
          );
      ref.invalidate(feedProvider);
    } finally {
      final latest = state.value;
      if (latest != null) {
        state = AsyncValue.data(latest.copyWith(isUpdatingStatus: false));
      }
    }
  }
}

final detailProvider =
    AsyncNotifierProvider.family<DetailNotifier, DetailState, int>(
  DetailNotifier.new,
);
