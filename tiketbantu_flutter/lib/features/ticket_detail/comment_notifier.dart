import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/comment.dart';
import '../../providers.dart';

class CommentNotifier extends AsyncNotifier<List<Comment>> {
  CommentNotifier(this.ticketId);

  final int ticketId;
  StreamSubscription<List<Comment>>? _subscription;
  Timer? _pollingTimer;

  bool get hasActivePollingTimer => _pollingTimer?.isActive ?? false;

  @override
  FutureOr<List<Comment>> build() async {
    final repo = ref.watch(commentRepositoryProvider);
    final completer = Completer<List<Comment>>();

    _subscription?.cancel();
    _subscription = repo.watchComments(ticketId).listen(
      (comments) {
        if (!completer.isCompleted) {
          completer.complete(comments);
        } else {
          state = AsyncValue.data(comments);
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

    startPolling();

    ref.onDispose(() {
      stopPolling();
      _subscription?.cancel();
      _subscription = null;
    });

    return completer.future;
  }

  void startPolling({Duration interval = const Duration(seconds: 5)}) {
    if (_pollingTimer?.isActive ?? false) return;
    _pollingTimer = Timer.periodic(interval, (_) {
      pollNow();
    });
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> pollNow() async {
    try {
      final latest = await ref.read(commentRepositoryProvider).getComments(ticketId);
      final current = state.value;
      if (current == null || !_areSameComments(current, latest)) {
        state = AsyncValue.data(latest);
      }
    } catch (_) {
      // Keep existing state on transient polling failure
    }
  }

  Future<void> addComment(String body) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Komentar tidak boleh kosong.');
    }
    if (trimmed.length > 500) {
      throw ArgumentError('Komentar maksimal 500 karakter.');
    }

    final userId = ref.read(sessionProvider).userId;
    await ref.read(commentRepositoryProvider).addComment(
          ticketId: ticketId,
          userId: userId,
          body: trimmed,
        );
    await pollNow();
  }

  bool _areSameComments(List<Comment> a, List<Comment> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].content != b[i].content) {
        return false;
      }
    }
    return true;
  }
}

final commentProvider =
    AsyncNotifierProvider.family<CommentNotifier, List<Comment>, int>(
  CommentNotifier.new,
);
