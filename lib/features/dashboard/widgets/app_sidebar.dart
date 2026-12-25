import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';
import 'glass_helpers.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.state,
    required this.onSectionSelected,
    required this.onAccountSelected,
    required this.onGroupSelected,
    required this.onSearchChanged,
    required this.onAddGroupPressed,
    this.showNavigation = true,
    this.showBrand = true,
  });

  final DashboardState state;
  final ValueChanged<NavSection> onSectionSelected;
  final ValueChanged<String> onAccountSelected;
  final ValueChanged<String?> onGroupSelected;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddGroupPressed;

  /// Desktop sidebar shows section navigation; the mobile drawer only shows
  /// account, search and group filters (sections live in the bottom nav).
  final bool showNavigation;
  final bool showBrand;

  static const List<({NavSection section, String label, IconData icon})>
  _navItems = [
    (section: NavSection.overview, label: '概览', icon: Icons.grid_view_rounded),
    (
      section: NavSection.holdings,
      label: '持仓明细',
      icon: Icons.account_balance_wallet_outlined,
    ),
    (
      section: NavSection.trades,
      label: '交易记录',
      icon: Icons.receipt_long_outlined,
    ),
    (section: NavSection.sip, label: '定投计划', icon: Icons.autorenew_rounded),
    (
      section: NavSection.calendar,
      label: '收益日历',
      icon: Icons.calendar_month_outlined,
    ),
    (section: NavSection.settings, label: '设置', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final accounts = state.accounts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBrand)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.show_chart_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'FundForMe',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Text(
              '账户与筛选',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.4,
              ),
            ),
          ),
        const SizedBox(height: 16),

        // Account switcher
        PopupMenuButton<String>(
          tooltip: '切换账户',
          offset: const Offset(0, 58),
          color: AppColors.surface,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          onSelected: onAccountSelected,
          itemBuilder: (context) => accounts
              .map(
                (account) => PopupMenuItem<String>(
                  value: account,
                  child: Row(
                    children: [
                      Icon(
                        account == state.selectedAccount
                            ? Icons.check_rounded
                            : Icons.account_circle_outlined,
                        size: 16,
                        color: account == state.selectedAccount
                            ? AppColors.ink
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        account,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: account == state.selectedAccount
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.ink,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      state.selectedAccount.isNotEmpty
                          ? state.selectedAccount.characters.first
                          : '全',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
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
                        '当前账户',
                        style: AppTextStyles.labelMuted(fontSize: 11),
                      ),
                      Text(
                        state.selectedAccount,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.unfold_more_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Search input
        TextField(
          onChanged: onSearchChanged,
          style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
          decoration: const InputDecoration(
            hintText: '搜索基金代码 / 名称',
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 18,
              color: AppColors.muted,
            ),
            prefixIconConstraints: BoxConstraints(minWidth: 40, minHeight: 40),
          ),
        ),
        const SizedBox(height: 16),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showNavigation) ...[
                  for (final item in _navItems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _SidebarNavItem(
                        label: item.label,
                        icon: item.icon,
                        selected: state.section == item.section,
                        onTap: () => onSectionSelected(item.section),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 14),
                ],

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Text(
                        '自选分组',
                        style: AppTextStyles.labelMuted(fontSize: 12),
                      ),
                      const Spacer(),
                      GlassIconButton(
                        icon: Icons.add_rounded,
                        tooltip: '新建分组',
                        size: 32,
                        onPressed: onAddGroupPressed,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                _GroupItem(
                  label: '全部基金',
                  count: state.holdings.length,
                  selected: state.selectedGroupId == null,
                  onTap: () => onGroupSelected(null),
                ),
                for (final group in state.groups)
                  _GroupItem(
                    label: group.name,
                    count: _groupCount(group),
                    selected: state.selectedGroupId == group.id,
                    onTap: () => onGroupSelected(
                      state.selectedGroupId == group.id ? null : group.id,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  int _groupCount(WatchGroup group) {
    return state.holdings
        .where(
          (h) => h.groupName == group.name || group.fundCodes.contains(h.code),
        )
        .length;
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : AppColors.inkSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.inkSecondary,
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

class _GroupItem extends StatelessWidget {
  const _GroupItem({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? Colors.white.withValues(alpha: 0.65)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? AppColors.glassBorder : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.folder_rounded : Icons.folder_outlined,
                    size: 16,
                    color: selected ? AppColors.ink : AppColors.muted,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? AppColors.ink
                            : AppColors.inkSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '$count',
                    style: AppTextStyles.tabular(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
