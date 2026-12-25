import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'fund_dialogs.dart';
import 'glass_helpers.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onResetSeed,
  });

  final DashboardState state;
  final VoidCallback onRefresh;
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
              const GlassCardHeader(title: '数据与刷新'),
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
                icon: Icons.restore_rounded,
                title: '重置为示例自选基金',
                subtitle: '清除当前自选列表并恢复内置的 8 只示例基金',
                trailing: OutlinedButton(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: '重置为示例数据',
                      message: '将清除当前全部自选基金与分组，并恢复内置示例数据。此操作不可撤销。',
                      confirmLabel: '重置',
                      destructive: true,
                    );
                    if (!confirmed) return;
                    await onResetSeed();
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('已重置为示例数据')));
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
                '版本 1.0.0 · 自选基金看板',
                style: AppTextStyles.labelMuted(fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              Text(
                '只关注基金净值与涨跌，不记录份额、成本与交易；自选数据仅保存在本机。',
                style: AppTextStyles.labelMuted(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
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
