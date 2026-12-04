import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/monthly_stats.dart';
import 'section_card.dart';

class MonthlyChartsSection extends StatelessWidget {
  const MonthlyChartsSection({
    super.key,
    required this.stats,
    required this.selectedMonths,
    required this.loading,
    this.error,
    required this.onMonthsChanged,
  });

  static const Key sectionKey = Key('admin-monthly-charts');
  static const Key movementsChartKey = Key('monthly-movements-chart');
  static const Key revenueChartKey = Key('monthly-revenue-chart');

  final MonthlyStats? stats;
  final int selectedMonths;
  final bool loading;
  final String? error;
  final ValueChanged<int> onMonthsChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: sectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thống kê theo tháng (Admin)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Biểu đồ số lượt nhập/xuất kho và doanh số ước tính từ giao dịch xuất kho.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 3, label: Text('3 tháng')),
                ButtonSegment(value: 6, label: Text('6 tháng')),
                ButtonSegment(value: 12, label: Text('12 tháng')),
              ],
              selected: {selectedMonths},
              onSelectionChanged: loading
                  ? null
                  : (selection) => onMonthsChanged(selection.first),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (error != null)
          SectionCard(
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          )
        else if (stats == null && loading)
          const SectionCard(
            child: SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (stats != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 960;
              final movementsCard = SectionCard(
                title: 'Đơn nhập – xuất kho theo tháng',
                subtitle: 'So sánh số phiếu nhập kho và xuất kho mỗi tháng.',
                trailing: const _LegendRow(
                  items: [
                    _LegendItem(label: 'Nhập kho', color: AppColors.success),
                    _LegendItem(label: 'Xuất kho', color: AppColors.warning),
                  ],
                ),
                child: _MovementsBarChart(
                  key: movementsChartKey,
                  items: stats!.items,
                ),
              );
              final revenueCard = SectionCard(
                title: 'Doanh số xuất kho theo tháng',
                subtitle: 'Tổng giá trị xuất kho (số lượng xuất × đơn giá).',
                trailing: const _LegendRow(
                  items: [
                    _LegendItem(label: 'Doanh số (VNĐ)', color: AppColors.primary),
                  ],
                ),
                child: _RevenueBarChart(
                  key: revenueChartKey,
                  items: stats!.items,
                ),
              );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: movementsCard),
                    const SizedBox(width: 16),
                    Expanded(child: revenueCard),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  movementsCard,
                  const SizedBox(height: 16),
                  revenueCard,
                ],
              );
            },
          ),
      ],
    );
  }
}

class _LegendItem {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.items});

  final List<_LegendItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _MovementsBarChart extends StatelessWidget {
  const _MovementsBarChart({super.key, required this.items});

  final List<MonthlyStatPoint> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('Chưa có dữ liệu theo tháng.')),
      );
    }

    final maxOrders = math.max(
      1,
      items.fold<int>(
        0,
        (best, item) => math.max(best, math.max(item.inOrders, item.outOrders)),
      ),
    );
    const maxBarHeight = 148.0;

    return SizedBox(
      height: 215,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in items)
            Expanded(
              child: Tooltip(
                message:
                    '${item.shortLabel}\n'
                    'Nhập: ${item.inOrders} phiếu (${AppFormatters.number(item.inUnits)} SP)\n'
                    'Xuất: ${item.outOrders} phiếu (${AppFormatters.number(item.outUnits)} SP)',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _BarColumn(
                            valueLabel: '${item.inOrders}',
                            height: (item.inOrders / maxOrders) * maxBarHeight,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          _BarColumn(
                            valueLabel: '${item.outOrders}',
                            height: (item.outOrders / maxOrders) * maxBarHeight,
                            color: AppColors.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Divider(height: 1),
                      const SizedBox(height: 6),
                      Text(
                        item.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RevenueBarChart extends StatelessWidget {
  const _RevenueBarChart({super.key, required this.items});

  final List<MonthlyStatPoint> items;

  String _compactVnd(double value) {
    if (value <= 0) return '0';
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)} tỷ';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)} tr';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}k';
    }
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('Chưa có dữ liệu doanh số.')),
      );
    }

    final maxValue = math.max(
      1.0,
      items.fold<double>(0, (best, item) => math.max(best, item.outValue)),
    );
    const maxBarHeight = 148.0;

    return SizedBox(
      height: 215,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in items)
            Expanded(
              child: Tooltip(
                message:
                    '${item.shortLabel}\n'
                    'Doanh số xuất: ${AppFormatters.currency(item.outValue)}\n'
                    'Giá trị nhập: ${AppFormatters.currency(item.inValue)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _BarColumn(
                        valueLabel: _compactVnd(item.outValue),
                        height: (item.outValue / maxValue) * maxBarHeight,
                        color: AppColors.primary,
                        width: 24,
                      ),
                      const SizedBox(height: 8),
                      const Divider(height: 1),
                      const SizedBox(height: 6),
                      Text(
                        item.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.valueLabel,
    required this.height,
    required this.color,
    this.width = 14,
  });

  final String valueLabel;
  final double height;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final visibleHeight = height <= 0 ? 3.0 : math.max(6.0, height);
    final barColor = height <= 0 ? AppColors.border : color;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          valueLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: width,
          height: visibleHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          ),
        ),
      ],
    );
  }
}
