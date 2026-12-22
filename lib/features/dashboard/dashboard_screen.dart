import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/fund_providers.dart';
import 'widgets/activity_card.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/bento_helpers.dart';
import 'widgets/fund_dialogs.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final controller = ref.read(dashboardProvider.notifier);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1080;
        final showSidebar = constraints.maxWidth >= 780;

        final sidebar = AppSidebar(
          state: state,
          onSectionSelected: controller.setSection,
          onAccountSelected: controller.setAccount,
          onGroupSelected: controller.setGroup,
          onSearchChanged: controller.setSearchQuery,
          onAddGroupPressed: () => showAddGroupDialog(
            context,
            onAddGroup: controller.addGroup,
          ),
        );

        Widget buildMainContent(BuildContext scaffoldContext) {
          return Column(
            children: [
              _TopHeaderBar(
                dateText:
                    '${BentoFormat.headerDate(DateTime.now())} · ${_marketStatusLabel(DateTime.now())}',
                isRefreshing: state.isRefreshing,
                statusMessage: state.statusMessage,
                onRefresh: controller.refreshQuotes,
                onAddFund: () => showAddFundDialog(
                  scaffoldContext,
                  groups: state.groups,
                  accounts: state.accounts,
                  onSearchRemote: controller.searchRemoteFunds,
                  onAddHolding: controller.addHolding,
                ),
                onMenuTap: showSidebar
                    ? null
                    : () => Scaffold.of(scaffoldContext).openDrawer(),
              ),
              Expanded(
                child: state.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 6, 24, 28),
                        child: _buildSectionBody(
                          scaffoldContext,
                          state,
                          controller,
                          isWide: isWide,
                        ),
                      ),
              ),
            ],
          );
        }

        return Scaffold(
          backgroundColor: AppColors.canvas,
          drawer: showSidebar
              ? null
              : Drawer(
                  backgroundColor: AppColors.surface,
                  child: sidebar,
                ),
          body: Builder(
            builder: (scaffoldContext) {
              final mainContent = buildMainContent(scaffoldContext);
              if (showSidebar) {
                return Row(
                  children: [
                    sidebar,
                    Expanded(child: mainContent),
                  ],
                );
              }
              return mainContent;
            },
          ),
        );
      },
    );
  }

  Widget _buildSectionBody(
    BuildContext context,
    DashboardState state,
    DashboardController controller, {
    required bool isWide,
  }) {
    switch (state.section) {
      case NavSection.overview:
        final centerColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PortfolioChartCard(
              state: state,
              onTimeRangeChanged: controller.setTimeRange,
              onClearSelectedFund: () => controller.selectFund(null),
            ),
            const SizedBox(height: 16),
            ActivityCard(
              trades: state.trades,
              onAddTradePressed: () => showAddTradeDialog(
                context,
                holdings: state.holdings,
                accounts: state.accounts,
                onAddTrade: controller.addTrade,
              ),
            ),
          ],
        );

        final rightRail = HoldingsRail(
          state: state,
          onSelectFund: controller.selectFund,
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 12, child: centerColumn),
              const SizedBox(width: 16),
              SizedBox(width: 320, child: rightRail),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            centerColumn,
            const SizedBox(height: 16),
            rightRail,
          ],
        );

      case NavSection.holdings:
        return HoldingsTableView(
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
        return TradesLedgerView(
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

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    required this.dateText,
    required this.isRefreshing,
    required this.statusMessage,
    required this.onRefresh,
    required this.onAddFund,
    this.onMenuTap,
  });

  final String dateText;
  final bool isRefreshing;
  final String? statusMessage;
  final VoidCallback onRefresh;
  final VoidCallback onAddFund;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
      child: Row(
        children: [
          if (onMenuTap != null) ...[
            IconButton(
              onPressed: onMenuTap,
              icon: const Icon(Icons.menu_rounded, color: AppColors.ink),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Row(
              children: [
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                    letterSpacing: -0.2,
                  ),
                ),
                if (statusMessage != null && statusMessage!.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadii.pillRadius,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        statusMessage!,
                        style: AppTextStyles.labelMuted(fontSize: 11.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: AppColors.surface,
            borderRadius: AppRadii.pillRadius,
            child: InkWell(
              onTap: isRefreshing ? null : onRefresh,
              borderRadius: AppRadii.pillRadius,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.pillRadius,
                  border: Border.all(color: AppColors.border),
                ),
                child: isRefreshing
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.ink,
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: AppColors.ink,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onAddFund,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('添加基金'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: AppRadii.pillRadius),
            ),
          ),
        ],
      ),
    );
  }
}
