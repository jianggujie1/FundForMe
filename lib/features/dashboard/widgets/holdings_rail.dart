import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

class HoldingsRail extends StatelessWidget {
  const HoldingsRail({
    super.key,
    required this.state,
    required this.onSelectFund,
    this.onViewAll,
  });

  final DashboardState state;
  final ValueChanged<String?> onSelectFund;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final holdings = state.filteredHoldings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassCardHeader(
                title: '我的持仓',
                leadingBadge: CountBadge(count: holdings.length),
                trailing: onViewAll == null
                    ? null
                    : Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onViewAll,
                          borderRadius: AppRadii.pillRadius,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '全部',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: AppColors.inkSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              if (holdings.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  child: Center(
                    child: Text(
                      '当前筛选条件下暂无持仓',
                      style: AppTextStyles.labelMuted(fontSize: 13),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 348),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const BouncingScrollPhysics(),
                    itemCount: holdings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final holding = holdings[index];
                      final isSelected = state.selectedFundCode == holding.code;
                      return _HoldingRow(
                        holding: holding,
                        selected: isSelected,
                        onTap: () =>
                            onSelectFund(isSelected ? null : holding.code),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
    final name = holding.name;
    final code = holding.code;
    final account = holding.account;
    final marketValue = holding.marketValue;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.72)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.glassBorder : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? AppColors.ink : AppColors.subtleFillStrong,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name.characters.first : '基',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.ink,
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
                      name,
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
                      '$code · $account',
                      style: AppTextStyles.labelMuted(fontSize: 11.5),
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
                    AppFormat.percent(pct),
                    style: AppTextStyles.tabular(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppFormat.changeColor(pct),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormat.moneyCompact(marketValue),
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
    AppColors.ink,
    Color(0xFF4D5159),
    Color(0xFF8A8F98),
    Color(0xFFB7BCC5),
    Color(0xFFD7DBE1),
    Color(0xFFE9ECF0),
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

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(title: '资产分布'),
          const SizedBox(height: 16),
          if (sorted.isEmpty || grandTotal <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '暂无资产分布数据',
                style: AppTextStyles.labelMuted(fontSize: 13),
              ),
            )
          else ...[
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
            Wrap(
              spacing: 14,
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
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border, width: 0.5),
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
                        fontWeight: FontWeight.w700,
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
