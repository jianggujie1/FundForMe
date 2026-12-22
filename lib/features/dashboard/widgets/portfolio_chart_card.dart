import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'bento_helpers.dart';

class _ChartDatum {
  const _ChartDatum({
    required this.label,
    required this.value,
    required this.baseValue,
    required this.tooltipTitle,
    required this.tooltipValue,
    required this.changePercent,
  });

  final String label;
  final double value;
  final double baseValue;
  final String tooltipTitle;
  final String tooltipValue;
  final double changePercent;
}

class PortfolioChartCard extends StatefulWidget {
  const PortfolioChartCard({
    super.key,
    required this.state,
    required this.onTimeRangeChanged,
    required this.onClearSelectedFund,
  });

  final DashboardState state;
  final ValueChanged<TimeRange> onTimeRangeChanged;
  final VoidCallback onClearSelectedFund;

  @override
  State<PortfolioChartCard> createState() => _PortfolioChartCardState();
}

class _PortfolioChartCardState extends State<PortfolioChartCard> {
  int? _selectedIndex;
  bool _animateChart = true;

  List<_ChartDatum> _buildData() {
    final fund = widget.state.selectedFund;
    if (fund != null && widget.state.selectedFundNav.isNotEmpty) {
      final points = widget.state.selectedFundNav;
      final minNav = points.map((p) => p.nav).reduce(math.min);
      final floor = minNav * 0.96;
      return points.map((p) {
        final v = math.max(0.01, p.nav - floor);
        final base = v * 0.42;
        return _ChartDatum(
          label: '${p.date.month}/${p.date.day}',
          value: v,
          baseValue: base,
          tooltipTitle: BentoFormat.shortDate(p.date),
          tooltipValue: '净值 ${BentoFormat.nav(p.nav)}',
          changePercent: p.changePercent,
        );
      }).toList();
    }

    final points = widget.state.portfolioPoints;
    if (points.isEmpty) return const [];
    final minVal = points.map((p) => p.totalValue).reduce(math.min);
    final maxVal = points.map((p) => p.totalValue).reduce(math.max);
    final span = math.max(1.0, maxVal - minVal);
    final floor = minVal - span * 0.35;

    return points.map((p) {
      final v = math.max(1.0, p.totalValue - floor);
      final base = v * 0.38;
      return _ChartDatum(
        label: p.label,
        value: v,
        baseValue: base,
        tooltipTitle: p.label,
        tooltipValue: BentoFormat.moneyCompact(p.totalValue),
        changePercent: p.changePercent,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final selectedFund = state.selectedFund;
    final data = _buildData();
    final activeIndex = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < data.length)
        ? _selectedIndex!
        : (data.isNotEmpty ? (data.length * 0.65).floor().clamp(0, data.length - 1) : -1);

    final maxY = data.isEmpty
        ? 100.0
        : data.map((d) => d.value).reduce(math.max) * 1.32;

    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          BentoCardHeader(
            title: selectedFund != null ? selectedFund.name : '组合收益走势',
            subtitle: selectedFund != null
                ? '${selectedFund.code} · ${selectedFund.account}'
                : null,
            leadingBadge: selectedFund != null
                ? InkWell(
                    onTap: () {
                      setState(() {
                        _selectedIndex = null;
                        _animateChart = true;
                      });
                      widget.onClearSelectedFund();
                    },
                    borderRadius: AppRadii.pillRadius,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.subtleFill,
                        borderRadius: AppRadii.pillRadius,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        '返回组合',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  )
                : null,
            trailing: _TimeRangeToggle(
              selected: state.timeRange,
              onChanged: (range) {
                setState(() {
                  _selectedIndex = null;
                  _animateChart = true;
                });
                widget.onTimeRangeChanged(range);
              },
            ),
          ),
          const SizedBox(height: 18),

          // Compact KPI strip
          Wrap(
            spacing: 28,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _KpiMetric(
                label: selectedFund != null ? '最新净值' : '总资产 (¥)',
                value: selectedFund != null
                    ? BentoFormat.nav(selectedFund.latestNav)
                    : BentoFormat.money(state.totalMarketValue),
                isPrimary: true,
              ),
              _KpiMetric(
                label: selectedFund != null ? '持有收益' : '累计收益',
                value: BentoFormat.money(
                  selectedFund != null
                      ? selectedFund.totalProfit
                      : state.totalProfit,
                  showSign: true,
                ),
                subValue: BentoFormat.percent(
                  selectedFund != null
                      ? selectedFund.totalProfitPercent
                      : state.totalProfitPercent,
                ),
                valueColor: BentoFormat.changeColor(
                  selectedFund != null
                      ? selectedFund.totalProfit
                      : state.totalProfit,
                ),
              ),
              _KpiMetric(
                label: '当日盈亏',
                value: BentoFormat.money(
                  selectedFund != null
                      ? selectedFund.dayProfit
                      : state.totalDayProfit,
                  showSign: true,
                ),
                subValue: BentoFormat.percent(
                  selectedFund != null
                      ? (selectedFund.estimatedChangePercent != 0
                          ? selectedFund.estimatedChangePercent
                          : selectedFund.dayChangePercent)
                      : state.totalDayChangePercent,
                ),
                valueColor: BentoFormat.changeColor(
                  selectedFund != null
                      ? selectedFund.dayProfit
                      : state.totalDayProfit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Bar Chart
          SizedBox(
            height: 248,
            child: data.isEmpty
                ? Center(
                    child: Text(
                      '暂无走势数据',
                      style: AppTextStyles.labelMuted(fontSize: 13),
                    ),
                  )
                : RepaintBoundary(
                    child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      minY: 0,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        show: true,
                        drawHorizontalLine: false,
                        drawVerticalLine: true,
                        verticalInterval: 1,
                        getDrawingVerticalLine: (_) => const FlLine(
                          color: AppColors.border,
                          strokeWidth: 1,
                          dashArray: [3, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= data.length) {
                                return const SizedBox.shrink();
                              }
                              final step = data.length > 10 ? 2 : 1;
                              if (idx % step != 0 && idx != activeIndex) {
                                return const SizedBox.shrink();
                              }
                              final isActive = idx == activeIndex;
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  data[idx].label,
                                  style: AppTextStyles.tabular(
                                    fontSize: 11,
                                    fontWeight: isActive
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isActive
                                        ? AppColors.ink
                                        : AppColors.muted,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        enabled: true,
                        handleBuiltInTouches: false,
                        touchCallback: (event, response) {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.spot == null) {
                            return;
                          }
                          final idx = response.spot!.touchedBarGroupIndex;
                          if (event is FlTapUpEvent ||
                              event is FlPointerHoverEvent) {
                            if (idx != _selectedIndex) {
                              setState(() {
                                _selectedIndex = idx;
                                _animateChart = false;
                              });
                            }
                          }
                        },
                        touchTooltipData: BarTouchTooltipData(
                          tooltipBorderRadius: BorderRadius.circular(10),
                          tooltipPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          tooltipMargin: 10,
                          getTooltipColor: (_) => AppColors.ink,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            if (groupIndex < 0 || groupIndex >= data.length) {
                              return null;
                            }
                            final item = data[groupIndex];
                            final pctColor = item.changePercent > 0
                                ? const Color(0xFFFF8F92)
                                : item.changePercent < 0
                                    ? const Color(0xFF6CE9A6)
                                    : Colors.white70;
                            return BarTooltipItem(
                              '${item.tooltipValue}\n',
                              AppTextStyles.tabular(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              children: [
                                TextSpan(
                                  text: BentoFormat.percent(item.changePercent),
                                  style: AppTextStyles.tabular(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: pctColor,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      barGroups: List.generate(data.length, (idx) {
                        final item = data[idx];
                        final isActive = idx == activeIndex;
                        final barWidth = data.length > 14
                            ? 14.0
                            : data.length > 9
                                ? 20.0
                                : 28.0;
                        return BarChartGroupData(
                          x: idx,
                          showingTooltipIndicators: isActive ? const [0] : const [],
                          barRods: [
                            BarChartRodData(
                              toY: item.value,
                              width: barWidth,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(8),
                              ),
                              color: isActive
                                  ? AppColors.accent
                                  : AppColors.barInactive,
                              rodStackItems: isActive
                                  ? [
                                      BarChartRodStackItem(
                                        0,
                                        item.baseValue,
                                        AppColors.accentLight,
                                      ),
                                      BarChartRodStackItem(
                                        item.baseValue,
                                        item.value,
                                        AppColors.accent,
                                      ),
                                    ]
                                  : const [],
                            ),
                          ],
                        );
                      }),
                    ),
                    duration: _animateChart
                        ? const Duration(milliseconds: 180)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _TimeRangeToggle extends StatelessWidget {
  const _TimeRangeToggle({
    required this.selected,
    required this.onChanged,
  });

  final TimeRange selected;
  final ValueChanged<TimeRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.subtleFill,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: TimeRange.values.map((range) {
          final isActive = range == selected;
          return GestureDetector(
            onTap: () => onChanged(range),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? AppColors.ink : Colors.transparent,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Text(
                range.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white : AppColors.inkSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _KpiMetric extends StatelessWidget {
  const _KpiMetric({
    required this.label,
    required this.value,
    this.subValue,
    this.valueColor = AppColors.ink,
    this.isPrimary = false,
  });

  final String label;
  final String value;
  final String? subValue;
  final Color valueColor;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.labelMuted(fontSize: 12)),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: isPrimary
                  ? AppTextStyles.kpiValue(color: valueColor)
                  : AppTextStyles.tabular(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: valueColor,
                    ),
            ),
            if (subValue != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: valueColor == AppColors.up
                      ? AppColors.upSoft
                      : valueColor == AppColors.down
                          ? AppColors.downSoft
                          : AppColors.subtleFill,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  subValue!,
                  style: AppTextStyles.tabular(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
