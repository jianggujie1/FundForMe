import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import '../../../data/seed_data.dart';
import 'fund_indicators_panel.dart';
import 'glass_helpers.dart';

class _NavDatum {
  const _NavDatum({
    required this.label,
    required this.value,
    required this.tooltipTitle,
    required this.changePercent,
  });

  final String label;
  final double value;
  final String tooltipTitle;
  final double? changePercent;
}

/// Fund detail card: latest NAV, estimated daily change and NAV trend.
class PortfolioChartCard extends StatelessWidget {
  const PortfolioChartCard({
    super.key,
    required this.state,
    required this.onTimeRangeChanged,
    required this.onEditFund,
    required this.onRemoveFund,
  });

  final DashboardState state;
  final ValueChanged<TimeRange> onTimeRangeChanged;
  final ValueChanged<FundHolding> onEditFund;
  final ValueChanged<FundHolding> onRemoveFund;

  FundHolding? _displayFund() {
    final filtered = state.filteredHoldings;
    final selected = state.selectedFund;
    if (selected != null && filtered.any((h) => h.code == selected.code)) {
      return selected;
    }
    return filtered.isEmpty ? null : filtered.first;
  }

  NavHistorySource _displaySource(FundHolding fund) {
    final isSelected = state.selectedFund?.code == fund.code;
    final history = state.selectedFundNavHistory;
    if (isSelected && history.points.isNotEmpty) {
      return history.source;
    }
    return NavHistorySource.fallback;
  }

  List<_NavDatum> _buildData(FundHolding fund) {
    final isSelected = state.selectedFund?.code == fund.code;
    final history = state.selectedFundNavHistory;
    final points = isSelected && history.points.isNotEmpty
        ? history.pointsForRange(state.timeRange)
        : SeedData.generateFallbackNavHistory(fund, state.timeRange);
    return points
        .map(
          (p) => _NavDatum(
            label: '${p.date.month}/${p.date.day}',
            value: p.nav,
            tooltipTitle: AppFormat.shortDate(p.date),
            changePercent: p.changePercent,
          ),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final fund = _displayFund();
    if (fund == null) {
      return const SizedBox.shrink();
    }
    final data = _buildData(fund);
    final source = _displaySource(fund);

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
          maxContentWidth: 170,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipColor: (_) => AppColors.ink,
          getTooltipItems: (spots) {
            return spots.map((spot) {
              if (spot.spotIndex < 0 || spot.spotIndex >= data.length) {
                return null;
              }
              final item = data[spot.spotIndex];
              final pct = item.changePercent;
              final pctColor = pct == null
                  ? Colors.white70
                  : pct > 0
                  ? const Color(0xFFFF9A9C)
                  : pct < 0
                  ? const Color(0xFF7EE8B4)
                  : Colors.white70;
              return LineTooltipItem(
                '${item.tooltipTitle}  净值 ${AppFormat.nav(item.value)}\n',
                AppTextStyles.tabular(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                children: [
                  TextSpan(
                    text: pct == null ? '--' : AppFormat.percent(pct),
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

    final estimatedValue =
        fund.estimatedChangePercent != 0 || fund.dayChangePercent == 0
        ? fund.estimatedChangePercent
        : fund.dayChangePercent;
    final dayChange = fund.dayChangePercent;
    final groupLabel = fund.groupName.isEmpty ? '未分组' : fund.groupName;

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
                      fund.name,
                      style: AppTextStyles.sectionTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${fund.code} · $groupLabel',
                      style: AppTextStyles.labelMuted(fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: '基金操作',
                iconSize: 20,
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.inkSecondary,
                ),
                color: AppColors.surface,
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEditFund(fund);
                  } else if (value == 'remove') {
                    onRemoveFund(fund);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text('编辑分组', style: TextStyle(fontSize: 13)),
                  ),
                  PopupMenuItem<String>(
                    value: 'remove',
                    child: Text(
                      '移除自选',
                      style: TextStyle(fontSize: 13, color: AppColors.up),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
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
                label: '最新净值',
                value: fund.latestNav > 0
                    ? AppFormat.nav(fund.latestNav)
                    : '--',
                isPrimary: true,
              ),
              _KpiMetric(
                label: '估值涨跌',
                value: AppFormat.percent(estimatedValue),
                valueColor: AppFormat.changeColor(estimatedValue),
              ),
              _KpiMetric(
                label: '日涨跌',
                value: AppFormat.percent(dayChange),
                valueColor: AppFormat.changeColor(dayChange),
              ),
              _KpiMetric(
                label: '更新日期',
                value: AppFormat.shortDate(fund.updatedAt),
                isDate: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 236,
            width: double.infinity,
            child: data.isEmpty
                ? Center(
                    child: Text(
                      '暂无净值走势',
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
          const SizedBox(height: 6),
          Text(
            source == NavHistorySource.fallback
                ? '当前展示模拟示例，不用于指标计算'
                : '走势基于公开净值接口',
            style: AppTextStyles.labelMuted(fontSize: 11.5),
          ),
          const SizedBox(height: 18),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.65),
          ),
          const SizedBox(height: 16),
          FundIndicatorsPanel(history: state.selectedFundNavHistory),
        ],
      ),
    );
  }
}

class _KpiMetric extends StatelessWidget {
  const _KpiMetric({
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
    this.isPrimary = false,
    this.isDate = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isPrimary;
  final bool isDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.labelMuted(fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: isPrimary
              ? AppTextStyles.heroValue(color: valueColor)
              : AppTextStyles.tabular(
                  fontSize: isDate ? 13 : 18,
                  fontWeight: isDate ? FontWeight.w600 : FontWeight.w700,
                  color: isDate ? AppColors.inkSecondary : valueColor,
                ),
        ),
      ],
    );
  }
}
