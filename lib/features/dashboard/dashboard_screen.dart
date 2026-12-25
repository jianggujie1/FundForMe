import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/fund_providers.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/fund_dialogs.dart';
import 'widgets/glass_helpers.dart';
import 'widgets/holdings_rail.dart';
import 'widgets/portfolio_chart_card.dart';
import 'widgets/settings_view.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _marketStatusLabel(DateTime now) {
    final hour = now.hour;
    if (now.weekday >= DateTime.saturday) return '休市中';
    if (hour >= 9 && hour < 15) return 'A股交易中';
    return 'A股已收盘';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final controller = ref.read(dashboardProvider.notifier);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1024;
        final gutter = isDesktop ? 28.0 : 16.0;
        final now = DateTime.now();

        final title = state.section == NavSection.funds ? '自选基金' : '设置';
        final subtitle = state.section == NavSection.funds
            ? '${state.filteredHoldings.length} 只基金 · ${AppFormat.headerDate(now)} · ${_marketStatusLabel(now)}'
            : '行情刷新与本地自选数据';

        void closeDrawerIfNeeded(BuildContext drawerContext) {
          if (Navigator.of(drawerContext).canPop()) {
            Navigator.of(drawerContext).pop();
          }
        }

        Widget buildSidebar({
          required bool showBrand,
          required bool closeOnSelect,
          BuildContext? drawerContext,
        }) {
          final dialogContext = drawerContext ?? context;
          return AppSidebar(
            state: state,
            showNavigation: isDesktop,
            showBrand: showBrand,
            onSectionSelected: (section) {
              controller.setSection(section);
              if (closeOnSelect && drawerContext != null) {
                closeDrawerIfNeeded(drawerContext);
              }
            },
            onGroupSelected: (groupId) {
              controller.setGroup(groupId);
              if (closeOnSelect && drawerContext != null) {
                closeDrawerIfNeeded(drawerContext);
              }
            },
            onSearchChanged: controller.setSearchQuery,
            onAddGroupPressed: () => showAddGroupDialog(
              dialogContext,
              onAddGroup: controller.addGroup,
            ),
            onRenameGroup: (group) => showGroupDialog(
              dialogContext,
              title: '重命名分组',
              initialName: group.name,
              confirmLabel: '保存',
              onSubmit: (name) => controller.renameGroup(group.id, name),
            ),
            onDeleteGroup: (group) async {
              final confirmed = await showConfirmDialog(
                dialogContext,
                title: '删除分组',
                message: '确认删除分组「${group.name}」？组内基金将变为未分组，自选本身不会被删除。',
                confirmLabel: '删除',
                destructive: true,
              );
              if (confirmed) {
                await controller.deleteGroup(group.id);
              }
            },
          );
        }

        Widget buildBody(BuildContext scaffoldContext) {
          return Column(
            children: [
              _PageHeader(
                title: title,
                subtitle: subtitle,
                isMobile: !isDesktop,
                isRefreshing: state.isRefreshing,
                statusMessage: state.statusMessage,
                onMenuTap: isDesktop
                    ? null
                    : () => Scaffold.of(scaffoldContext).openDrawer(),
                onRefresh: controller.refreshQuotes,
                onAddFund: state.section == NavSection.funds
                    ? () => showAddFundDialog(
                        scaffoldContext,
                        groups: state.groups,
                        onSearchRemote: controller.searchRemoteFunds,
                        onAddHolding: controller.addHolding,
                      )
                    : null,
              ),
              Expanded(
                child: state.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.ink,
                          strokeWidth: 2.4,
                        ),
                      )
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          6,
                          gutter,
                          isDesktop ? 32 : 24,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1240),
                            child: _buildSectionBody(
                              scaffoldContext,
                              state,
                              controller,
                              isDesktop: isDesktop,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        }

        final scaffold = Scaffold(
          backgroundColor: Colors.transparent,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 318,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.glassFillStrong,
                      border: Border(
                        right: BorderSide(
                          color: AppColors.glassBorder,
                          width: 1,
                        ),
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Builder(
                          builder: (drawerContext) => buildSidebar(
                            showBrand: false,
                            closeOnSelect: true,
                            drawerContext: drawerContext,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          body: SafeArea(
            bottom: false,
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                        child: SizedBox(
                          width: 272,
                          child: GlassCard(
                            radius: 30,
                            padding: const EdgeInsets.all(16),
                            child: buildSidebar(
                              showBrand: true,
                              closeOnSelect: false,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Builder(
                          builder: (scaffoldContext) =>
                              buildBody(scaffoldContext),
                        ),
                      ),
                    ],
                  )
                : Builder(
                    builder: (scaffoldContext) => buildBody(scaffoldContext),
                  ),
          ),
          bottomNavigationBar: isDesktop
              ? null
              : SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _BottomNav(
                    section: state.section,
                    onSectionSelected: controller.setSection,
                  ),
                ),
        );

        return GlassBackground(child: scaffold);
      },
    );
  }

  Widget _buildSectionBody(
    BuildContext context,
    DashboardState state,
    DashboardController controller, {
    required bool isDesktop,
  }) {
    switch (state.section) {
      case NavSection.funds:
        final funds = state.filteredHoldings;
        if (funds.isEmpty) {
          return _EmptyFundsCard(
            hasAnyFunds: state.holdings.isNotEmpty,
            onAddFund: () => showAddFundDialog(
              context,
              groups: state.groups,
              onSearchRemote: controller.searchRemoteFunds,
              onAddHolding: controller.addHolding,
            ),
          );
        }

        final detail = PortfolioChartCard(
          state: state,
          onTimeRangeChanged: controller.setTimeRange,
          onEditFund: (fund) => showEditHoldingDialog(
            context,
            holding: fund,
            groups: state.groups,
            onSave: controller.updateHolding,
          ),
          onRemoveFund: (fund) async {
            final confirmed = await showConfirmDialog(
              context,
              title: '移除自选基金',
              message: '确认将 ${fund.name}（${fund.code}）移出自选？',
              confirmLabel: '移除',
              destructive: true,
            );
            if (confirmed) {
              await controller.removeHolding(fund.code);
            }
          },
        );
        final watchlist = HoldingsRail(
          state: state,
          onSelectFund: controller.selectFund,
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: detail),
              const SizedBox(width: 16),
              SizedBox(width: 344, child: watchlist),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [detail, const SizedBox(height: 14), watchlist],
        );

      case NavSection.settings:
        return SettingsView(
          state: state,
          onRefresh: controller.refreshQuotes,
          onResetSeed: controller.resetToSeedData,
        );
    }
  }
}

class _EmptyFundsCard extends StatelessWidget {
  const _EmptyFundsCard({required this.hasAnyFunds, required this.onAddFund});

  final bool hasAnyFunds;
  final VoidCallback onAddFund;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.stars_outlined,
              size: 32,
              color: AppColors.mutedLight,
            ),
            const SizedBox(height: 10),
            Text(
              hasAnyFunds ? '当前筛选条件下暂无基金' : '还没有自选基金',
              style: AppTextStyles.tabular(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasAnyFunds ? '尝试清空搜索或切换自选分组' : '搜索基金代码或名称，添加到自选列表',
              style: AppTextStyles.labelMuted(fontSize: 12.5),
            ),
            if (!hasAnyFunds) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAddFund,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('添加基金'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.isMobile,
    required this.isRefreshing,
    required this.statusMessage,
    required this.onRefresh,
    this.onMenuTap,
    this.onAddFund,
  });

  final String title;
  final String subtitle;
  final bool isMobile;
  final bool isRefreshing;
  final String? statusMessage;
  final VoidCallback onRefresh;
  final VoidCallback? onMenuTap;
  final VoidCallback? onAddFund;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 28,
        isMobile ? 10 : 20,
        isMobile ? 16 : 28,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onMenuTap != null) ...[
                GlassIconButton(
                  icon: Icons.menu_rounded,
                  tooltip: '搜索与分组',
                  onPressed: onMenuTap,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.pageTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              GlassIconButton(
                icon: Icons.refresh_rounded,
                tooltip: '同步最新估值',
                onPressed: onRefresh,
                loading: isRefreshing,
              ),
              if (onAddFund != null) ...[
                const SizedBox(width: 8),
                if (isMobile)
                  GlassIconButton(
                    icon: Icons.add_rounded,
                    tooltip: '添加基金',
                    onPressed: onAddFund,
                    filled: true,
                  )
                else
                  FilledButton.icon(
                    onPressed: onAddFund,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('添加基金'),
                  ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: EdgeInsets.only(left: onMenuTap != null ? 54 : 2),
            child: Text(
              subtitle,
              style: AppTextStyles.labelMuted(fontSize: 12.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (statusMessage != null && statusMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.only(left: onMenuTap != null ? 54 : 2),
              child: _StatusPill(message: statusMessage!),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: AppRadii.pillRadius,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.ink,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.tabular(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.section, required this.onSectionSelected});

  final NavSection section;
  final ValueChanged<NavSection> onSectionSelected;

  static const List<({NavSection section, String label, IconData icon})>
  items = [
    (section: NavSection.funds, label: '基金', icon: Icons.show_chart_rounded),
    (section: NavSection.settings, label: '设置', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 32,
      padding: const EdgeInsets.all(6),
      fill: AppColors.glassFillStrong,
      border: const Color(0xFFFFFFFF),
      shadows: AppShadows.floating,
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _BottomNavItem(
                label: item.label,
                icon: item.icon,
                selected: section == item.section,
                onTap: () => onSectionSelected(item.section),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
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
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadii.pillRadius,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.ink : Colors.transparent,
              borderRadius: AppRadii.pillRadius,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.inkSecondary,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  style: AppTextStyles.tabular(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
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
