import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'bento_helpers.dart';

class HoldingsTableView extends StatelessWidget {
  const HoldingsTableView({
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
    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCardHeader(
            title: '持仓明细',
            leadingBadge: CountBadge(count: holdings.length),
            trailing: FilledButton.icon(
              onPressed: onAddHoldingPressed,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('添加基金'),
            ),
          ),
          const SizedBox(height: 18),
          if (holdings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  '暂无持仓记录，点击右上角「添加基金」开始记录',
                  style: AppTextStyles.labelMuted(fontSize: 13),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 40,
                dataRowMinHeight: 54,
                dataRowMaxHeight: 60,
                columnSpacing: 26,
                headingTextStyle: AppTextStyles.labelMuted(fontSize: 12),
                dividerThickness: 0.6,
                columns: const [
                  DataColumn(label: Text('基金名称 / 代码')),
                  DataColumn(label: Text('账户')),
                  DataColumn(label: Text('分组')),
                  DataColumn(label: Text('持有份额'), numeric: true),
                  DataColumn(label: Text('成本 / 最新净值'), numeric: true),
                  DataColumn(label: Text('持仓市值'), numeric: true),
                  DataColumn(label: Text('当日涨跌'), numeric: true),
                  DataColumn(label: Text('累计收益'), numeric: true),
                  DataColumn(label: Text('操作')),
                ],
                rows: holdings.map((h) {
                  final pct = h.estimatedChangePercent != 0
                      ? h.estimatedChangePercent
                      : h.dayChangePercent;
                  return DataRow(
                    cells: [
                      DataCell(
                        InkWell(
                          onTap: () => onSelectFund(h.code),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                h.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                h.code,
                                style: AppTextStyles.tabular(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(Text(h.account,
                          style: const TextStyle(fontSize: 12.5))),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.subtleFill,
                            borderRadius: AppRadii.pillRadius,
                          ),
                          child: Text(
                            h.groupName,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          BentoFormat.shares(h.shares),
                          style: AppTextStyles.tabular(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              BentoFormat.nav(h.latestNav),
                              style: AppTextStyles.tabular(fontSize: 12.5),
                            ),
                            Text(
                              BentoFormat.nav(h.costNav),
                              style: AppTextStyles.tabular(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          BentoFormat.money(h.marketValue),
                          style: AppTextStyles.tabular(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          BentoFormat.percent(pct),
                          style: AppTextStyles.tabular(
                            fontSize: 12.5,
                            color: BentoFormat.changeColor(pct),
                          ),
                        ),
                      ),
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              BentoFormat.money(h.totalProfit, showSign: true),
                              style: AppTextStyles.tabular(
                                fontSize: 12.5,
                                color: BentoFormat.changeColor(h.totalProfit),
                              ),
                            ),
                            Text(
                              BentoFormat.percent(h.totalProfitPercent),
                              style: AppTextStyles.tabular(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: BentoFormat.changeColor(h.totalProfit),
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        IconButton(
                          tooltip: '删除持仓',
                          onPressed: () => onRemoveHolding(h.code),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class TradesLedgerView extends StatelessWidget {
  const TradesLedgerView({
    super.key,
    required this.trades,
    required this.onAddTradePressed,
  });

  final List<TradeRecord> trades;
  final VoidCallback onAddTradePressed;

  @override
  Widget build(BuildContext context) {
    final sorted = [...trades]..sort((a, b) => b.date.compareTo(a.date));
    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCardHeader(
            title: '交易记录',
            leadingBadge: CountBadge(count: sorted.length),
            trailing: FilledButton.icon(
              onPressed: onAddTradePressed,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('记一笔'),
            ),
          ),
          const SizedBox(height: 18),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  '暂无交易记录',
                  style: AppTextStyles.labelMuted(fontSize: 13),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 40,
                dataRowMinHeight: 50,
                columnSpacing: 32,
                headingTextStyle: AppTextStyles.labelMuted(fontSize: 12),
                dividerThickness: 0.6,
                columns: const [
                  DataColumn(label: Text('日期')),
                  DataColumn(label: Text('类型')),
                  DataColumn(label: Text('基金名称 / 代码')),
                  DataColumn(label: Text('账户')),
                  DataColumn(label: Text('金额 (¥)'), numeric: true),
                  DataColumn(label: Text('成交净值'), numeric: true),
                  DataColumn(label: Text('份额'), numeric: true),
                ],
                rows: sorted.map((t) {
                  final (label, bg, fg) = switch (t.type) {
                    'sell' => ('卖出', AppColors.upSoft, AppColors.up),
                    'sip' => ('定投', AppColors.accentSoft, AppColors.accent),
                    _ => ('买入', AppColors.downSoft, AppColors.down),
                  };
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          BentoFormat.fullDate(t.date),
                          style: AppTextStyles.tabular(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: AppRadii.pillRadius,
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.fundName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              t.code,
                              style: AppTextStyles.tabular(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(Text(t.account,
                          style: const TextStyle(fontSize: 12.5))),
                      DataCell(
                        Text(
                          BentoFormat.money(t.amount),
                          style: AppTextStyles.tabular(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          BentoFormat.nav(t.nav),
                          style: AppTextStyles.tabular(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          BentoFormat.shares(t.shares),
                          style: AppTextStyles.tabular(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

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

    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCardHeader(
            title: '定投计划',
            leadingBadge: CountBadge(count: grouped.length),
            trailing: FilledButton.icon(
              onPressed: onAddTradePressed,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('新增定投'),
            ),
          ),
          const SizedBox(height: 18),
          if (grouped.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  '暂无定投记录，可在「记一笔」中选择定投类型',
                  style: AppTextStyles.labelMuted(fontSize: 13),
                ),
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: grouped.entries.map((entry) {
                final records = entry.value;
                final totalInvested =
                    records.fold<double>(0, (sum, r) => sum + r.amount);
                final latest = records.first;
                return SizedBox(
                  width: 300,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.autorenew_rounded,
                                size: 18,
                                color: AppColors.accent,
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
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${latest.code} · ${latest.account}',
                                    style:
                                        AppTextStyles.labelMuted(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('累计定投',
                                    style:
                                        AppTextStyles.labelMuted(fontSize: 11)),
                                const SizedBox(height: 2),
                                Text(
                                  BentoFormat.moneyCompact(totalInvested),
                                  style: AppTextStyles.tabular(fontSize: 16),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('最近执行',
                                    style:
                                        AppTextStyles.labelMuted(fontSize: 11)),
                                const SizedBox(height: 2),
                                Text(
                                  BentoFormat.shortDate(latest.date),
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
                          '已执行 ${records.length} 次 · 单笔 ${BentoFormat.moneyCompact(latest.amount)}',
                          style: AppTextStyles.labelMuted(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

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

    return BentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BentoCardHeader(
            title: '收益日历',
            subtitle: '${now.year}年${now.month}月',
          ),
          const SizedBox(height: 18),
          Row(
            children: weekHeaders
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: AppTextStyles.labelMuted(fontSize: 12),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.35,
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
                  ? AppColors.canvas
                  : profit > 0
                      ? AppColors.upSoft
                      : profit < 0
                          ? AppColors.downSoft
                          : AppColors.subtleFill;
              final fg = profit == null
                  ? AppColors.muted
                  : BentoFormat.changeColor(profit);

              return Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isToday ? AppColors.ink : AppColors.border,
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
                        fontSize: 12,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                        color: isToday ? AppColors.ink : AppColors.inkSecondary,
                      ),
                    ),
                    if (profit != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          BentoFormat.moneyCompact(profit, showSign: true),
                          style: AppTextStyles.tabular(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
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
    );
  }
}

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
    return BentoCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BentoCardHeader(title: '设置与数据管理'),
          const SizedBox(height: 20),
          _SettingsTile(
            icon: Icons.cloud_done_outlined,
            title: '行情数据源',
            subtitle:
                '天天基金 / 东方财富公开接口（离线自动回退本地缓存） · 上次同步 ${BentoFormat.timeHm(state.lastUpdated)}',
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
              onPressed: () {
                final jsonText = onExportJson();
                showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('备份 JSON',
                                style: AppTextStyles.sectionTitle()),
                            const SizedBox(height: 12),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 260),
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: AppRadii.controlRadius,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  jsonText,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11.5,
                                    color: AppColors.inkSecondary,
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
                                    await Clipboard.setData(
                                      ClipboardData(text: jsonText),
                                    );
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        const SnackBar(
                                            content: Text('已复制 JSON 到剪贴板')),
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
                    ),
                  ),
                );
              },
              child: const Text('导出 JSON'),
            ),
          ),
          const Divider(height: 28, color: AppColors.border),
          _SettingsTile(
            icon: Icons.upload_outlined,
            title: '导入本地备份 (JSON)',
            subtitle: '粘贴此前导出的 JSON 字符串以恢复组合数据',
            trailing: OutlinedButton(
              onPressed: () {
                final controller = TextEditingController();
                showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('导入备份 JSON',
                                style: AppTextStyles.sectionTitle()),
                            const SizedBox(height: 12),
                            TextField(
                              controller: controller,
                              maxLines: 8,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                              decoration: const InputDecoration(
                                hintText: '在此粘贴导出的 JSON 内容...',
                              ),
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
                                    final ok =
                                        await onImportJson(controller.text);
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok ? '导入成功' : 'JSON 格式无效，导入失败',
                                          ),
                                        ),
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
                    ),
                  ),
                );
              },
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已重置为演示数据')),
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.up,
                side: BorderSide(color: AppColors.up.withValues(alpha: 0.35)),
              ),
              child: const Text('重置数据'),
            ),
          ),
        ],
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
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.subtleFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: AppColors.inkSecondary),
        ),
        const SizedBox(width: 14),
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
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.labelMuted(fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        trailing,
      ],
    );
  }
}
