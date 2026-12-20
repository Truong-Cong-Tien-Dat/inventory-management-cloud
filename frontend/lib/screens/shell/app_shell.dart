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

  String _subtitle(AppStrings s, List<_NavItem> items) {
    if (widget.location.startsWith('/products/')) {
      return s.navProductDetailSubtitle;
    }
    return items[_selectedIndex].subtitle;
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
      body: Row(
        children: [
          _Sidebar(
            items: items,
            selectedIndex: _selectedIndex,
            onSelect: (index) => _navigate(items, index),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  title: _title(s, items),
                  subtitle: _subtitle(s, items),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTablet(AppStrings s, List<_NavItem> items) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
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
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  title: _title(s, items),
                  subtitle: _subtitle(s, items),
                  compact: true,
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobile(AppStrings s, List<_NavItem> items) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 42,
        titleSpacing: 4,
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
        width: 286,
        child: SafeArea(
          child: Column(
            children: [
              const _Brand(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
      body: widget.child,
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
      width: 252,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const _Brand(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Row(
        children: [
          const _BrandIcon(size: 44),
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
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.secondary],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(
        Icons.inventory_2_rounded,
        color: Colors.white,
        size: size * 0.52,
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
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
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 21,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user != null) ...[
              Row(
                children: [
                  Icon(
                    user.isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.badge_outlined,
                    size: 15,
                    color: user.isAdmin ? AppColors.primary : AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.userDisplayName(user.fullName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                user.isAdmin ? s.roleFooterAdmin : s.roleFooterStaff,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: user.isAdmin ? AppColors.primary : AppColors.success,
                ),
              ),
              const Divider(height: 16),
            ],
            Row(
              children: [
                const Icon(
                  Icons.storage_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.liveData,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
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
  const _TopBar({
    required this.title,
    required this.subtitle,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 19),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const LocaleToggleButton(),
          const SizedBox(width: 8),
          _AdminAuthChip(compact: compact),
          const SizedBox(width: 6),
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
      icon: Icon(Icons.refresh_rounded, size: compact ? 19 : 20),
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
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 6 : (compact ? 8 : 10),
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: roleColor.withValues(alpha: 0.28)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.badge_outlined,
                    size: mobile ? 13 : 14,
                    color: roleColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    roleLabel,
                    style: TextStyle(
                      fontSize: mobile ? 10.5 : 11,
                      fontWeight: FontWeight.w700,
                      color: roleColor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: mobile ? 4 : 6),
            Tooltip(
              message: s.logoutTooltip(user.username),
              child: InkWell(
                key: const Key('shell-logout-button'),
                borderRadius: BorderRadius.circular(999),
                onTap: auth.busy
                    ? null
                    : () async {
                        context.read<DashboardProvider>().clear();
                        await auth.logout();
                      },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: mobile ? 6 : (compact ? 8 : 10),
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: mobile ? 13 : 14,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        mobile ? s.logoutCompact : s.logout,
                        style: TextStyle(
                          fontSize: mobile ? 10.5 : 11,
                          fontWeight: FontWeight.w700,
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
              padding: EdgeInsets.symmetric(
                horizontal: iconOnly ? 6 : (compact ? 8 : 10),
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.18)),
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
                    const SizedBox(width: 6),
                    Text(
                      compact ? shortLabel : label,
                      style: TextStyle(
                        fontSize: 11,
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
