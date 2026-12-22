import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import 'bento_helpers.dart';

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
    final sorted = [...widget.trades]
      ..sort((a, b) => b.date.compareTo(a.date));

    final maxOffset = sorted.isEmpty
        ? 0
        : ((sorted.length - 1) ~/ _pageSize);
    final safeOffset = _pageOffset.clamp(0, maxOffset);
    final start = safeOffset * _pageSize;
    final visible = sorted.skip(start).take(_pageSize).toList();

    final dateRangeText = visible.isEmpty
        ? '暂无记录'
        : '${BentoFormat.shortDate(visible.last.date)} – ${BentoFormat.shortDate(visible.first.date)}';

    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCardHeader(
            title: '交易与定投',
            trailing: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: widget.onAddTradePressed,
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: const Text('记一笔'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.subtleFill,
                    borderRadius: AppRadii.pillRadius,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: safeOffset < maxOffset
                            ? () => setState(() => _pageOffset = safeOffset + 1)
                            : null,
                        borderRadius: AppRadii.pillRadius,
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 16,
                          color: safeOffset < maxOffset
                              ? AppColors.ink
                              : AppColors.muted.withValues(alpha: 0.45),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          dateRangeText,
                          style: AppTextStyles.tabular(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: safeOffset > 0
                            ? () => setState(() => _pageOffset = safeOffset - 1)
                            : null,
                        borderRadius: AppRadii.pillRadius,
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: safeOffset > 0
                              ? AppColors.ink
                              : AppColors.muted.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  '点击右上角「记一笔」添加首笔交易或定投',
                  style: AppTextStyles.labelMuted(fontSize: 13),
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

class _TradeActivityRow extends StatelessWidget {
  const _TradeActivityRow({required this.trade});

  final TradeRecord trade;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg, typeLabel) = switch (trade.type) {
      'sell' => (
          Icons.arrow_upward_rounded,
          AppColors.upSoft,
          AppColors.up,
          '卖出',
        ),
      'sip' => (
          Icons.autorenew_rounded,
          AppColors.accentSoft,
          AppColors.accent,
          '定投',
        ),
      _ => (
          Icons.arrow_downward_rounded,
          AppColors.downSoft,
          AppColors.down,
          '买入',
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 14),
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
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        typeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${BentoFormat.fullDate(trade.date)} · ${trade.account} · 净值 ${BentoFormat.nav(trade.nav)}',
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                trade.type == 'sell'
                    ? '-${BentoFormat.money(trade.amount)}'
                    : '+${BentoFormat.money(trade.amount)}',
                style: AppTextStyles.tabular(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: trade.type == 'sell' ? AppColors.up : AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${BentoFormat.shares(trade.shares)} 份',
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
