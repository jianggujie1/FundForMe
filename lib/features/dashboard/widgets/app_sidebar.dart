import 'package:flutter/material.dart';

import '../../../core/models/fund_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/fund_providers.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.state,
    required this.onSectionSelected,
    required this.onAccountSelected,
    required this.onGroupSelected,
    required this.onSearchChanged,
    required this.onAddGroupPressed,
  });

  final DashboardState state;
  final ValueChanged<NavSection> onSectionSelected;
  final ValueChanged<String> onAccountSelected;
  final ValueChanged<String?> onGroupSelected;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddGroupPressed;

  static const List<({NavSection section, String label, IconData icon})>
      _navItems = [
    (
      section: NavSection.overview,
      label: '概览',
      icon: Icons.grid_view_rounded,
    ),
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
    (
      section: NavSection.sip,
      label: '定投计划',
      icon: Icons.autorenew_rounded,
    ),
    (
      section: NavSection.calendar,
      label: '收益日历',
      icon: Icons.calendar_today_outlined,
    ),
    (
      section: NavSection.settings,
      label: '设置',
      icon: Icons.settings_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final accounts = state.accounts;

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          right: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand wordmark
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.show_chart_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'FundForMe',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Account switcher card
              PopupMenuButton<String>(
                tooltip: '切换账户',
                offset: const Offset(0, 56),
                color: AppColors.surface,
                elevation: 4,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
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
                                  ? AppColors.accent
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              account,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: account == state.selectedAccount
                                    ? FontWeight.w600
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: AppRadii.pillRadius,
                        ),
                        child: Center(
                          child: Text(
                            state.selectedAccount.isNotEmpty
                                ? state.selectedAccount.characters.first
                                : '全',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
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
                                fontSize: 13,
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
              const SizedBox(height: 14),

              // Soft search input
              TextField(
                onChanged: onSearchChanged,
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
                decoration: InputDecoration(
                  hintText: '搜索基金代码 / 名称',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  fillColor: AppColors.subtleFill,
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.controlRadius,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Primary navigation items
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const SizedBox(height: 16),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 16),

                      // Watch groups header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Text(
                              '自选分组',
                              style: AppTextStyles.labelMuted(fontSize: 12),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: onAddGroupPressed,
                              borderRadius: AppRadii.pillRadius,
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // "All" group toggle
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
          ),
        ),
      ),
    );
  }

  int _groupCount(WatchGroup group) {
    return state.holdings
        .where(
          (h) =>
              h.groupName == group.name || group.fundCodes.contains(h.code),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.controlRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: AppRadii.controlRadius,
            border: Border.all(
              color: selected ? AppColors.border : Colors.transparent,
              width: 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.ink : AppColors.muted,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.ink : AppColors.inkSecondary,
                ),
              ),
            ],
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.controlRadius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.subtleFill : Colors.transparent,
              borderRadius: AppRadii.controlRadius,
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.folder_rounded
                      : Icons.folder_outlined,
                  size: 16,
                  color: selected ? AppColors.accent : AppColors.muted,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? AppColors.ink : AppColors.inkSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '$count',
                  style: AppTextStyles.tabular(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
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
