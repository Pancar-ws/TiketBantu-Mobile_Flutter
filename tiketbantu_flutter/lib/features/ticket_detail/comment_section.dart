import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/role.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/models/comment.dart';
import 'comment_notifier.dart';

/// Thread Penanganan list + lifecycle-managed comment polling.
///
/// Set [showInlineInput] to false when pairing with [StickyCommentBar] in
/// `Scaffold.bottomNavigationBar` on mobile layouts.
class CommentSection extends ConsumerStatefulWidget {
  const CommentSection({
    super.key,
    required this.ticketId,
    required this.isTicketClosed,
    this.scrollController,
    this.showInlineInput = true,
  });

  final int ticketId;
  final bool isTicketClosed;
  final ScrollController? scrollController;
  final bool showInlineInput;

  @override
  ConsumerState<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends ConsumerState<CommentSection>
    with WidgetsBindingObserver {
  final _localScrollController = ScrollController();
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
        // Header: Thread Penanganan  [N Komentar]
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Thread Penanganan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
            commentsAsync.maybeWhen(
              data: (comments) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brandIndigoSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  '${comments.length} Komentar',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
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
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: const Text(
                  'Belum ada tanggapan. Jadilah yang pertama berkomentar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.inkMuted),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) => _CommentItem(comment: comments[index]),
            );
          },
        ),

        if (widget.showInlineInput) ...[
          const SizedBox(height: AppSpacing.base),
          StickyCommentBar(
            ticketId: widget.ticketId,
            isTicketClosed: widget.isTicketClosed,
            isEmbedded: true,
            onCommentSent: _scrollToBottom,
          ),
        ],
      ],
    );
  }
}

/// Sticky bottom comment composer matching Reference Screenshots 5 & 7.
class StickyCommentBar extends ConsumerStatefulWidget {
  const StickyCommentBar({
    super.key,
    required this.ticketId,
    required this.isTicketClosed,
    this.isEmbedded = false,
    this.onCommentSent,
  });

  final int ticketId;
  final bool isTicketClosed;
  final bool isEmbedded;
  final VoidCallback? onCommentSent;

  @override
  ConsumerState<StickyCommentBar> createState() => _StickyCommentBarState();
}

class _StickyCommentBarState extends ConsumerState<StickyCommentBar> {
  final _controller = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _controller.text.trim();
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
      _controller.clear();
      if (mounted) {
        setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onCommentSent?.call();
        });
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
    final theme = Theme.of(context);
    final hasText = _controller.text.trim().isNotEmpty;

    final inner = widget.isTicketClosed
        ? Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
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
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F6FA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _controller,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 1,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Tulis tanggapan atau pembaruan...',
                      hintStyle: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 14,
                      ),
                      counterText: '',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Kirim komentar',
                child: Material(
                  color: hasText ? AppColors.primary : const Color(0xFFC5D0DC),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _isSubmitting ? null : _submitComment,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                size: 20,
                                color: AppColors.onPrimary,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );

    if (widget.isEmbedded) return inner;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            12 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: inner,
        ),
      ),
    );
  }
}

class _CommentItem extends StatelessWidget {
  const _CommentItem({required this.comment});

  final Comment comment;

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAgentOrAdmin =
        comment.authorRole == Role.agen || comment.authorRole == Role.admin;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: comment.authorName, radius: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        comment.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    if (isAgentOrAdmin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          comment.authorRole.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                _formatTime(comment.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF94A3B8),
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurface,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
