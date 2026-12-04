import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/role.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/models/comment.dart';
import 'comment_notifier.dart';

class CommentSection extends ConsumerStatefulWidget {
  const CommentSection({
    super.key,
    required this.ticketId,
    required this.isTicketClosed,
    this.scrollController,
  });

  final int ticketId;
  final bool isTicketClosed;
  final ScrollController? scrollController;

  @override
  ConsumerState<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends ConsumerState<CommentSection>
    with WidgetsBindingObserver {
  final _commentController = TextEditingController();
  final _localScrollController = ScrollController();
  bool _isSubmitting = false;
  bool _showNewCommentBanner = false;
  int _lastKnownCount = 0;

  ScrollController get _effectiveScrollController =>
      widget.scrollController ?? _localScrollController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _commentController.dispose();
    _localScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(commentProvider(widget.ticketId).notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      notifier.stopPolling();
    } else if (state == AppLifecycleState.resumed) {
      notifier.startPolling();
      notifier.pollNow();
    }
  }

  bool _isNearBottom() {
    if (!_effectiveScrollController.hasClients) return true;
    final pos = _effectiveScrollController.position;
    return pos.pixels >= pos.maxScrollExtent - 80;
  }

  void _scrollToBottom() {
    if (!_effectiveScrollController.hasClients) return;
    _effectiveScrollController.animateTo(
      _effectiveScrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    setState(() => _showNewCommentBanner = false);
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar tidak boleh kosong.')),
      );
      return;
    }
    if (text.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar maksimal 500 karakter.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(commentProvider(widget.ticketId).notifier)
          .addComment(text);
      _commentController.clear();
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengirim komentar.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentProvider(widget.ticketId));
    final theme = Theme.of(context);

    ref.listen<AsyncValue<List<Comment>>>(
      commentProvider(widget.ticketId),
      (previous, next) {
        final prevLen = previous?.value?.length ?? 0;
        final nextLen = next.value?.length ?? 0;
        if (_lastKnownCount > 0 && nextLen > prevLen && !_isNearBottom()) {
          setState(() => _showNewCommentBanner = true);
        }
        _lastKnownCount = nextLen;
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Diskusi & Komentar',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            commentsAsync.maybeWhen(
              data: (comments) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  '${comments.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        if (_showNewCommentBanner) ...[
          Center(
            child: ActionChip(
              avatar: const Icon(
                Icons.arrow_downward_rounded,
                size: 16,
                color: AppColors.primary,
              ),
              label: const Text('Komentar baru'),
              backgroundColor: AppColors.primaryContainer,
              onPressed: _scrollToBottom,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        commentsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => ErrorState(
            message: 'Gagal memuat komentar.',
            onRetry: () =>
                ref.read(commentProvider(widget.ticketId).notifier).pollNow(),
          ),
          data: (comments) {
            if (comments.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Text(
                    'Belum ada komentar. Jadilah yang pertama berkomentar.',
                    style: TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, index) => _CommentItem(comment: comments[index]),
            );
          },
        ),
        const SizedBox(height: AppSpacing.base),

        // Comment Input or Locked Banner (FR-3.6.7)
        if (widget.isTicketClosed)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.small),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Aduan sudah selesai, komentar ditutup.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      maxLength: 500,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Tulis komentar (maks. 500 karakter)...',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: FilledButton.icon(
                      onPressed: _isSubmitting ? null : _submitComment,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Kirim'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _commentController,
                builder: (_, value, _) => Text(
                  '${value.text.length}/500',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: value.text.length > 500
                        ? AppColors.error
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _CommentItem extends StatelessWidget {
  const _CommentItem({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAgentOrAdmin =
        comment.authorRole == Role.agen || comment.authorRole == Role.admin;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: comment.authorName, radius: 14),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        comment.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isAgentOrAdmin
                            ? AppColors.secondaryContainer
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        comment.authorRole.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isAgentOrAdmin
                              ? AppColors.onSecondaryContainer
                              : AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                DateFormatter.relativeTime(comment.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            comment.content,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
