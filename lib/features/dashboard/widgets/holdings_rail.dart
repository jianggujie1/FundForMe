import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

/// Watchlist card: all filtered funds with latest NAV and daily change.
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
    final funds = state.filteredHoldings;
    final selectedFund = state.selectedFund;
    final selectedCode =
        selectedFund != null && funds.any((h) => h.code == selectedFund.code)
        ? selectedFund.code
        : (funds.isNotEmpty ? funds.first.code : null);

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCardHeader(
            title: '基金列表',
            leadingBadge: CountBadge(count: funds.length),
            subtitle: '点击基金查看净值走势',
          ),
          const SizedBox(height: 12),
          if (funds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Center(
                child: Text(
                  '当前筛选条件下暂无基金',
                  style: AppTextStyles.labelMuted(fontSize: 13),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 520),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                itemCount: funds.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final holding = funds[index];
                  final isSelected = selectedCode == holding.code;
                  return _FundRow(
                    holding: holding,
                    selected: isSelected,
                    onTap: () => onSelectFund(holding.code),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _FundRow extends StatelessWidget {
  const _FundRow({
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
    final groupLabel = holding.groupName.isEmpty ? '未分组' : holding.groupName;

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
                    holding.name.isNotEmpty
                        ? holding.name.characters.first
                        : '基',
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
                      '${holding.code} · $groupLabel',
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
                    holding.latestNav > 0
                        ? AppFormat.nav(holding.latestNav)
                        : '--',
                    style: AppTextStyles.tabular(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormat.percent(pct),
                    style: AppTextStyles.tabular(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppFormat.changeColor(pct),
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
