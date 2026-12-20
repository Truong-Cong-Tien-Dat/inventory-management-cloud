import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/global_refresh_controller.dart';
import '../../providers/health_provider.dart';
import '../../widgets/locale_toggle_button.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  List<_NavItem> _buildItems(AppStrings s) => [
    _NavItem(
      label: s.navDashboard,
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      route: '/',
      subtitle: s.navDashboardSubtitle,
    ),
    _NavItem(
      label: s.navProducts,
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
      route: '/products',
      subtitle: s.navProductsSubtitle,
    ),
    _NavItem(
      label: s.navInventory,
      icon: Icons.swap_vert_rounded,
      selectedIcon: Icons.swap_vert_rounded,
      route: '/inventory',
      subtitle: s.navInventorySubtitle,
    ),
    _NavItem(
      label: s.navCategories,
      icon: Icons.category_outlined,
      selectedIcon: Icons.category_rounded,
      route: '/categories',
      subtitle: s.navCategoriesSubtitle,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HealthProvider>().check();
      context.read<CategoryProvider>().load();
    });
  }

  int get _selectedIndex {
    final path = widget.location;
    if (path == '/') return 0;
    if (path.startsWith('/products')) return 1;
    if (path.startsWith('/inventory')) return 2;
    if (path.startsWith('/categories')) return 3;
    return 0;
  }

  String _title(AppStrings s, List<_NavItem> items) {
    if (widget.location.startsWith('/products/')) return s.navProductDetail;
    return items[_selectedIndex].label;
  }

  void _navigate(List<_NavItem> items, int index) {
    final route = items[index].route;
    if (widget.location != route) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final items = _buildItems(s);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 1024) return _buildDesktop(s, items);
        if (width >= 600) return _buildTablet(s, items);
        return _buildMobile(s, items);
      },
    );
  }

  Widget _buildDesktop(AppStrings s, List<_NavItem> items) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          _Sidebar(
            items: items,
            selectedIndex: _selectedIndex,
            onSelect: (index) => _navigate(items, index),
          ),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child: ColoredBox(
              color: AppColors.background,
              child: Column(
                children: [
                  _TopBar(title: _title(s, items)),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTablet(AppStrings s, List<_NavItem> items) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: AppColors.surface,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => _navigate(items, index),
            labelType: NavigationRailLabelType.all,
            groupAlignment: -0.85,
            leading: const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 16),
              child: _BrandIcon(size: 40),
            ),
            destinations: [
              for (final item in items)
                NavigationRailDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: Text(item.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child: ColoredBox(
              color: AppColors.background,
              child: Column(
                children: [
                  _TopBar(title: _title(s, items), compact: true),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobile(AppStrings s, List<_NavItem> items) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leadingWidth: 42,
        titleSpacing: 4,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: ColoredBox(
            color: AppColors.border,
            child: SizedBox(height: 1, width: double.infinity),
          ),
        ),
        title: Text(
          _title(s, items),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: const [
          LocaleToggleButton(compact: true),
          SizedBox(width: 4),
          _AdminAuthChip(compact: true, mobile: true),
          SizedBox(width: 4),
          _ConnectionChip(compact: true, iconOnly: true),
          _RefreshButton(compact: true),
          SizedBox(width: 2),
        ],
      ),
      drawer: Drawer(
        width: 276,
        backgroundColor: AppColors.surface,
        child: SafeArea(
          child: Column(
            children: [
              const _Brand(),
              const Divider(color: AppColors.border, height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                  children: [
                    const _NavSectionLabel(),
                    for (var index = 0; index < items.length; index++)
                      _SidebarItem(
                        item: items[index],
                        selected: index == _selectedIndex,
                        onTap: () {
                          Navigator.of(context).pop();
                          _navigate(items, index);
                        },
                      ),
                  ],
                ),
              ),
              const _SidebarFooter(),
            ],
          ),
        ),
      ),
      body: ColoredBox(
        color: AppColors.background,
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
    required this.subtitle,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
  final String subtitle;
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      color: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            const _Brand(),
            const Divider(color: AppColors.border, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                children: [
                  const _NavSectionLabel(),
                  for (var index = 0; index < items.length; index++)
                    _SidebarItem(
                      item: items[index],
                      selected: index == selectedIndex,
                      onTap: () => onSelect(index),
                    ),
                ],
              ),
            ),
            const _SidebarFooter(),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Row(
        children: [
          const _BrandIcon(size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  s.appSubtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandIcon extends StatelessWidget {
  const _BrandIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: Icon(
        Icons.inventory_2_rounded,
        color: Colors.white,
        size: size * 0.54,
      ),
    );
  }
}

class _NavSectionLabel extends StatelessWidget {
  const _NavSectionLabel();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Text(
        s.navSectionLabel,
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: AppColors.surfaceMuted,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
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

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final s = AppStrings.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user != null) ...[
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: user.isAdmin
                          ? AppColors.primarySoft
                          : AppColors.successSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      user.isAdmin
                          ? Icons.admin_panel_settings_outlined
                          : Icons.badge_outlined,
                      size: 15,
                      color: user.isAdmin
                          ? AppColors.primary
                          : AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.userDisplayName(user.fullName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          user.isAdmin ? s.roleFooterAdmin : s.roleFooterStaff,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: user.isAdmin
                                ? AppColors.primary
                                : AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 16, color: AppColors.border),
            ],
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    s.liveData,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            const Text(
              'PostgreSQL • REST API',
              style: TextStyle(fontSize: 10, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.compact = false});

  final String title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const LocaleToggleButton(),
          const SizedBox(width: 8),
          _AdminAuthChip(compact: compact),
          const SizedBox(width: 8),
          const _ConnectionChip(),
          const SizedBox(width: 4),
          const _RefreshButton(),
        ],
      ),
    );
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return IconButton(
      tooltip: s.refreshTooltip,
      padding: compact ? EdgeInsets.zero : null,
      constraints: compact
          ? const BoxConstraints.tightFor(width: 32, height: 32)
          : null,
      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      onPressed: () => context.read<GlobalRefreshController>().refresh(),
      icon: Icon(Icons.refresh_rounded, size: compact ? 19 : 19),
    );
  }
}

class _AdminAuthChip extends StatelessWidget {
  const _AdminAuthChip({this.compact = false, this.mobile = false});

  final bool compact;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        if (user == null) {
          return const SizedBox.shrink();
        }

        final isAdmin = user.isAdmin;
        final roleColor = isAdmin ? AppColors.primary : AppColors.success;
        final roleLabel = mobile
            ? (isAdmin ? s.roleAdminShort : s.roleStaffShort)
            : compact
            ? (isAdmin ? s.roleAdminShort : s.roleStaffShort)
            : '${s.userDisplayName(user.fullName)} • ${isAdmin ? s.roleAdminShort : s.roleStaffShortDesktop}';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const Key('shell-user-role-badge'),
              height: mobile ? null : 36,
              alignment: mobile ? null : Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 6 : (compact ? 10 : 12),
                vertical: mobile ? 5 : 0,
              ),
              decoration: BoxDecoration(
                color: isAdmin ? AppColors.primarySoft : AppColors.successSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isAdmin
                      ? AppColors.primarySoftStrong
                      : roleColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.badge_outlined,
                    size: mobile ? 13 : 16,
                    color: roleColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    roleLabel,
                    style: TextStyle(
                      fontSize: mobile ? 10.5 : 13.5,
                      fontWeight: FontWeight.w600,
                      color: roleColor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: mobile ? 4 : 8),
            Tooltip(
              message: s.logoutTooltip(user.username),
              child: InkWell(
                key: const Key('shell-logout-button'),
                borderRadius: BorderRadius.circular(8),
                onTap: auth.busy
                    ? null
                    : () async {
                        context.read<DashboardProvider>().clear();
                        await auth.logout();
                      },
                child: Container(
                  height: mobile ? null : 36,
                  alignment: mobile ? null : Alignment.center,
                  padding: EdgeInsets.symmetric(
                    horizontal: mobile ? 6 : (compact ? 10 : 12),
                    vertical: mobile ? 5 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: mobile ? 13 : 16,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        mobile ? s.logoutCompact : s.logout,
                        style: TextStyle(
                          fontSize: mobile ? 10.5 : 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ConnectionChip extends StatelessWidget {
  const _ConnectionChip({this.compact = false, this.iconOnly = false});

  final bool compact;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Consumer<HealthProvider>(
      builder: (context, health, _) {
        final online = health.online;
        final color = health.checking
            ? AppColors.textMuted
            : online == true
            ? AppColors.success
            : online == false
            ? AppColors.danger
            : AppColors.textMuted;
        final label = health.checking
            ? s.apiChecking
            : online == true
            ? s.apiOnline
            : online == false
            ? s.apiOffline
            : s.apiNotChecked;
        final shortLabel = health.checking
            ? '...'
            : online == true
            ? s.apiShortOnline
            : online == false
            ? s.apiShortOffline
            : s.apiShortOnline;

        return Tooltip(
          message: s.apiCheckTooltip,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: health.checking ? null : health.check,
            child: Container(
              height: iconOnly ? null : 36,
              alignment: iconOnly ? null : Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: iconOnly ? 6 : (compact ? 10 : 12),
                vertical: iconOnly ? 6 : 0,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!iconOnly) ...[
                    const SizedBox(width: 7),
                    Text(
                      compact ? shortLabel : label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
