import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/fund_providers.dart';
import 'widgets/activity_card.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/fund_dialogs.dart';
import 'widgets/glass_helpers.dart';
import 'widgets/holdings_rail.dart';
import 'widgets/portfolio_chart_card.dart';
import 'widgets/secondary_views.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _marketStatusLabel(DateTime now) {
    final hour = now.hour;
    if (now.weekday >= DateTime.saturday) return '休市中';
    if (hour >= 9 && hour < 15) return 'A股交易中';
    return 'A股已收盘';
  }

  String _sectionSubtitle(
    NavSection section,
    DashboardState state,
    DateTime now,
  ) {
    switch (section) {
      case NavSection.overview:
        return '${AppFormat.headerDate(now)} · ${_marketStatusLabel(now)}';
      case NavSection.holdings:
        return '${state.filteredHoldings.length} 只基金 · 市值 ${AppFormat.moneyCompact(state.totalMarketValue)}';
      case NavSection.trades:
        return '${state.trades.length} 笔交易记录';
      case NavSection.sip:
        final codes = state.trades
            .where((t) => t.type == 'sip')
            .map((t) => t.code)
            .toSet();
        return '${codes.length} 个定投计划';
      case NavSection.calendar:
        return '${now.year}年${now.month}月收益日历';
      case NavSection.settings:
        return '本地数据与应用设置';
    }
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

        final title = state.section == NavSection.overview && !isDesktop
            ? 'FundForMe'
            : switch (state.section) {
                NavSection.overview => '总览',
                NavSection.holdings => '持仓明细',
                NavSection.trades => '交易记录',
                NavSection.sip => '定投计划',
                NavSection.calendar => '收益日历',
                NavSection.settings => '设置',
              };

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
            onAccountSelected: (account) {
              controller.setAccount(account);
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
              drawerContext ?? context,
              onAddGroup: controller.addGroup,
            ),
          );
        }

        Widget buildBody(BuildContext scaffoldContext) {
          return Column(
            children: [
              _PageHeader(
                title: title,
                subtitle: _sectionSubtitle(state.section, state, now),
                isMobile: !isDesktop,
                isRefreshing: state.isRefreshing,
                statusMessage: state.statusMessage,
                calendarActive: state.section == NavSection.calendar,
                onMenuTap: isDesktop
                    ? null
                    : () => Scaffold.of(scaffoldContext).openDrawer(),
                onCalendarTap: () => controller.setSection(
                  state.section == NavSection.calendar
                      ? NavSection.overview
                      : NavSection.calendar,
                ),
                onRefresh: controller.refreshQuotes,
                onAddFund: () => showAddFundDialog(
                  scaffoldContext,
                  groups: state.groups,
                  accounts: state.accounts,
                  onSearchRemote: controller.searchRemoteFunds,
                  onAddHolding: controller.addHolding,
                ),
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
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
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
      case NavSection.overview:
        final chart = PortfolioChartCard(
          state: state,
          onTimeRangeChanged: controller.setTimeRange,
          onClearSelectedFund: () => controller.selectFund(null),
        );
        final activity = ActivityCard(
          trades: state.trades,
          onAddTradePressed: () => showAddTradeDialog(
            context,
            holdings: state.holdings,
            accounts: state.accounts,
            onAddTrade: controller.addTrade,
          ),
        );
        final rail = HoldingsRail(
          state: state,
          onSelectFund: controller.selectFund,
          onViewAll: () => controller.setSection(NavSection.holdings),
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [chart, const SizedBox(height: 16), activity],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(width: 336, child: rail),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            chart,
            const SizedBox(height: 14),
            rail,
            const SizedBox(height: 14),
            activity,
          ],
        );

      case NavSection.holdings:
        return HoldingsListView(
          state: state,
          onAddHoldingPressed: () => showAddFundDialog(
            context,
            groups: state.groups,
            accounts: state.accounts,
            onSearchRemote: controller.searchRemoteFunds,
            onAddHolding: controller.addHolding,
          ),
          onRemoveHolding: controller.removeHolding,
          onSelectFund: (code) {
            controller.selectFund(code);
            controller.setSection(NavSection.overview);
          },
        );

      case NavSection.trades:
        return TradesView(
          trades: state.trades,
          onAddTradePressed: () => showAddTradeDialog(
            context,
            holdings: state.holdings,
            accounts: state.accounts,
            onAddTrade: controller.addTrade,
          ),
        );

      case NavSection.sip:
        return SipPlansView(
          trades: state.trades,
          holdings: state.holdings,
          onAddTradePressed: () => showAddTradeDialog(
            context,
            holdings: state.holdings,
            accounts: state.accounts,
            onAddTrade: controller.addTrade,
          ),
        );

      case NavSection.calendar:
        return ProfitCalendarView(points: state.portfolioPoints);

      case NavSection.settings:
        return SettingsView(
          state: state,
          onRefresh: controller.refreshQuotes,
          onExportJson: controller.exportJson,
          onImportJson: controller.importJson,
          onResetSeed: controller.resetToSeedData,
        );
    }
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.isMobile,
    required this.isRefreshing,
    required this.statusMessage,
    required this.calendarActive,
    required this.onCalendarTap,
    required this.onRefresh,
    required this.onAddFund,
    this.onMenuTap,
  });

  final String title;
  final String subtitle;
  final bool isMobile;
  final bool isRefreshing;
  final String? statusMessage;
  final bool calendarActive;
  final VoidCallback onCalendarTap;
  final VoidCallback onRefresh;
  final VoidCallback onAddFund;
  final VoidCallback? onMenuTap;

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
                  tooltip: '账户与筛选',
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
                icon: calendarActive
                    ? Icons.close_rounded
                    : Icons.calendar_month_outlined,
                tooltip: calendarActive ? '返回总览' : '收益日历',
                onPressed: onCalendarTap,
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: Icons.refresh_rounded,
                tooltip: '同步最新估值',
                onPressed: onRefresh,
                loading: isRefreshing,
              ),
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
    (section: NavSection.overview, label: '概览', icon: Icons.grid_view_rounded),
    (
      section: NavSection.holdings,
      label: '持仓',
      icon: Icons.account_balance_wallet_outlined,
    ),
    (
      section: NavSection.trades,
      label: '交易',
      icon: Icons.receipt_long_outlined,
    ),
    (section: NavSection.sip, label: '定投', icon: Icons.autorenew_rounded),
    (section: NavSection.settings, label: '设置', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 32,
      blur: 28,
      padding: const EdgeInsets.all(6),
      fill: AppColors.glassFillStrong,
      shadows: AppShadows.floating,
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _BottomNavItem(
                label: item.label,
                icon: item.icon,
                selected:
                    section == item.section ||
                    (item.section == NavSection.overview &&
                        section == NavSection.calendar),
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
