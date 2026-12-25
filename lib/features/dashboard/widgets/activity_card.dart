import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import 'glass_helpers.dart';

class ActivityCard extends StatefulWidget {
  const ActivityCard({
    super.key,
    required this.trades,
    required this.onAddTradePressed,
  });

  final List<TradeRecord> trades;
  final VoidCallback onAddTradePressed;

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  int _pageOffset = 0;
  static const int _pageSize = 5;

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.trades]..sort((a, b) => b.date.compareTo(a.date));

    final maxOffset = sorted.isEmpty ? 0 : ((sorted.length - 1) ~/ _pageSize);
    final safeOffset = _pageOffset.clamp(0, maxOffset);
    final start = safeOffset * _pageSize;
    final visible = sorted.skip(start).take(_pageSize).toList();

    final dateRangeText = visible.isEmpty
        ? '暂无记录'
        : '${AppFormat.shortDate(visible.last.date)} – ${AppFormat.shortDate(visible.first.date)}';

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '最近交易',
                        style: AppTextStyles.sectionTitle(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    CountBadge(count: sorted.length),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: widget.onAddTradePressed,
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('记一笔'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  dateRangeText,
                  style: AppTextStyles.tabular(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
              if (sorted.length > _pageSize)
                _PagerPill(
                  page: safeOffset + 1,
                  totalPages: maxOffset + 1,
                  onPrev: safeOffset > 0
                      ? () => setState(() => _pageOffset = safeOffset - 1)
                      : null,
                  onNext: safeOffset < maxOffset
                      ? () => setState(() => _pageOffset = safeOffset + 1)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 28,
                      color: AppColors.mutedLight,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '还没有交易记录',
                      style: AppTextStyles.tabular(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '点击右上角「记一笔」添加首笔交易或定投',
                      style: AppTextStyles.labelMuted(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: List.generate(visible.length, (idx) {
                final trade = visible[idx];
                return Column(
                  children: [
                    _TradeActivityRow(trade: trade),
                    if (idx < visible.length - 1)
                      const Divider(
                        height: 1,
                        indent: 52,
                        color: AppColors.border,
                      ),
                  ],
                );
              }),
            ),
        ],
      ),
    );
  }
}

class _PagerPill extends StatelessWidget {
  const _PagerPill({
    required this.page,
    required this.totalPages,
    required this.onPrev,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: AppRadii.pillRadius,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PagerButton(
            icon: Icons.chevron_left_rounded,
            tooltip: '上一页',
            onTap: onPrev,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$page/$totalPages',
              style: AppTextStyles.tabular(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          _PagerButton(
            icon: Icons.chevron_right_rounded,
            tooltip: '下一页',
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            icon,
            size: 17,
            color: onTap != null
                ? AppColors.ink
                : AppColors.mutedLight.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

class _TradeActivityRow extends StatelessWidget {
  const _TradeActivityRow({required this.trade});

  final TradeRecord trade;

  @override
  Widget build(BuildContext context) {
    final icon = switch (trade.type) {
      'sell' => Icons.arrow_upward_rounded,
      'sip' => Icons.autorenew_rounded,
      _ => Icons.arrow_downward_rounded,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: trade.type == 'buy'
                  ? AppColors.ink
                  : AppColors.subtleFillStrong,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 18,
              color: trade.type == 'buy'
                  ? Colors.white
                  : AppColors.inkSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        trade.fundName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 7),
                    TradeBadge(type: trade.type),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppFormat.fullDate(trade.date)} · ${trade.account} · 净值 ${AppFormat.nav(trade.nav)}',
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                trade.type == 'sell'
                    ? '-${AppFormat.money(trade.amount)}'
                    : '+${AppFormat.money(trade.amount)}',
                style: AppTextStyles.tabular(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${AppFormat.shares(trade.shares)} 份',
                style: AppTextStyles.tabular(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
