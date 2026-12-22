import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'bento_helpers.dart';

class HoldingsRail extends StatelessWidget {
  const HoldingsRail({
    super.key,
    required this.state,
    required this.onSelectFund,
  });

  final DashboardState state;
  final ValueChanged<String?> onSelectFund;

  @override
  Widget build(BuildContext context) {
    final holdings = state.filteredHoldings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top card: Holdings list
        BentoCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BentoCardHeader(
                title: '持仓基金',
                leadingBadge: CountBadge(count: holdings.length),
              ),
              const SizedBox(height: 14),
              if (holdings.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      '当前筛选条件下暂无持仓',
                      style: AppTextStyles.labelMuted(fontSize: 13),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: holdings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final h = holdings[index];
                      final isSelected = state.selectedFundCode == h.code;
                      return _HoldingRow(
                        holding: h,
                        selected: isSelected,
                        onTap: () => onSelectFund(isSelected ? null : h.code),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bottom card: Asset Allocation
        _AssetAllocationCard(holdings: holdings),
      ],
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({
    required this.holding,
    required this.selected,
    required this.onTap,
  });

  final FundHolding holding;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = holding.estimatedChangePercent != 0
        ? holding.estimatedChangePercent
        : holding.dayChangePercent;
    final badgeColor = BentoFormat.badgeColorFor(holding.code);
    final labelChar = holding.name.isNotEmpty
        ? holding.name.characters.first
        : '基';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.35)
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Center(
                  child: Text(
                    labelChar,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: badgeColor == const Color(0xFFC9CED8)
                          ? AppColors.inkSecondary
                          : badgeColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      holding.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${holding.code} · ${holding.account}',
                      style: AppTextStyles.labelMuted(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    BentoFormat.percent(pct),
                    style: AppTextStyles.tabular(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: BentoFormat.changeColor(pct),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    BentoFormat.moneyCompact(holding.marketValue),
                    style: AppTextStyles.tabular(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssetAllocationCard extends StatelessWidget {
  const _AssetAllocationCard({required this.holdings});

  final List<FundHolding> holdings;

  static const List<Color> _segmentColors = [
    AppColors.accent,
    AppColors.accentLight,
    AppColors.ink,
    Color(0xFFC9CED8),
  ];

  @override
  Widget build(BuildContext context) {
    final totals = <String, double>{};
    double grandTotal = 0;
    for (final h in holdings) {
      final key = h.groupName.isNotEmpty ? h.groupName : '未分组';
      totals[key] = (totals[key] ?? 0) + h.marketValue;
      grandTotal += h.marketValue;
    }

    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return BentoCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BentoCardHeader(title: '资产分布'),
          const SizedBox(height: 16),
          if (sorted.isEmpty || grandTotal <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '暂无资产分布数据',
                style: AppTextStyles.labelMuted(fontSize: 13),
              ),
            )
          else ...[
            // Stacked horizontal bar
            ClipRRect(
              borderRadius: AppRadii.pillRadius,
              child: SizedBox(
                height: 12,
                child: Row(
                  children: List.generate(sorted.length, (idx) {
                    final ratio = sorted[idx].value / grandTotal;
                    final flex = (ratio * 1000).round().clamp(1, 1000);
                    return Expanded(
                      flex: flex,
                      child: Container(
                        margin: EdgeInsets.only(
                          right: idx == sorted.length - 1 ? 0 : 2,
                        ),
                        color: _segmentColors[idx % _segmentColors.length],
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Compact legend
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: List.generate(sorted.length, (idx) {
                final entry = sorted[idx];
                final pct = (entry.value / grandTotal) * 100;
                final color = _segmentColors[idx % _segmentColors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: AppRadii.pillRadius,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${pct.toStringAsFixed(1)}%',
                      style: AppTextStyles.tabular(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
