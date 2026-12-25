import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

/// Page-level action row used by list views: short summary on the left and a
/// primary action on the right.
class _ViewToolbar extends StatelessWidget {
  const _ViewToolbar({required this.summary, required this.action});

  final String summary;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            summary,
            style: AppTextStyles.labelMuted(fontSize: 12.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        action,
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 30, color: AppColors.mutedLight),
            const SizedBox(height: 10),
            Text(
              title,
              style: AppTextStyles.tabular(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMuted(fontSize: 12.5),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Holdings
// ---------------------------------------------------------------------------

class HoldingsListView extends StatelessWidget {
  const HoldingsListView({
    super.key,
    required this.state,
    required this.onAddHoldingPressed,
    required this.onRemoveHolding,
    required this.onSelectFund,
  });

  final DashboardState state;
  final VoidCallback onAddHoldingPressed;
  final ValueChanged<String> onRemoveHolding;
  final ValueChanged<String> onSelectFund;

  @override
  Widget build(BuildContext context) {
    final holdings = state.filteredHoldings;

    if (holdings.isEmpty) {
      return _EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: '暂无持仓记录',
        subtitle: '添加你的第一只基金，开始记录持仓与收益',
        action: FilledButton.icon(
          onPressed: onAddHoldingPressed,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('添加基金'),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = constraints.maxWidth >= 860 ? 2 : 1;
        final cardWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - gap) / 2;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final holding in holdings)
              SizedBox(
                width: cardWidth,
                child: _HoldingCard(
                  holding: holding,
                  selected: state.selectedFundCode == holding.code,
                  onTap: () => onSelectFund(holding.code),
                  onRemove: () => onRemoveHolding(holding.code),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({
    required this.holding,
    required this.selected,
    required this.onTap,
    required this.onRemove,
  });

  final FundHolding holding;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final pct = holding.estimatedChangePercent != 0
        ? holding.estimatedChangePercent
        : holding.dayChangePercent;

    return GlassCard(
      padding: EdgeInsets.zero,
      radius: 24,
      fill: selected
          ? Colors.white.withValues(alpha: 0.82)
          : AppColors.glassFill,
      border: selected
          ? AppColors.ink.withValues(alpha: 0.22)
          : AppColors.glassBorder,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.ink
                            : AppColors.subtleFillStrong,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          holding.name.isNotEmpty
                              ? holding.name.characters.first
                              : '基',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            holding.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${holding.code} · ${holding.account} · ${holding.groupName}',
                            style: AppTextStyles.labelMuted(fontSize: 11.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '删除持仓',
                      onPressed: onRemove,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '持仓市值',
                              style: AppTextStyles.labelMuted(fontSize: 11.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppFormat.money(holding.marketValue),
                              style: AppTextStyles.tabular(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '累计收益',
                            style: AppTextStyles.labelMuted(fontSize: 11.5),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppFormat.money(
                                  holding.totalProfit,
                                  showSign: true,
                                ),
                                style: AppTextStyles.tabular(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppFormat.changeColor(
                                    holding.totalProfit,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppFormat.percent(holding.totalProfitPercent),
                                style: AppTextStyles.tabular(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppFormat.changeColor(
                                    holding.totalProfit,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _MiniStat(
                        label: '份额',
                        value: AppFormat.shares(holding.shares),
                      ),
                      _MiniStat(
                        label: '净值',
                        value:
                            '${AppFormat.nav(holding.latestNav)} / ${AppFormat.nav(holding.costNav)}',
                      ),
                      _MiniStat(
                        label: '当日',
                        value: AppFormat.percent(pct),
                        color: AppFormat.changeColor(pct),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.labelMuted(fontSize: 11.5)),
        const SizedBox(width: 5),
        Text(
          value,
          style: AppTextStyles.tabular(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color ?? AppColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Trades
// ---------------------------------------------------------------------------

class TradesView extends StatelessWidget {
  const TradesView({
    super.key,
    required this.trades,
    required this.onAddTradePressed,
  });

  final List<TradeRecord> trades;
  final VoidCallback onAddTradePressed;

  @override
  Widget build(BuildContext context) {
    final sorted = [...trades]..sort((a, b) => b.date.compareTo(a.date));

    if (sorted.isEmpty) {
      return _EmptyState(
        icon: Icons.receipt_long_outlined,
        title: '暂无交易记录',
        subtitle: '记录每一笔买入、卖出与定投，便于复盘',
        action: FilledButton.icon(
          onPressed: onAddTradePressed,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('记一笔'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ViewToolbar(
          summary: '共 ${sorted.length} 笔交易记录',
          action: FilledButton.icon(
            onPressed: onAddTradePressed,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('记一笔'),
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: List.generate(sorted.length, (idx) {
              final trade = sorted[idx];
              return Column(
                children: [
                  _TradeRow(trade: trade),
                  if (idx < sorted.length - 1)
                    const Divider(
                      height: 1,
                      indent: 52,
                      color: AppColors.border,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _TradeRow extends StatelessWidget {
  const _TradeRow({required this.trade});

  final TradeRecord trade;

  @override
  Widget build(BuildContext context) {
    final icon = switch (trade.type) {
      'sell' => Icons.arrow_upward_rounded,
      'sip' => Icons.autorenew_rounded,
      _ => Icons.arrow_downward_rounded,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  '${AppFormat.fullDate(trade.date)} · ${trade.account}',
                  style: AppTextStyles.tabular(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '净值 ${AppFormat.nav(trade.nav)} · ${AppFormat.shares(trade.shares)} 份',
                  style: AppTextStyles.labelMuted(fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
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
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SIP plans
// ---------------------------------------------------------------------------

class SipPlansView extends StatelessWidget {
  const SipPlansView({
    super.key,
    required this.trades,
    required this.holdings,
    required this.onAddTradePressed,
  });

  final List<TradeRecord> trades;
  final List<FundHolding> holdings;
  final VoidCallback onAddTradePressed;

  @override
  Widget build(BuildContext context) {
    final sipTrades = trades.where((t) => t.type == 'sip').toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final grouped = <String, List<TradeRecord>>{};
    for (final t in sipTrades) {
      grouped.putIfAbsent(t.code, () => []).add(t);
    }

    if (grouped.isEmpty) {
      return _EmptyState(
        icon: Icons.autorenew_rounded,
        title: '暂无定投记录',
        subtitle: '在「记一笔」中选择定投类型，即可按基金聚合计',
        action: FilledButton.icon(
          onPressed: onAddTradePressed,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('新增定投'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ViewToolbar(
          summary: '${grouped.length} 个定投计划',
          action: FilledButton.icon(
            onPressed: onAddTradePressed,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('新增定投'),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final cardWidth = columns == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final entry in grouped.entries)
                  SizedBox(
                    width: cardWidth,
                    child: _SipPlanCard(records: entry.value),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SipPlanCard extends StatelessWidget {
  const _SipPlanCard({required this.records});

  final List<TradeRecord> records;

  @override
  Widget build(BuildContext context) {
    final totalInvested = records.fold<double>(0, (sum, r) => sum + r.amount);
    final latest = records.first;

    return GlassCard(
      padding: const EdgeInsets.all(18),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.subtleFillStrong,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.autorenew_rounded,
                  size: 18,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latest.fundName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${latest.code} · ${latest.account}',
                      style: AppTextStyles.labelMuted(fontSize: 11.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CountBadge(count: records.length),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '累计定投',
                      style: AppTextStyles.labelMuted(fontSize: 11.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormat.moneyCompact(totalInvested),
                      style: AppTextStyles.tabular(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('最近执行', style: AppTextStyles.labelMuted(fontSize: 11.5)),
                  const SizedBox(height: 2),
                  Text(
                    AppFormat.shortDate(latest.date),
                    style: AppTextStyles.tabular(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '已执行 ${records.length} 次 · 单笔 ${AppFormat.moneyCompact(latest.amount)}',
            style: AppTextStyles.labelMuted(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Profit calendar
// ---------------------------------------------------------------------------

class ProfitCalendarView extends StatelessWidget {
  const ProfitCalendarView({super.key, required this.points});

  final List<PortfolioPoint> points;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1).clamp(0, 6);

    final dailyMap = <int, double>{};
    for (final p in points) {
      if (p.date.month == now.month && p.date.year == now.year) {
        dailyMap[p.date.day] = p.profit;
      }
    }

    const weekHeaders = ['一', '二', '三', '四', '五', '六', '日'];

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassCardHeader(
                title: '收益日历',
                subtitle: '${now.year}年${now.month}月',
              ),
              const SizedBox(height: 16),
              Row(
                children: weekHeaders
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: AppTextStyles.labelMuted(fontSize: 11.5),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: 0.86,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) {
                    return const SizedBox.shrink();
                  }
                  final day = index - leadingBlanks + 1;
                  final profit = dailyMap[day];
                  final isToday = day == now.day;
                  final bg = profit == null
                      ? Colors.white.withValues(alpha: 0.45)
                      : profit > 0
                      ? AppColors.upSoft
                      : profit < 0
                      ? AppColors.downSoft
                      : AppColors.subtleFill;
                  final fg = profit == null
                      ? AppColors.muted
                      : AppFormat.changeColor(profit);

                  return Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isToday ? AppColors.ink : AppColors.glassBorder,
                        width: isToday ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$day',
                          style: AppTextStyles.tabular(
                            fontSize: 11.5,
                            fontWeight: isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isToday
                                ? AppColors.ink
                                : AppColors.inkSecondary,
                          ),
                        ),
                        if (profit != null)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              AppFormat.moneyCompact(profit, showSign: true),
                              style: AppTextStyles.tabular(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onExportJson,
    required this.onImportJson,
    required this.onResetSeed,
  });

  final DashboardState state;
  final VoidCallback onRefresh;
  final String Function() onExportJson;
  final Future<bool> Function(String raw) onImportJson;
  final Future<void> Function() onResetSeed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlassCardHeader(title: '数据与同步'),
              const SizedBox(height: 18),
              _SettingsTile(
                icon: Icons.cloud_done_outlined,
                title: '行情数据源',
                subtitle:
                    '天天基金 / 东方财富公开接口（离线自动回退本地缓存）\n上次同步 ${AppFormat.timeHm(state.lastUpdated)}',
                trailing: OutlinedButton.icon(
                  onPressed: state.isRefreshing ? null : onRefresh,
                  icon: state.isRefreshing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('立即刷新'),
                ),
              ),
              const Divider(height: 28, color: AppColors.border),
              _SettingsTile(
                icon: Icons.download_outlined,
                title: '导出本地备份 (JSON)',
                subtitle: '将当前持仓、自选分组与交易记录复制为 JSON 文本',
                trailing: OutlinedButton(
                  onPressed: () => _showExportDialog(context),
                  child: const Text('导出 JSON'),
                ),
              ),
              const Divider(height: 28, color: AppColors.border),
              _SettingsTile(
                icon: Icons.upload_outlined,
                title: '导入本地备份 (JSON)',
                subtitle: '粘贴此前导出的 JSON 字符串以恢复组合数据',
                trailing: OutlinedButton(
                  onPressed: () => _showImportDialog(context),
                  child: const Text('导入 JSON'),
                ),
              ),
              const Divider(height: 28, color: AppColors.border),
              _SettingsTile(
                icon: Icons.restore_rounded,
                title: '重置为演示数据',
                subtitle: '清除当前自定义记录并恢复内置的 8 只示例基金持仓',
                trailing: OutlinedButton(
                  onPressed: () async {
                    await onResetSeed();
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('已重置为演示数据')));
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.up,
                    side: BorderSide(
                      color: AppColors.up.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Text('重置数据'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlassCardHeader(title: '关于 FundForMe'),
              const SizedBox(height: 10),
              Text(
                '版本 1.0.0 · 本地优先的基金持仓看板',
                style: AppTextStyles.labelMuted(fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              Text(
                '所有持仓、分组与交易记录仅保存在本机，不经过任何服务器。',
                style: AppTextStyles.labelMuted(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final jsonText = onExportJson();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.22),
      builder: (ctx) => GlassDialog(
        maxWidth: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('备份 JSON', style: AppTextStyles.sectionTitle()),
                ),
                GlassIconButton(
                  icon: Icons.close_rounded,
                  tooltip: '关闭',
                  size: 36,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              constraints: const BoxConstraints(maxHeight: 260),
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.subtleFill,
                borderRadius: BorderRadius.circular(AppRadii.control),
                border: Border.all(color: AppColors.border),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    color: AppColors.inkSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('关闭'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: jsonText));
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('已复制 JSON 到剪贴板')),
                      );
                      Navigator.of(ctx).pop();
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text('复制'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.22),
      builder: (ctx) => GlassDialog(
        maxWidth: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('导入备份 JSON', style: AppTextStyles.sectionTitle()),
                ),
                GlassIconButton(
                  icon: Icons.close_rounded,
                  tooltip: '关闭',
                  size: 36,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 8,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.45,
              ),
              decoration: const InputDecoration(hintText: '在此粘贴导出的 JSON 内容...'),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () async {
                    final ok = await onImportJson(controller.text);
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? '导入成功' : 'JSON 格式无效，导入失败')),
                      );
                    }
                  },
                  child: const Text('确认导入'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.subtleFillStrong,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 19, color: AppColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTextStyles.labelMuted(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerRight, child: trailing),
      ],
    );
  }
}
