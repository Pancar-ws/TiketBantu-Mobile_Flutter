import 'package:flutter/material.dart';

import '../constants/role.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

/// Shared navigation destination metadata for BottomNav, Rail, and Drawer.
class AppNavDestination {
  const AppNavDestination({
    required this.route,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.isPrimaryCreate = false,
  });

  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isPrimaryCreate;
}

List<AppNavDestination> navDestinationsForRole(Role role) {
  return [
    const AppNavDestination(
      route: AppRoutes.feed,
      label: 'Beranda',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    if (role == Role.pelapor) ...const [
      AppNavDestination(
        route: '${AppRoutes.myTickets}?tab=owned',
        label: 'Aduan Saya',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
      ),
      AppNavDestination(
        route: AppRoutes.createTicket,
        label: 'Buat Aduan',
        icon: Icons.add_circle_outline_rounded,
        selectedIcon: Icons.add_circle_rounded,
        isPrimaryCreate: true,
      ),
      AppNavDestination(
        route: '${AppRoutes.myTickets}?tab=supported',
        label: 'Dukungan',
        icon: Icons.favorite_border_rounded,
        selectedIcon: Icons.favorite_rounded,
      ),
    ],
    if (role == Role.agen)
      const AppNavDestination(
        route: AppRoutes.myTickets,
        label: 'Tugas Saya',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
      ),
    if (role == Role.admin) ...const [
      AppNavDestination(
        route: AppRoutes.userManagement,
        label: 'Kelola',
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune_rounded,
      ),
      AppNavDestination(
        route: AppRoutes.monitoring,
        label: 'Statistik',
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights_rounded,
      ),
    ],
    const AppNavDestination(
      route: AppRoutes.profile,
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];
}

/// Floating white-glass bottom navigation bar for Compact (<600dp) layouts.
///
/// Pelapor and Admin see a raised gradient "+" create CTA; Agen does not.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentRoute,
    required this.role,
    required this.onNavigate,
  });

  final String currentRoute;
  final Role role;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final destinations = navDestinationsForRole(role);
    final regularItems =
        destinations.where((item) => !item.isPrimaryCreate).toList();
    final createItem = destinations
        .cast<AppNavDestination?>()
        .firstWhere((item) => item?.isPrimaryCreate == true, orElse: () => null);

    final splitIndex = (regularItems.length + 1) ~/ 2;
    final leftItems =
        createItem == null ? regularItems : regularItems.take(splitIndex).toList();
    final rightItems =
        createItem == null ? const <AppNavDestination>[] : regularItems.skip(splitIndex).toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.navBar),
            color: AppColors.surface.withValues(alpha: 0.96),
            border: Border.all(color: AppColors.hairline),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 6,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final item in leftItems)
                  Flexible(
                    child: _BottomNavItemTile(
                      item: item,
                      selected: currentRoute == item.route,
                      onTap: () => onNavigate(item.route),
                    ),
                  ),
                if (createItem != null)
                  _FloatingCreateButton(
                    tooltip: createItem.label,
                    onTap: () => onNavigate(createItem.route),
                  ),
                for (final item in rightItems)
                  Flexible(
                    child: _BottomNavItemTile(
                      item: item,
                      selected: currentRoute == item.route,
                      onTap: () => onNavigate(item.route),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItemTile extends StatelessWidget {
  const _BottomNavItemTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavDestination item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = selected ? AppColors.primary : AppColors.inkMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.large),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.large),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 22,
                    color: tint,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: tint,
                        ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 14 : 0,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCreateButton extends StatelessWidget {
  const _FloatingCreateButton({
    required this.tooltip,
    required this.onTap,
  });

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.24),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Icon(
                  Icons.add_rounded,
                  size: 28,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
