import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../l10n/app_strings.dart';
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
    final s = AppStrings.of(context);
    return Column(
      key: sectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.chartsTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.chartsSubtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            _MonthsPillSelector(
              selectedMonths: selectedMonths,
              loading: loading,
              onChanged: onMonthsChanged,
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
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (stats != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 960;
              final movementsCard = SectionCard(
                title: s.chartMovementsTitle,
                subtitle: s.chartMovementsSubtitle,
                trailing: _LegendRow(
                  items: [
                    _LegendItem(
                      label: s.legendStockIn,
                      color: AppColors.primary,
                    ),
                    _LegendItem(
                      label: s.legendStockOut,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
                child: _MovementsBarChart(
                  key: movementsChartKey,
                  items: stats!.items,
                ),
              );
              final revenueCard = SectionCard(
                title: s.chartRevenueTitle,
                subtitle: s.chartRevenueSubtitle,
                trailing: _LegendRow(
                  items: [
                    _LegendItem(
                      label: s.legendRevenue,
                      gradient: AppColors.chartRevenueGradient,
                    ),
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

class _MonthsPillSelector extends StatelessWidget {
  const _MonthsPillSelector({
    required this.selectedMonths,
    required this.loading,
    required this.onChanged,
  });

  final int selectedMonths;
  final bool loading;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final count in const [3, 6, 12])
            _MonthPill(
              label: s.monthsOption(count),
              selected: selectedMonths == count,
              onTap: loading ? null : () => onChanged(count),
            ),
        ],
      ),
    );
  }
}

class _MonthPill extends StatelessWidget {
  const _MonthPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem {
  const _LegendItem({required this.label, this.color, this.gradient});

  final String label;
  final Color? color;
  final Gradient? gradient;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.items});

  final List<_LegendItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.gradient == null ? item.color : null,
                  gradient: item.gradient,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 12,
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

class _ChartGridFrame extends StatelessWidget {
  const _ChartGridFrame({
    required this.child,
    required this.yAxisLabels,
    this.barAreaHeight = 160,
    this.yAxisWidth = 44,
  });

  final Widget child;
  final List<String> yAxisLabels;
  final double barAreaHeight;
  final double yAxisWidth;

  static const double _topLabelSpace = 32;
  static const double _bottomLabelSpace = 34;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _topLabelSpace + barAreaHeight + _bottomLabelSpace,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: yAxisWidth,
            child: Padding(
              padding: const EdgeInsets.only(
                top: _topLabelSpace - 7,
                bottom: _bottomLabelSpace - 7,
                right: 8,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final label in yAxisLabels)
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned(
                  top: _topLabelSpace,
                  left: 0,
                  right: 0,
                  height: barAreaHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      yAxisLabels.length,
                      (index) => Divider(
                        height: 1,
                        thickness: 1,
                        color: index == yAxisLabels.length - 1
                            ? AppColors.border
                            : AppColors.chartGrid,
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementsBarChart extends StatelessWidget {
  const _MovementsBarChart({super.key, required this.items});

  final List<MonthlyStatPoint> items;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (items.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(child: Text(s.chartNoData)),
      );
    }

    final rawMax = items.fold<int>(
      0,
      (best, item) => math.max(best, math.max(item.inOrders, item.outOrders)),
    );
    final maxOrders = math.max(1, rawMax);
    final midLabel = rawMax <= 1
        ? ''
        : (maxOrders % 2 == 0
              ? '${maxOrders ~/ 2}'
              : (maxOrders / 2).toStringAsFixed(1));
    const maxBarHeight = 160.0;
    final barWidth = items.length > 8 ? 10.0 : 18.0;

    return _ChartGridFrame(
      barAreaHeight: maxBarHeight,
      yAxisWidth: 28,
      yAxisLabels: ['$maxOrders', midLabel, '0'],
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in items)
            Expanded(
              child: Tooltip(
                message: s.movementsTooltip(
                  item.shortLabelFor(isEnglish: s.isEnglish),
                  item.inOrders,
                  AppFormatters.number(item.inUnits),
                  item.outOrders,
                  AppFormatters.number(item.outUnits),
                ),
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
                            valueLabel: item.inOrders > 0
                                ? '${item.inOrders}'
                                : null,
                            isPeak: rawMax > 0 && item.inOrders == rawMax,
                            height: (item.inOrders / maxOrders) * maxBarHeight,
                            maxHeight: maxBarHeight,
                            color: AppColors.primary,
                            width: barWidth,
                          ),
                          SizedBox(width: items.length > 8 ? 3 : 5),
                          _BarColumn(
                            valueLabel: item.outOrders > 0
                                ? '${item.outOrders}'
                                : null,
                            isPeak: rawMax > 0 && item.outOrders == rawMax,
                            height: (item.outOrders / maxOrders) * maxBarHeight,
                            maxHeight: maxBarHeight,
                            color: AppColors.secondary,
                            width: barWidth,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.shortLabelFor(isEnglish: s.isEnglish),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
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

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (items.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(child: Text(s.chartNoRevenueData)),
      );
    }

    final rawMax = items.fold<double>(
      0,
      (best, item) => math.max(best, item.outValue),
    );
    final maxValue = math.max(1.0, rawMax);
    const maxBarHeight = 160.0;
    final barWidth = items.length > 8 ? 18.0 : 32.0;

    return _ChartGridFrame(
      barAreaHeight: maxBarHeight,
      yAxisWidth: 48,
      yAxisLabels: [
        rawMax > 0 ? s.compactVnd(rawMax) : '0',
        rawMax > 0 ? s.compactVnd(rawMax / 2) : '',
        '0',
      ],
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in items)
            Expanded(
              child: Tooltip(
                message: s.revenueTooltip(
                  item.shortLabelFor(isEnglish: s.isEnglish),
                  AppFormatters.currency(item.outValue),
                  AppFormatters.currency(item.inValue),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _BarColumn(
                        valueLabel: item.outValue > 0
                            ? s.compactVnd(item.outValue)
                            : null,
                        isPeak: rawMax > 0 && item.outValue == rawMax,
                        height: (item.outValue / maxValue) * maxBarHeight,
                        maxHeight: maxBarHeight,
                        gradient: AppColors.chartRevenueGradient,
                        width: barWidth,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.shortLabelFor(isEnglish: s.isEnglish),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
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
    required this.isPeak,
    required this.height,
    required this.maxHeight,
    this.color,
    this.gradient,
    required this.width,
  });

  final String? valueLabel;
  final bool isPeak;
  final double height;
  final double maxHeight;
  final Color? color;
  final Gradient? gradient;
  final double width;

  @override
  Widget build(BuildContext context) {
    final hasValue = height > 0 && valueLabel != null;
    final visibleHeight = hasValue ? math.max(8.0, height) : 3.0;
    final topRadius = Radius.circular(width >= 24 ? 8 : 6);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (hasValue)
          Container(
            margin: const EdgeInsets.only(bottom: 5),
            padding: isPeak
                ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                : EdgeInsets.zero,
            decoration: isPeak
                ? BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(999),
                  )
                : null,
            child: Text(
              valueLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isPeak ? 10 : 10.5,
                fontWeight: isPeak ? FontWeight.w700 : FontWeight.w600,
                color: isPeak ? Colors.white : AppColors.textMuted,
                height: 1.15,
              ),
            ),
          ),
        SizedBox(
          width: width,
          height: maxHeight,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: width,
              height: visibleHeight,
              decoration: BoxDecoration(
                color: hasValue
                    ? (gradient == null ? color : null)
                    : AppColors.chartZeroBar,
                gradient: hasValue ? gradient : null,
                borderRadius: BorderRadius.vertical(
                  top: hasValue ? topRadius : const Radius.circular(2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
