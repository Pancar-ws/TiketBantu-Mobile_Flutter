import 'package:flutter/material.dart';

import '../constants/role.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';
import 'app_background.dart';
import 'app_bottom_nav_bar.dart';

/// Material 3 window size classes defined in DESIGN_TiketBantu.md.
enum AppWindowSize {
  compact,
  medium,
  expanded;

  static AppWindowSize fromWidth(double width) {
    if (width >= 840) return AppWindowSize.expanded;
    if (width >= 600) return AppWindowSize.medium;
    return AppWindowSize.compact;
  }
}

/// Adaptive scaffold switching seamlessly across Material 3 breakpoints:
/// - Compact (<600dp): floating Campus Glass bottom navigation bar
/// - Medium (600-839dp): NavigationRail (80dp)
/// - Expanded (>=840dp): permanent NavigationDrawer (256dp)
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.currentRoute,
    required this.role,
    required this.onNavigate,
    required this.body,
    this.appBar,
    this.endDrawer,
    this.showNavigation = true,
  });

  final String currentRoute;
  final Role role;
  final ValueChanged<String> onNavigate;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? endDrawer;
  final bool showNavigation;

  @override
  Widget build(BuildContext context) {
    final destinations = navDestinationsForRole(role);
    final selectedIndex = destinations.indexWhere((d) => d.route == currentRoute);
    final safeIndex = selectedIndex >= 0 ? selectedIndex : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final windowSize = AppWindowSize.fromWidth(constraints.maxWidth);

        if (!showNavigation || windowSize == AppWindowSize.compact) {
          return Scaffold(
            backgroundColor: AppColors.background,
            extendBody: showNavigation,
            appBar: appBar,
            endDrawer: endDrawer,
            body: AppBackground(child: body),
            bottomNavigationBar: showNavigation
                ? AppBottomNavBar(
                    currentRoute: currentRoute,
                    role: role,
                    onNavigate: onNavigate,
                  )
                : null,
          );
        }

        if (windowSize == AppWindowSize.medium) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: appBar,
            endDrawer: endDrawer,
            body: AppBackground(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: safeIndex,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primaryContainer,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (index) =>
                        onNavigate(destinations[index].route),
                    destinations: [
                      for (final item in destinations)
                        NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(
                            item.selectedIcon,
                            color: AppColors.primary,
                          ),
                          label: Text(item.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.hairline,
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          );
        }

        // Expanded (>= 840dp): Permanent NavigationDrawer
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: appBar,
          endDrawer: endDrawer,
          body: AppBackground(
            child: Row(
              children: [
                SizedBox(
                  width: 256,
                  child: NavigationDrawer(
                    selectedIndex: safeIndex,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primaryContainer,
                    onDestinationSelected: (index) =>
                        onNavigate(destinations[index].route),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: AppColors.ctaGradient,
                                ),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.small),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.confirmation_number_outlined,
                                size: 18,
                                color: AppColors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TiketBantu',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    role.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(
                        height: 1,
                        indent: AppSpacing.base,
                        endIndent: AppSpacing.base,
                        color: AppColors.hairline,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final item in destinations)
                        NavigationDrawerDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(
                            item.selectedIcon,
                            color: AppColors.primary,
                          ),
                          label: Text(item.label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.hairline,
                ),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 2-column adaptive dashboard wrapper for Medium (>=600dp) and Expanded (>=840dp).
///
/// Renders [primary] alone on Compact screens (<600dp) unless
/// [showSecondaryOnCompact] is enabled.
class ResponsiveDashboardLayout extends StatelessWidget {
  const ResponsiveDashboardLayout({
    super.key,
    required this.primary,
    this.secondary,
    this.showSecondaryOnCompact = false,
    this.spacing = AppSpacing.lg,
  });

  final Widget primary;
  final Widget? secondary;
  final bool showSecondaryOnCompact;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final windowSize = AppWindowSize.fromWidth(viewportWidth);

    return LayoutBuilder(
      builder: (context, constraints) {
        final canFitTwoColumns = constraints.maxWidth >= 480;

        if (secondary == null ||
            windowSize == AppWindowSize.compact ||
            !canFitTwoColumns) {
          if (secondary != null && showSecondaryOnCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                secondary!,
                SizedBox(height: spacing),
                Expanded(child: primary),
              ],
            );
          }
          return primary;
        }

        final sidebarWidth =
            windowSize == AppWindowSize.expanded ? 300.0 : 240.0;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: primary),
            SizedBox(width: spacing),
            SizedBox(
              width: sidebarWidth,
              child: secondary,
            ),
          ],
        );
      },
    );
  }
}
