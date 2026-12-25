import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

class _ChartDatum {
  const _ChartDatum({
    required this.label,
    required this.value,
    required this.tooltipTitle,
    required this.tooltipValue,
    required this.changePercent,
  });

  final String label;
  final double value;
  final String tooltipTitle;
  final String tooltipValue;
  final double changePercent;
}

class PortfolioChartCard extends StatelessWidget {
  const PortfolioChartCard({
    super.key,
    required this.state,
    required this.onTimeRangeChanged,
    required this.onClearSelectedFund,
  });

  final DashboardState state;
  final ValueChanged<TimeRange> onTimeRangeChanged;
  final VoidCallback onClearSelectedFund;

  List<_ChartDatum> _buildData() {
    final fund = state.selectedFund;
    if (fund != null) {
      final points = state.selectedFundNav;
      return points
          .map(
            (p) => _ChartDatum(
              label: '${p.date.month}/${p.date.day}',
              value: p.nav,
              tooltipTitle: AppFormat.shortDate(p.date),
              tooltipValue: '净值 ${AppFormat.nav(p.nav)}',
              changePercent: p.changePercent,
            ),
          )
          .toList(growable: false);
    }

    return state.portfolioPoints
        .map(
          (p) => _ChartDatum(
            label: p.label,
            value: p.totalValue,
            tooltipTitle: p.label,
            tooltipValue: AppFormat.moneyCompact(p.totalValue),
            changePercent: p.changePercent,
          ),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final selectedFund = state.selectedFund;
    final data = _buildData();

    var minY = 0.0;
    var maxY = 1.0;
    if (data.isNotEmpty) {
      final values = data.map((d) => d.value);
      minY = values.reduce(math.min);
      maxY = values.reduce(math.max);
      final span = (maxY - minY).abs();
      final pad = span < 1e-9 ? math.max(maxY.abs() * 0.02, 0.01) : span * 0.28;
      minY = math.max(0, minY - pad);
      maxY = maxY + pad;
    }

    final chartData = LineChartData(
      minX: 0,
      maxX: data.length <= 1 ? 1 : (data.length - 1).toDouble(),
      minY: minY,
      maxY: maxY,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: math.max((maxY - minY) / 3, 0.0001),
        getDrawingHorizontalLine: (_) => FlLine(
          color: AppColors.ink.withValues(alpha: 0.06),
          strokeWidth: 1,
          dashArray: [4, 6],
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final idx = value.round();
              if ((value - idx).abs() > 0.01 || idx < 0 || idx >= data.length) {
                return const SizedBox.shrink();
              }
              final step = math.max(1, (data.length / 4).ceil());
              if (idx % step != 0 && idx != data.length - 1) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  data[idx].label,
                  style: AppTextStyles.tabular(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        enabled: true,
        handleBuiltInTouches: true,
        touchSpotThreshold: 24,
        getTouchedSpotIndicator: (barData, spotIndexes) {
          return spotIndexes.map((index) {
            return TouchedSpotIndicatorData(
              FlLine(
                color: AppColors.ink.withValues(alpha: 0.16),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
              FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, i) => FlDotCirclePainter(
                  radius: 4.5,
                  color: AppColors.ink,
                  strokeWidth: 2.5,
                  strokeColor: Colors.white,
                ),
              ),
            );
          }).toList();
        },
        touchTooltipData: LineTouchTooltipData(
          tooltipBorderRadius: BorderRadius.circular(14),
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          tooltipMargin: 12,
          maxContentWidth: 160,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipColor: (_) => AppColors.ink,
          getTooltipItems: (spots) {
            return spots.map((spot) {
              if (spot.spotIndex < 0 || spot.spotIndex >= data.length) {
                return null;
              }
              final item = data[spot.spotIndex];
              final pctColor = item.changePercent > 0
                  ? const Color(0xFFFF9A9C)
                  : item.changePercent < 0
                  ? const Color(0xFF7EE8B4)
                  : Colors.white70;
              return LineTooltipItem(
                '${item.tooltipTitle}  ${item.tooltipValue}\n',
                AppTextStyles.tabular(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                children: [
                  TextSpan(
                    text: AppFormat.percent(item.changePercent),
                    style: AppTextStyles.tabular(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: pctColor,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < data.length; i++)
              FlSpot(i.toDouble(), data[i].value),
          ],
          isCurved: true,
          curveSmoothness: 0.28,
          preventCurveOverShooting: true,
          color: AppColors.ink,
          barWidth: 2.4,
          isStrokeCapRound: true,
          dotData: FlDotData(show: data.length <= 2),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.ink.withValues(alpha: 0.16),
                AppColors.ink.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ],
    );

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedFund != null ? selectedFund.name : '组合收益走势',
                      style: AppTextStyles.sectionTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      selectedFund != null
                          ? '${selectedFund.code} · ${selectedFund.account}'
                          : '资产变化趋势 · 点击曲线查看详情',
                      style: AppTextStyles.labelMuted(fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (selectedFund != null) ...[
                const SizedBox(width: 10),
                _BackToPortfolioButton(onTap: onClearSelectedFund),
              ],
            ],
          ),
          const SizedBox(height: 14),
          GlassSegmented<TimeRange>(
            options: [
              for (final range in TimeRange.values)
                (value: range, label: range.label),
            ],
            selected: state.timeRange,
            onChanged: onTimeRangeChanged,
            expand: true,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 26,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _KpiMetric(
                label: selectedFund != null ? '最新净值' : '总资产 (¥)',
                value: selectedFund != null
                    ? AppFormat.nav(selectedFund.latestNav)
                    : AppFormat.money(state.totalMarketValue),
                isPrimary: true,
              ),
              _KpiMetric(
                label: selectedFund != null ? '持有收益' : '累计收益',
                value: AppFormat.money(
                  selectedFund != null
                      ? selectedFund.totalProfit
                      : state.totalProfit,
                  showSign: true,
                ),
                subValue: AppFormat.percent(
                  selectedFund != null
                      ? selectedFund.totalProfitPercent
                      : state.totalProfitPercent,
                ),
                valueColor: AppFormat.changeColor(
                  selectedFund != null
                      ? selectedFund.totalProfit
                      : state.totalProfit,
                ),
              ),
              _KpiMetric(
                label: '当日盈亏',
                value: AppFormat.money(
                  selectedFund != null
                      ? selectedFund.dayProfit
                      : state.totalDayProfit,
                  showSign: true,
                ),
                subValue: AppFormat.percent(
                  selectedFund != null
                      ? (selectedFund.estimatedChangePercent != 0
                            ? selectedFund.estimatedChangePercent
                            : selectedFund.dayChangePercent)
                      : state.totalDayChangePercent,
                ),
                valueColor: AppFormat.changeColor(
                  selectedFund != null
                      ? selectedFund.dayProfit
                      : state.totalDayProfit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 224,
            width: double.infinity,
            child: data.isEmpty
                ? Center(
                    child: Text(
                      '暂无走势数据',
                      style: AppTextStyles.labelMuted(fontSize: 13),
                    ),
                  )
                : RepaintBoundary(
                    child: LineChart(
                      chartData,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BackToPortfolioButton extends StatelessWidget {
  const _BackToPortfolioButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.65),
      borderRadius: AppRadii.pillRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillRadius,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.west_rounded, size: 13, color: AppColors.ink),
              SizedBox(width: 4),
              Text(
                '返回组合',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: isPrimary
                      ? AppTextStyles.heroValue(color: valueColor)
                      : AppTextStyles.tabular(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: valueColor,
                        ),
                ),
              ),
            ),
            if (subValue != null) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: subValue!.startsWith('-')
                      ? AppColors.downSoft
                      : (valueColor == AppColors.muted
                            ? AppColors.subtleFill
                            : AppColors.upSoft),
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  subValue!,
                  style: AppTextStyles.tabular(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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
