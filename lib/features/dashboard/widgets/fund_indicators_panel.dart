import 'package:flutter/material.dart';

import '../../../core/analytics/fund_indicators.dart';
import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import 'glass_helpers.dart';

/// Descriptive MACD / %B / drawdown readout for the selected fund.
///
/// The panel intentionally contains no buy/sell recommendation or composite
/// score. It only renders values when the data layer has a validated adjusted
/// NAV series.
class FundIndicatorsPanel extends StatelessWidget {
  const FundIndicatorsPanel({super.key, required this.history});

  final NavHistory history;

  @override
  Widget build(BuildContext context) {
    final indicators = calculateFundIndicators(history);
    final canShowTiles = history.canComputeIndicators;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '指标观察',
              style: AppTextStyles.tabular(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (canShowTiles)
              Text(
                '复权日序列 · ${indicators.sampleCount} 期',
                style: AppTextStyles.labelMuted(fontSize: 11),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (!canShowTiles)
          _UnavailableBox(message: _unavailableMessage(history))
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 620 ? 3 : 1;
              final width = columns == 3
                  ? (constraints.maxWidth - 24) / 3
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _MacdTile(result: indicators.macd),
                  ),
                  SizedBox(
                    width: width,
                    child: _PercentBTile(result: indicators.percentB),
                  ),
                  SizedBox(
                    width: width,
                    child: _DrawdownTile(result: indicators.drawdown),
                  ),
                ],
              );
            },
          ),
          if (history.hasDiscardedPrefix &&
              history.adjustedStartDate != null) ...[
            const SizedBox(height: 10),
            Text(
              '已跳过早期异常数据，指标自 '
              '${AppFormat.fullDate(history.adjustedStartDate!)} 起计算',
              style: AppTextStyles.labelMuted(fontSize: 11),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '基于复权日净值，仅作数据观察，不构成交易信号',
            style: AppTextStyles.labelMuted(fontSize: 11),
          ),
        ],
      ],
    );
  }
}

String _unavailableMessage(NavHistory history) {
  if (history.points.isEmpty) {
    return '选择基金加载真实净值后查看指标';
  }
  if (history.source == NavHistorySource.fallback) {
    return '当前为模拟示例，不计算指标';
  }
  return switch (history.issue) {
    NavDataIssue.missingDailyReturn => '净值日增长率缺失，暂不计算指标',
    NavDataIssue.inconsistentDailyReturn => '净值日增长率与单位净值变动不一致，暂不计算指标',
    NavDataIssue.duplicateDate => '净值日期存在重复，暂不计算指标',
    NavDataIssue.invalidNav => '净值数据存在无效数值，暂不计算指标',
    NavDataIssue.empty || NavDataIssue.insufficientHistory => '有效净值样本不足，暂不计算指标',
    null => '有效净值样本不足，暂不计算指标',
  };
}

class _MacdTile extends StatelessWidget {
  const _MacdTile({required this.result});

  final MacdResult? result;

  @override
  Widget build(BuildContext context) {
    final value = result;
    return _IndicatorTile(
      title: '趋势方向',
      badge: 'MACD 12/26/9',
      child: value == null
          ? Text('至少需要 34 个有效观测', style: AppTextStyles.labelMuted(fontSize: 12))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        label: 'DIF',
                        value: _signed(value.dif, 4),
                        color: AppFormat.changeColor(value.dif),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Metric(
                        label: '柱值',
                        value: _signed(value.histogram, 4),
                        color: AppFormat.changeColor(value.histogram),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _macdDescription(value),
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                ),
              ],
            ),
    );
  }
}

class _PercentBTile extends StatelessWidget {
  const _PercentBTile({required this.result});

  final PercentBResult? result;

  @override
  Widget build(BuildContext context) {
    final value = result;
    return _IndicatorTile(
      title: '波段位置',
      badge: '%B 20/2',
      footer: value == null
          ? null
          : '下轨 ${AppFormat.nav(value.lower)} · 上轨 ${AppFormat.nav(value.upper)}',
      child: value == null
          ? Text(
              '至少需要 20 个有效观测且带宽不为零',
              style: AppTextStyles.labelMuted(fontSize: 12),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Metric(label: '%B', value: value.value.toStringAsFixed(2)),
                const SizedBox(height: 8),
                Text(
                  _percentBDescription(value.value),
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                ),
              ],
            ),
    );
  }
}

class _DrawdownTile extends StatelessWidget {
  const _DrawdownTile({required this.result});

  final DrawdownResult? result;

  @override
  Widget build(BuildContext context) {
    final value = result;
    return _IndicatorTile(
      title: '回撤深度',
      badge: value == null
          ? '120 期'
          : (value.usedFullWindow ? '120 期' : '样本 ${value.sampleCount} 期'),
      child: value == null
          ? Text('至少需要 2 个有效观测', style: AppTextStyles.labelMuted(fontSize: 12))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        label: '当前',
                        value: AppFormat.percent(value.current * 100),
                        color: AppFormat.changeColor(value.current),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Metric(
                        label: '最大',
                        value: AppFormat.percent(value.max * 100),
                        color: AppFormat.changeColor(value.max),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value.usedFullWindow
                      ? '固定观察区间 120 个净值观测'
                      : '实际样本 ${value.sampleCount} 个观测（不足 120）',
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                ),
              ],
            ),
    );
  }
}

class _IndicatorTile extends StatelessWidget {
  const _IndicatorTile({
    required this.title,
    required this.badge,
    required this.child,
    this.footer,
  });

  final String title;
  final String badge;
  final Widget child;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 142),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.subtleFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.tabular(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
                Text(badge, style: AppTextStyles.labelMuted(fontSize: 10.5)),
              ],
            ),
            const SizedBox(height: 10),
            child,
            if (footer != null) ...[
              const SizedBox(height: 8),
              Text(footer!, style: AppTextStyles.labelMuted(fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.labelMuted(fontSize: 11)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.tabular(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _UnavailableBox extends StatelessWidget {
  const _UnavailableBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.subtleFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: AppTextStyles.labelMuted(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

String _signed(double value, int digits) {
  final fixed = value.toStringAsFixed(digits);
  if (double.parse(fixed) == 0) return (0.0).toStringAsFixed(digits);
  return value > 0 ? '+$fixed' : fixed;
}

String _macdDescription(MacdResult result) {
  final trend = result.dif > 0.00005
      ? '短期均值在长期均值上方'
      : result.dif < -0.00005
      ? '短期均值在长期均值下方'
      : '短期均值与长期均值接近';
  final momentum = result.histogram > 0.00005
      ? '柱值为正'
      : result.histogram < -0.00005
      ? '柱值为负'
      : '柱值接近零';
  return '$trend，$momentum';
}

String _percentBDescription(double value) {
  const epsilon = 1e-9;
  if (value < -epsilon) return '低于下轨';
  if (value > 1 + epsilon) return '高于上轨';
  if (value.abs() <= epsilon) return '位于下轨';
  if ((value - 0.5).abs() <= epsilon) return '位于中轨';
  if ((value - 1).abs() <= epsilon) return '位于上轨';
  if (value < 0.5) return '下轨与中轨之间';
  return '中轨与上轨之间';
}
