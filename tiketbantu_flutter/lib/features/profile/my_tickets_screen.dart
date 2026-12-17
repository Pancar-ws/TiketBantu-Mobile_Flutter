import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/ticket_card.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import '../feed/feed_notifier.dart';
import 'my_tickets_notifier.dart';

class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({
    super.key,
    this.initialTab = MyTicketsTab.owned,
  });

  final MyTicketsTab initialTab;

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  late MyTicketsTab _activeTab;
  final Set<int> _togglingIds = {};

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant MyTicketsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _activeTab = widget.initialTab;
    }
  }

  List<Ticket> _filterTickets(
    List<Ticket> allTickets, {
    required int userId,
    required Role role,
  }) {
    final isAgent = role == Role.agen;
    switch (_activeTab) {
      case MyTicketsTab.owned:
        return allTickets
            .where((t) => isAgent ? t.agentId == userId : t.reporterId == userId)
            .toList();
      case MyTicketsTab.supported:
        return allTickets.where((t) => t.isSupportedByMe).toList();
      case MyTicketsTab.completed:
        return allTickets
            .where(
              (t) =>
                  t.status.isCompleted &&
                  (isAgent ? t.agentId == userId : t.reporterId == userId),
            )
            .toList();
    }
  }

  Future<void> _handleToggleSupport(int ticketId) async {
    final session = ref.read(sessionProvider);
    setState(() => _togglingIds.add(ticketId));
    try {
      await ref.read(ticketRepositoryProvider).toggleSupport(
            ticketId: ticketId,
            userId: session.userId,
          );
      ref.invalidate(myTicketsListProvider);
      ref.invalidate(userTicketStatsProvider(session.userId));
      ref.invalidate(feedProvider);
    } catch (error) {
      if (!mounted) return;
      final message = error is StateError ? error.message : error.toString();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _togglingIds.remove(ticketId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final isAgent = session.role == Role.agen;
    final ticketsAsync = ref.watch(myTicketsListProvider);

    final effectiveTab =
        (session.role == Role.admin && _activeTab == MyTicketsTab.supported)
            ? MyTicketsTab.owned
            : _activeTab;

    final currentRoute = isAgent
        ? AppRoutes.myTickets
        : effectiveTab == MyTicketsTab.supported
            ? '${AppRoutes.myTickets}?tab=supported'
            : '${AppRoutes.myTickets}?tab=owned';

    final title = isAgent
        ? 'Tugas Saya'
        : effectiveTab == MyTicketsTab.supported
            ? 'Aduan yang Didukung'
            : 'Aduan Saya';

    final subtitle = isAgent
        ? 'Daftar aduan yang Anda tangani'
        : effectiveTab == MyTicketsTab.supported
            ? 'Daftar aduan fasilitas kampus yang Anda dukung'
            : 'Pantau status aduan fasilitas yang Anda kirim';

    return AdaptiveScaffold(
      currentRoute: currentRoute,
      role: session.role,
      onNavigate: (route) => context.go(route),
      appBar: AppTopBar(
        title: title,
        subtitle: subtitle,
        showBackButton: false,
      ),
      body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.base,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  FilterPill(
                    label: isAgent ? 'Tugas Saya' : 'Aduan Saya',
                    icon: Icons.assignment_outlined,
                    selected: effectiveTab == MyTicketsTab.owned,
                    onTap: () =>
                        setState(() => _activeTab = MyTicketsTab.owned),
                  ),
                  if (session.role == Role.pelapor) ...[
                    const SizedBox(width: AppSpacing.sm),
                    FilterPill(
                      label: 'Saya Dukung',
                      icon: Icons.favorite_border_rounded,
                      selected: effectiveTab == MyTicketsTab.supported,
                      onTap: () =>
                          setState(() => _activeTab = MyTicketsTab.supported),
                    ),
                  ],
                  const SizedBox(width: AppSpacing.sm),
                  FilterPill(
                    label: 'Selesai',
                    icon: Icons.check_circle_outline_rounded,
                    selected: effectiveTab == MyTicketsTab.completed,
                    onTap: () =>
                        setState(() => _activeTab = MyTicketsTab.completed),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ticketsAsync.when(
                loading: () => const SkeletonLoading(itemCount: 4),
                error: (_, _) => ErrorState(
                  message: 'Gagal memuat daftar aduan Anda.',
                  onRetry: () => ref.invalidate(myTicketsListProvider),
                ),
                data: (allTickets) {
                  final filtered = _filterTickets(
                    allTickets,
                    userId: session.userId,
                    role: session.role,
                  );

                  if (filtered.isEmpty) {
                    return EmptyState(
                      message: _emptyMessage(
                        tab: effectiveTab,
                        isAgent: isAgent,
                      ),
                      icon: effectiveTab == MyTicketsTab.supported
                          ? Icons.favorite_border_rounded
                          : Icons.inbox_outlined,
                      actionLabel: isAgent
                          ? 'Buka Feed Aduan'
                          : (effectiveTab == MyTicketsTab.owned
                              ? 'Buat Aduan Baru'
                              : 'Lihat Feed Publik'),
                      onAction: () {
                        if (!isAgent && effectiveTab == MyTicketsTab.owned) {
                          context.go(AppRoutes.createTicket);
                        } else {
                          context.go(AppRoutes.feed);
                        }
                      },
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(myTicketsListProvider);
                      await ref.read(myTicketsListProvider.future);
                    },
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.base,
                            AppSpacing.sm,
                            AppSpacing.base,
                            116,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final ticket = filtered[index];
                            return Padding(
                              key: ValueKey(ticket.id),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: TicketCard(
                                ticket: ticket,
                                currentUserId: session.userId,
                                isAdmin: session.role == Role.admin,
                                isAgent: isAgent,
                                isSupportLoading:
                                    _togglingIds.contains(ticket.id),
                                onTap: () => context.push(
                                  AppRoutes.ticketDetailPath(ticket.id),
                                ),
                                onToggleSupport: () =>
                                    _handleToggleSupport(ticket.id),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
  }

  String _emptyMessage({
    required MyTicketsTab tab,
    required bool isAgent,
  }) {
    switch (tab) {
      case MyTicketsTab.owned:
        return isAgent
            ? 'Belum ada aduan yang Anda klaim. Pilih aduan Baru di Feed untuk mulai menangani.'
            : 'Anda belum pernah membuat aduan fasilitas.';
      case MyTicketsTab.supported:
        return 'Belum ada aduan yang Anda dukung. Tekan "Saya Juga Mengalami" di Feed untuk mendukung aduan serupa.';
      case MyTicketsTab.completed:
        return isAgent
            ? 'Belum ada tugas aduan yang Anda selesaikan.'
            : 'Belum ada aduan Anda yang berstatus Selesai atau Ditutup.';
    }
  }
}
