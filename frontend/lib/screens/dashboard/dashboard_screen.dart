import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_strings.dart';
import '../../models/dashboard_summary.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/global_refresh_mixin.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/monthly_charts_section.dart';
import '../../widgets/page_header.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/transaction_table.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with GlobalRefreshMixin<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final isAdmin = context.read<AuthProvider>().isAdmin;
        context.read<DashboardProvider>().load(includeMonthlyStats: isAdmin);
      }
    });
  }

  @override
  Future<void> onGlobalRefresh() {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return context.read<DashboardProvider>().refresh(
      includeMonthlyStats: isAdmin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final s = AppStrings.of(context);
    final summary = provider.summary;

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 700 ? 16 : 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1500),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: s.navDashboard,
                subtitle: s.dashboardSubtitle,
                actions: [
                  OutlinedButton.icon(
                    onPressed: provider.loading
                        ? null
                        : () => provider.refresh(includeMonthlyStats: isAdmin),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(s.refresh),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go('/inventory'),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.dashboardStockAction),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (provider.loading && summary != null)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (summary == null && provider.loading)
                const SectionCard(child: LoadingState())
              else if (summary == null && provider.error != null)
                SectionCard(
                  child: ErrorState(
                    message: provider.error!,
                    onRetry: provider.load,
                  ),
                )
              else if (summary != null) ...[
                if (provider.error != null) ...[
                  _ErrorBanner(
                    message: provider.error!,
                    onRetry: provider.load,
                  ),
                  const SizedBox(height: 16),
                ],
                if (summary.lowStockProducts > 0 ||
                    summary.outOfStockProducts > 0) ...[
                  _StockAlertBanner(summary: summary),
                  const SizedBox(height: 16),
                ],
                _StatsGrid(summary: summary),
                if (isAdmin) ...[
                  const SizedBox(height: 20),
                  MonthlyChartsSection(
                    stats: provider.monthlyStats,
                    selectedMonths: provider.selectedMonths,
                    loading: provider.loadingMonthly,
                    error: provider.monthlyError,
                    onMonthsChanged: (months) => provider.load(
                      includeMonthlyStats: true,
                      months: months,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SectionCard(
                  title: s.recentTransactions,
                  subtitle: s.recentTransactionsSub,
                  trailing: TextButton.icon(
                    onPressed: () => context.go('/inventory'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: Text(s.viewAll),
                  ),
                  flush: true,
                  child: summary.recentTransactions.isEmpty
                      ? EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: s.noTransactionsTitle,
                          message: s.noTransactionsMessage,
                        )
                      : TransactionTable(
                          transactions: summary.recentTransactions,
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1280
            ? 5
            : width >= 920
            ? 3
            : width >= 600
            ? 2
            : 1;
        const spacing = 14.0;
        final cardWidth = (width - spacing * (columns - 1)) / columns;

        final cards = [
          StatCard(
            label: s.statActiveProducts,
            value: AppFormatters.number(summary.totalActiveProducts),
            icon: Icons.inventory_2_outlined,
            color: AppColors.primary,
            iconBgColor: AppColors.primarySoft,
            subtitle: s.statActiveProductsSub,
            onTap: () => context.go('/products'),
          ),
          StatCard(
            label: s.statTotalUnits,
            value: AppFormatters.number(summary.totalUnitsInStock),
            icon: Icons.warehouse_outlined,
            color: AppColors.secondary,
            iconBgColor: AppColors.secondarySoft,
            subtitle: s.statTotalUnitsSub,
            onTap: () => context.go('/inventory'),
          ),
          StatCard(
            label: s.statInventoryValue,
            value: AppFormatters.currency(summary.inventoryValue),
            icon: Icons.payments_outlined,
            color: AppColors.skyAccent,
            iconBgColor: AppColors.skySoft,
            subtitle: s.statInventoryValueSub,
            onTap: () => context.go('/products'),
          ),
          StatCard(
            label: s.statLowStock,
            value: AppFormatters.number(summary.lowStockProducts),
            icon: Icons.warning_amber_rounded,
            color: AppColors.warning,
            iconBgColor: AppColors.warningBgTint,
            subtitle: s.statLowStockSub,
            subtitleBadgeBg: AppColors.warningBgTint,
            subtitleBadgeColor: AppColors.warningTextDark,
            onTap: () => context.go('/products'),
          ),
          StatCard(
            label: s.statOutOfStock,
            value: AppFormatters.number(summary.outOfStockProducts),
            icon: Icons.error_outline_rounded,
            color: AppColors.danger,
            iconBgColor: AppColors.dangerBgTint,
            subtitle: s.statOutOfStockSub,
            subtitleBadgeBg: AppColors.dangerBgTint,
            subtitleBadgeColor: AppColors.dangerTextDark,
            onTap: () => context.go('/products'),
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}

class _StockAlertBanner extends StatelessWidget {
  const _StockAlertBanner({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warningBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            color: AppColors.warning,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s.stockAlertMessage(
                summary.lowStockProducts,
                summary.outOfStockProducts,
              ),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.warning,
              side: const BorderSide(color: AppColors.warningBorder),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            onPressed: () => context.go('/products'),
            child: Text(s.viewProducts),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.22)),
        boxShadow: AppColors.cardShadowSubtle,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(s.retry)),
        ],
      ),
    );
  }
}
