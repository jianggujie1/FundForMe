import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/fund_data_source.dart';
import '../core/models/fund_models.dart';
import 'fund_repository.dart';
import 'seed_data.dart';

enum NavSection { funds, settings }

@immutable
class DashboardState {
  const DashboardState({
    this.section = NavSection.funds,
    this.selectedAccount = SeedData.allAccountsLabel,
    this.selectedGroupId,
    this.searchQuery = '',
    this.timeRange = TimeRange.monthly,
    this.selectedFundCode,
    this.holdings = const [],
    this.groups = const [],
    this.trades = const [],
    this.accountLabels = const [],
    this.portfolioPoints = const [],
    this.selectedFundNavHistory = const NavHistory.empty(),
    this.isLoading = false,
    this.isRefreshing = false,
    this.statusMessage,
    required this.lastUpdated,
  });

  final NavSection section;
  final String selectedAccount;
  final String? selectedGroupId;
  final String searchQuery;
  final TimeRange timeRange;
  final String? selectedFundCode;
  final List<FundHolding> holdings;
  final List<WatchGroup> groups;
  final List<TradeRecord> trades;
  final List<String> accountLabels;
  final List<PortfolioPoint> portfolioPoints;
  final NavHistory selectedFundNavHistory;
  final bool isLoading;
  final bool isRefreshing;
  final String? statusMessage;
  final DateTime lastUpdated;

  List<String> get accounts {
    final set = <String>{SeedData.allAccountsLabel};
    for (final a in accountLabels) {
      if (a.trim().isNotEmpty) {
        set.add(a.trim());
      }
    }
    for (final h in holdings) {
      if (h.account.trim().isNotEmpty) {
        set.add(h.account.trim());
      }
    }
    return set.toList(growable: false);
  }

  List<FundHolding> get filteredHoldings {
    final query = searchQuery.trim().toLowerCase();
    WatchGroup? activeGroup;
    if (selectedGroupId != null) {
      for (final group in groups) {
        if (group.id == selectedGroupId) {
          activeGroup = group;
          break;
        }
      }
    }

    return holdings
        .where((h) {
          if (selectedAccount != SeedData.allAccountsLabel &&
              h.account != selectedAccount) {
            return false;
          }
          if (activeGroup != null) {
            final inCodes = activeGroup.fundCodes.contains(h.code);
            final inName = h.groupName == activeGroup.name;
            if (!inCodes && !inName) return false;
          }
          if (query.isNotEmpty) {
            final matchesCode = h.code.toLowerCase().contains(query);
            final matchesName = h.name.toLowerCase().contains(query);
            final matchesGroup = h.groupName.toLowerCase().contains(query);
            if (!matchesCode && !matchesName && !matchesGroup) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  double get totalMarketValue =>
      filteredHoldings.fold<double>(0.0, (sum, h) => sum + h.marketValue);

  double get totalCostBasis =>
      filteredHoldings.fold<double>(0.0, (sum, h) => sum + h.costBasis);

  double get totalProfit => totalMarketValue - totalCostBasis;

  double get totalProfitPercent =>
      totalCostBasis == 0 ? 0.0 : (totalProfit / totalCostBasis) * 100;

  double get totalDayProfit =>
      filteredHoldings.fold<double>(0.0, (sum, h) => sum + h.dayProfit);

  double get totalDayChangePercent {
    final prevTotal = totalMarketValue - totalDayProfit;
    if (prevTotal <= 0) return 0.0;
    return (totalDayProfit / prevTotal) * 100;
  }

  FundHolding? get selectedFund {
    final code = selectedFundCode;
    if (code == null || code.isEmpty) return null;
    for (final h in holdings) {
      if (h.code == code) return h;
    }
    return null;
  }

  DashboardState copyWith({
    NavSection? section,
    String? selectedAccount,
    String? selectedGroupId,
    bool clearSelectedGroupId = false,
    String? searchQuery,
    TimeRange? timeRange,
    String? selectedFundCode,
    bool clearSelectedFundCode = false,
    List<FundHolding>? holdings,
    List<WatchGroup>? groups,
    List<TradeRecord>? trades,
    List<String>? accountLabels,
    List<PortfolioPoint>? portfolioPoints,
    NavHistory? selectedFundNavHistory,
    bool? isLoading,
    bool? isRefreshing,
    String? statusMessage,
    bool clearStatusMessage = false,
    DateTime? lastUpdated,
  }) {
    return DashboardState(
      section: section ?? this.section,
      selectedAccount: selectedAccount ?? this.selectedAccount,
      selectedGroupId: clearSelectedGroupId
          ? null
          : (selectedGroupId ?? this.selectedGroupId),
      searchQuery: searchQuery ?? this.searchQuery,
      timeRange: timeRange ?? this.timeRange,
      selectedFundCode: clearSelectedFundCode
          ? null
          : (selectedFundCode ?? this.selectedFundCode),
      holdings: holdings ?? this.holdings,
      groups: groups ?? this.groups,
      trades: trades ?? this.trades,
      accountLabels: accountLabels ?? this.accountLabels,
      portfolioPoints: portfolioPoints ?? this.portfolioPoints,
      selectedFundNavHistory:
          selectedFundNavHistory ?? this.selectedFundNavHistory,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

final fundDataSourceProvider = Provider<FundDataSource>(
  (ref) => FundRepository(),
);

final dashboardProvider = NotifierProvider<DashboardController, DashboardState>(
  DashboardController.new,
);

class DashboardController extends Notifier<DashboardState> {
  FundDataSource get _source => ref.read(fundDataSourceProvider);

  @override
  DashboardState build() {
    final seedHoldings = SeedData.holdings();
    final seedGroups = SeedData.groups();
    final seedTrades = SeedData.trades();
    final initialState = DashboardState(
      holdings: seedHoldings,
      groups: seedGroups,
      trades: seedTrades,
      accountLabels: SeedData.accounts(),
      portfolioPoints: SeedData.generatePortfolioPoints(
        seedHoldings,
        TimeRange.monthly,
      ),
      isLoading: true,
      lastUpdated: DateTime.now(),
    );
    Future.microtask(_initialize);
    return initialState;
  }

  Future<void> _initialize() async {
    try {
      final holdings = await _source.loadHoldings();
      final groups = await _source.loadGroups();
      final trades = await _source.loadTrades();
      final accountLabels = await _source.loadAccounts();
      DateTime lastUpdated = DateTime.now();
      final source = _source;
      if (source is FundRepository) {
        lastUpdated = await source.loadLastUpdatedAt() ?? lastUpdated;
      }

      final next = state.copyWith(
        holdings: holdings,
        groups: groups,
        trades: trades,
        accountLabels: accountLabels,
        isLoading: false,
        lastUpdated: lastUpdated,
        clearStatusMessage: true,
      );
      state = next.copyWith(
        portfolioPoints: SeedData.generatePortfolioPoints(
          next.filteredHoldings,
          next.timeRange,
        ),
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        statusMessage: '本地数据加载失败，已使用示例数据',
      );
    }
  }

  void setSection(NavSection section) {
    state = state.copyWith(section: section, clearStatusMessage: true);
  }

  void setAccount(String account) {
    final next = state.copyWith(
      selectedAccount: account,
      clearStatusMessage: true,
    );
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  void setGroup(String? groupId) {
    final next = groupId == null
        ? state.copyWith(clearSelectedGroupId: true, clearStatusMessage: true)
        : state.copyWith(selectedGroupId: groupId, clearStatusMessage: true);
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  void setSearchQuery(String query) {
    final next = state.copyWith(searchQuery: query);
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  void setTimeRange(TimeRange range) {
    final selectedCode = state.selectedFundCode;
    final currentHistory = state.selectedFundNavHistory;
    final nextHistory =
        selectedCode != null &&
            currentHistory.source == NavHistorySource.fallback &&
            currentHistory.points.isNotEmpty
        ? NavHistory.fallback(points: _fallbackNavPoints(selectedCode, range))
        : currentHistory;
    final next = state.copyWith(
      timeRange: range,
      selectedFundNavHistory: nextHistory,
    );
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        range,
      ),
    );
  }

  Future<void> selectFund(String? code) async {
    if (code == null || code.isEmpty) {
      state = state.copyWith(
        clearSelectedFundCode: true,
        selectedFundNavHistory: const NavHistory.empty(),
      );
      return;
    }

    state = state.copyWith(
      selectedFundCode: code,
      selectedFundNavHistory: const NavHistory.empty(),
    );
    await _loadSelectedFundNav(code);
  }

  Future<void> _loadSelectedFundNav(String code) async {
    final history = await _source.fetchNavHistory(code);
    if (state.selectedFundCode != code) return;
    final resolved = history.points.isNotEmpty
        ? history
        : NavHistory.fallback(
            points: _fallbackNavPoints(code, state.timeRange),
          );
    state = state.copyWith(selectedFundNavHistory: resolved);
  }

  List<NavPoint> _fallbackNavPoints(String code, TimeRange range) {
    final holding =
        state.holdings.cast<FundHolding?>().firstWhere(
          (h) => h?.code == code,
          orElse: () => null,
        ) ??
        FundHolding(
          code: code,
          name: code,
          account: '支付宝',
          groupName: '核心宽基',
          shares: 0,
          costNav: 1.0,
          latestNav: 1.0,
          dayChangePercent: 0.0,
          estimatedChangePercent: 0.0,
          updatedAt: DateTime.now(),
        );
    return SeedData.generateFallbackNavHistory(holding, range);
  }

  Future<void> refreshQuotes() async {
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, statusMessage: '正在同步最新估值…');

    final updated = <FundHolding>[];
    var successCount = 0;

    for (final holding in state.holdings) {
      final quote = await _source.fetchRealtimeQuote(holding.code);
      if (quote != null) {
        successCount++;
        final nextNav = quote.estimatedNav > 0
            ? quote.estimatedNav
            : (quote.nav > 0 ? quote.nav : holding.latestNav);
        updated.add(
          holding.copyWith(
            name: quote.name.isNotEmpty ? quote.name : holding.name,
            latestNav: nextNav,
            estimatedChangePercent: quote.estimatedChangePercent,
            dayChangePercent: quote.dayChangePercent != 0
                ? quote.dayChangePercent
                : quote.estimatedChangePercent,
            updatedAt: quote.updatedAt,
          ),
        );
      } else {
        updated.add(holding);
      }
    }

    final now = DateTime.now();
    await _source.saveHoldings(updated);

    final next = state.copyWith(
      holdings: updated,
      isRefreshing: false,
      lastUpdated: now,
      statusMessage: successCount > 0
          ? '已更新 $successCount/${updated.length} 只基金估值'
          : '当前离线，已保留本地数据',
    );
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  DashboardState _withPortfolio(DashboardState next) {
    return next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  /// Moves [code] into the group named [groupName] (empty means ungrouped)
  /// while removing it from every other group.
  List<WatchGroup> _syncGroupsForCode(
    List<WatchGroup> groups,
    String code,
    String groupName,
  ) {
    return groups
        .map((group) {
          final codes = group.fundCodes.where((c) => c != code).toList();
          if (groupName.isNotEmpty &&
              group.name == groupName &&
              !codes.contains(code)) {
            codes.add(code);
          }
          return group.copyWith(fundCodes: codes);
        })
        .toList(growable: false);
  }

  String _defaultGroupName(List<WatchGroup> groups) {
    if (groups.isEmpty) return '';
    for (final group in groups) {
      if (group.name == '核心宽基') return group.name;
    }
    return groups.first.name;
  }

  /// Folds a trade into the holdings list. Returns updated holdings/groups.
  ({List<FundHolding> holdings, List<WatchGroup> groups}) _applyTrade(
    List<FundHolding> holdings,
    List<WatchGroup> groups,
    TradeRecord trade,
  ) {
    if (trade.code.isEmpty || trade.shares <= 0) {
      return (holdings: holdings, groups: groups);
    }
    final updated = [...holdings];
    final index = updated.indexWhere((h) => h.code == trade.code);

    if (trade.type == 'sell') {
      if (index < 0) return (holdings: holdings, groups: groups);
      final existing = updated[index];
      final remaining = existing.shares - trade.shares;
      if (remaining <= 1e-6) {
        updated.removeAt(index);
        return (
          holdings: updated,
          groups: _syncGroupsForCode(groups, trade.code, ''),
        );
      }
      updated[index] = existing.copyWith(
        shares: remaining,
        updatedAt: DateTime.now(),
      );
      return (holdings: updated, groups: groups);
    }

    // buy / sip
    final cost = trade.amount > 0 ? trade.amount : trade.shares * trade.nav;
    if (index >= 0) {
      final existing = updated[index];
      final totalShares = existing.shares + trade.shares;
      final totalCost = existing.costNav * existing.shares + cost;
      updated[index] = existing.copyWith(
        shares: totalShares,
        costNav: totalShares > 0 ? totalCost / totalShares : existing.costNav,
        account: trade.account.isNotEmpty ? trade.account : existing.account,
        updatedAt: DateTime.now(),
      );
      return (holdings: updated, groups: groups);
    }

    final groupName = _defaultGroupName(groups);
    updated.add(
      FundHolding(
        code: trade.code,
        name: trade.fundName,
        account: trade.account,
        groupName: groupName,
        shares: trade.shares,
        costNav: trade.shares > 0 ? cost / trade.shares : trade.nav,
        latestNav: trade.nav,
        dayChangePercent: 0,
        estimatedChangePercent: 0,
        updatedAt: DateTime.now(),
      ),
    );
    return (
      holdings: updated,
      groups: _syncGroupsForCode(groups, trade.code, groupName),
    );
  }

  /// Reverses a previously applied trade (used when editing or deleting it).
  ({List<FundHolding> holdings, List<WatchGroup> groups}) _reverseTrade(
    List<FundHolding> holdings,
    List<WatchGroup> groups,
    TradeRecord trade,
  ) {
    final updated = [...holdings];
    final index = updated.indexWhere((h) => h.code == trade.code);

    if (trade.type == 'sell') {
      if (index >= 0) {
        updated[index] = updated[index].copyWith(
          shares: updated[index].shares + trade.shares,
          updatedAt: DateTime.now(),
        );
        return (holdings: updated, groups: groups);
      }
      final groupName = _defaultGroupName(groups);
      updated.add(
        FundHolding(
          code: trade.code,
          name: trade.fundName,
          account: trade.account,
          groupName: groupName,
          shares: trade.shares,
          costNav: trade.nav,
          latestNav: trade.nav,
          dayChangePercent: 0,
          estimatedChangePercent: 0,
          updatedAt: DateTime.now(),
        ),
      );
      return (
        holdings: updated,
        groups: _syncGroupsForCode(groups, trade.code, groupName),
      );
    }

    // reverse buy / sip
    if (index < 0) return (holdings: holdings, groups: groups);
    final existing = updated[index];
    final remainingShares = existing.shares - trade.shares;
    if (remainingShares <= 1e-6) {
      updated.removeAt(index);
      return (
        holdings: updated,
        groups: _syncGroupsForCode(groups, trade.code, ''),
      );
    }
    final cost = trade.amount > 0 ? trade.amount : trade.shares * trade.nav;
    final remainingCost = existing.shares * existing.costNav - cost;
    updated[index] = existing.copyWith(
      shares: remainingShares,
      costNav: remainingCost > 0
          ? remainingCost / remainingShares
          : existing.costNav,
      updatedAt: DateTime.now(),
    );
    return (holdings: updated, groups: groups);
  }

  Future<void> addHolding(FundHolding holding) async {
    final existingIndex = state.holdings.indexWhere(
      (h) => h.code == holding.code,
    );
    final updatedHoldings = [...state.holdings];
    var merged = false;

    if (existingIndex >= 0) {
      final existing = updatedHoldings[existingIndex];
      final totalShares = existing.shares + holding.shares;
      final totalCost =
          existing.shares * existing.costNav + holding.shares * holding.costNav;
      updatedHoldings[existingIndex] = existing.copyWith(
        name: holding.name.isNotEmpty ? holding.name : existing.name,
        account: holding.account,
        groupName: holding.groupName,
        shares: totalShares,
        costNav: totalShares > 0 ? totalCost / totalShares : holding.costNav,
        latestNav: holding.latestNav > 0
            ? holding.latestNav
            : existing.latestNav,
        dayChangePercent: holding.dayChangePercent != 0
            ? holding.dayChangePercent
            : existing.dayChangePercent,
        estimatedChangePercent: holding.estimatedChangePercent != 0
            ? holding.estimatedChangePercent
            : existing.estimatedChangePercent,
        updatedAt: DateTime.now(),
      );
      merged = true;
    } else {
      updatedHoldings.add(holding);
    }

    final updatedGroups = _syncGroupsForCode(
      state.groups,
      holding.code,
      holding.groupName,
    );
    await _source.saveHoldings(updatedHoldings);
    await _source.saveGroups(updatedGroups);

    final next = state.copyWith(
      holdings: updatedHoldings,
      groups: updatedGroups,
      lastUpdated: DateTime.now(),
      statusMessage: merged
          ? '已更新自选基金 ${holding.name}'
          : '已添加自选基金 ${holding.name}',
    );
    state = _withPortfolio(next);
  }

  Future<void> updateHolding(FundHolding holding) async {
    final index = state.holdings.indexWhere((h) => h.code == holding.code);
    if (index < 0) return;
    final updatedHoldings = [...state.holdings];
    updatedHoldings[index] = holding;
    final updatedGroups = _syncGroupsForCode(
      state.groups,
      holding.code,
      holding.groupName,
    );
    await _source.saveHoldings(updatedHoldings);
    await _source.saveGroups(updatedGroups);
    final next = state.copyWith(
      holdings: updatedHoldings,
      groups: updatedGroups,
      lastUpdated: DateTime.now(),
      statusMessage: '已更新自选基金 ${holding.name}',
    );
    state = _withPortfolio(next);
  }

  Future<void> removeHolding(String code) async {
    final updatedHoldings = state.holdings
        .where((h) => h.code != code)
        .toList(growable: false);
    final updatedGroups = state.groups
        .map(
          (g) => g.copyWith(
            fundCodes: g.fundCodes.where((c) => c != code).toList(),
          ),
        )
        .toList(growable: false);

    await _source.saveHoldings(updatedHoldings);
    await _source.saveGroups(updatedGroups);

    final next = state.copyWith(
      holdings: updatedHoldings,
      groups: updatedGroups,
      clearSelectedFundCode: state.selectedFundCode == code,
      selectedFundNavHistory: state.selectedFundCode == code
          ? const NavHistory.empty()
          : state.selectedFundNavHistory,
      lastUpdated: DateTime.now(),
      statusMessage: '已移除自选基金 $code',
    );
    state = _withPortfolio(next);
  }

  Future<void> renameGroup(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final index = state.groups.indexWhere((g) => g.id == id);
    if (index < 0) return;
    if (state.groups.any((g) => g.id != id && g.name == trimmed)) {
      state = state.copyWith(statusMessage: '分组「$trimmed」已存在');
      return;
    }
    final oldName = state.groups[index].name;
    final updatedGroups = [
      for (final g in state.groups)
        if (g.id == id) g.copyWith(name: trimmed) else g,
    ];
    final updatedHoldings = [
      for (final h in state.holdings)
        if (h.groupName == oldName) h.copyWith(groupName: trimmed) else h,
    ];
    await _source.saveGroups(updatedGroups);
    await _source.saveHoldings(updatedHoldings);
    final next = state.copyWith(
      groups: updatedGroups,
      holdings: updatedHoldings,
      statusMessage: '已重命名分组为「$trimmed」',
    );
    state = _withPortfolio(next);
  }

  Future<void> deleteGroup(String id) async {
    final index = state.groups.indexWhere((g) => g.id == id);
    if (index < 0) return;
    final group = state.groups[index];
    final updatedGroups = state.groups
        .where((g) => g.id != id)
        .toList(growable: false);
    final updatedHoldings = [
      for (final h in state.holdings)
        if (h.groupName == group.name) h.copyWith(groupName: '') else h,
    ];
    await _source.saveGroups(updatedGroups);
    await _source.saveHoldings(updatedHoldings);
    final next = state.copyWith(
      groups: updatedGroups,
      holdings: updatedHoldings,
      clearSelectedGroupId: state.selectedGroupId == id,
      statusMessage: '已删除分组「${group.name}」',
    );
    state = _withPortfolio(next);
  }

  Future<void> addAccount(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (state.accounts.contains(trimmed)) {
      state = state.copyWith(statusMessage: '账户「$trimmed」已存在');
      return;
    }
    final updated = [...state.accountLabels, trimmed];
    await _source.saveAccounts(updated);
    state = state.copyWith(
      accountLabels: updated,
      statusMessage: '已创建账户「$trimmed」',
    );
  }

  Future<void> renameAccount(String oldName, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed == oldName) return;
    if (state.accounts.contains(trimmed)) {
      state = state.copyWith(statusMessage: '账户「$trimmed」已存在');
      return;
    }
    final updatedLabels = [
      for (final a in state.accountLabels) a == oldName ? trimmed : a,
    ];
    if (!updatedLabels.contains(trimmed)) updatedLabels.add(trimmed);
    final updatedHoldings = [
      for (final h in state.holdings)
        if (h.account == oldName) h.copyWith(account: trimmed) else h,
    ];
    await _source.saveAccounts(updatedLabels);
    await _source.saveHoldings(updatedHoldings);
    final next = state.copyWith(
      accountLabels: updatedLabels,
      holdings: updatedHoldings,
      selectedAccount: state.selectedAccount == oldName
          ? trimmed
          : state.selectedAccount,
      statusMessage: '已重命名账户为「$trimmed」',
    );
    state = _withPortfolio(next);
  }

  Future<void> deleteAccount(String name) async {
    if (name == SeedData.allAccountsLabel) return;
    final inUse = state.holdings.any((h) => h.account == name);
    if (inUse) {
      state = state.copyWith(statusMessage: '账户「$name」下仍有持仓，无法删除');
      return;
    }
    final updatedLabels = state.accountLabels
        .where((a) => a != name)
        .toList(growable: false);
    await _source.saveAccounts(updatedLabels);
    final next = state.copyWith(
      accountLabels: updatedLabels,
      selectedAccount: state.selectedAccount == name
          ? SeedData.allAccountsLabel
          : state.selectedAccount,
      statusMessage: '已删除账户「$name」',
    );
    state = _withPortfolio(next);
  }

  Future<void> addGroup(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final exists = state.groups.any((g) => g.name == trimmed);
    if (exists) {
      state = state.copyWith(statusMessage: '分组「$trimmed」已存在');
      return;
    }

    final newGroup = WatchGroup(
      id: 'grp_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      fundCodes: const [],
    );
    final updatedGroups = [...state.groups, newGroup];
    await _source.saveGroups(updatedGroups);
    state = state.copyWith(
      groups: updatedGroups,
      statusMessage: '已创建分组「$trimmed」',
    );
  }

  Future<void> addTrade(TradeRecord trade) async {
    final applied = trade.copyWith(appliedToHoldings: true);
    final result = _applyTrade(state.holdings, state.groups, applied);
    final updatedTrades = [applied, ...state.trades];
    await _source.saveHoldings(result.holdings);
    await _source.saveGroups(result.groups);
    await _source.saveTrades(updatedTrades);
    final next = state.copyWith(
      holdings: result.holdings,
      groups: result.groups,
      trades: updatedTrades,
      lastUpdated: DateTime.now(),
      statusMessage: '已记录交易 ${trade.fundName}',
    );
    state = _withPortfolio(next);
  }

  Future<void> updateTrade(TradeRecord updated) async {
    final index = state.trades.indexWhere((t) => t.id == updated.id);
    if (index < 0) return;
    final existing = state.trades[index];

    var holdings = state.holdings;
    var groups = state.groups;
    if (existing.appliedToHoldings) {
      final reversed = _reverseTrade(holdings, groups, existing);
      holdings = reversed.holdings;
      groups = reversed.groups;
    }

    final stored = updated.copyWith(
      appliedToHoldings: existing.appliedToHoldings,
    );
    if (stored.appliedToHoldings) {
      final applied = _applyTrade(holdings, groups, stored);
      holdings = applied.holdings;
      groups = applied.groups;
    }

    final updatedTrades = [...state.trades];
    updatedTrades[index] = stored;
    await _source.saveHoldings(holdings);
    await _source.saveGroups(groups);
    await _source.saveTrades(updatedTrades);

    final next = state.copyWith(
      holdings: holdings,
      groups: groups,
      trades: updatedTrades,
      lastUpdated: DateTime.now(),
      statusMessage: '已更新交易 ${stored.fundName}',
    );
    state = _withPortfolio(next);
  }

  Future<void> deleteTrade(String id) async {
    final index = state.trades.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final existing = state.trades[index];

    var holdings = state.holdings;
    var groups = state.groups;
    if (existing.appliedToHoldings) {
      final reversed = _reverseTrade(holdings, groups, existing);
      holdings = reversed.holdings;
      groups = reversed.groups;
    }

    final updatedTrades = [...state.trades]..removeAt(index);
    await _source.saveHoldings(holdings);
    await _source.saveGroups(groups);
    await _source.saveTrades(updatedTrades);

    final next = state.copyWith(
      holdings: holdings,
      groups: groups,
      trades: updatedTrades,
      lastUpdated: DateTime.now(),
      statusMessage: '已删除交易记录',
    );
    state = _withPortfolio(next);
  }

  Future<List<FundQuote>> searchRemoteFunds(String query) async {
    return _source.searchFunds(query);
  }

  String exportJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'lastUpdatedAt': state.lastUpdated.toIso8601String(),
      'holdings': state.holdings.map((e) => e.toJson()).toList(),
      'groups': state.groups.map((e) => e.toJson()).toList(),
      'trades': state.trades.map((e) => e.toJson()).toList(),
      'accounts': state.accounts
          .where((a) => a != SeedData.allAccountsLabel)
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<bool> importJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        state = state.copyWith(statusMessage: '导入失败：JSON 格式无效');
        return false;
      }

      final holdingsRaw = decoded['holdings'];
      final groupsRaw = decoded['groups'];
      final tradesRaw = decoded['trades'];
      if (holdingsRaw is! List || groupsRaw is! List || tradesRaw is! List) {
        state = state.copyWith(statusMessage: '导入失败：缺少必要字段');
        return false;
      }

      final holdings = holdingsRaw
          .whereType<Map<String, dynamic>>()
          .map(FundHolding.fromJson)
          .toList(growable: false);
      final groups = groupsRaw
          .whereType<Map<String, dynamic>>()
          .map(WatchGroup.fromJson)
          .toList(growable: false);
      final trades = tradesRaw
          .whereType<Map<String, dynamic>>()
          .map(TradeRecord.fromJson)
          .toList(growable: false);

      final version = decoded['version'];
      if (version != null && version != 1) {
        state = state.copyWith(statusMessage: '导入失败：不支持的备份版本');
        return false;
      }

      final accountsRaw = decoded['accounts'];
      final accountLabels = accountsRaw is List
          ? accountsRaw
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty && e != SeedData.allAccountsLabel)
                .toList(growable: false)
          : {
              for (final h in holdings)
                if (h.account.isNotEmpty) h.account,
            }.toList(growable: false);

      await _source.saveHoldings(holdings);
      await _source.saveGroups(groups);
      await _source.saveTrades(trades);
      await _source.saveAccounts(accountLabels);

      final next = state.copyWith(
        holdings: holdings,
        groups: groups,
        trades: trades,
        accountLabels: accountLabels,
        selectedAccount: SeedData.allAccountsLabel,
        clearSelectedGroupId: true,
        searchQuery: '',
        clearSelectedFundCode: true,
        selectedFundNavHistory: const NavHistory.empty(),
        lastUpdated: DateTime.now(),
        statusMessage: '已成功导入 ${holdings.length} 条持仓数据',
      );
      state = _withPortfolio(next);
      return true;
    } catch (_) {
      state = state.copyWith(statusMessage: '导入失败：解析异常');
      return false;
    }
  }

  Future<void> resetToSeedData() async {
    final source = _source;
    if (source is FundRepository) {
      await source.resetToSeedData();
    } else {
      await _source.saveHoldings(SeedData.holdings());
      await _source.saveGroups(SeedData.groups());
      await _source.saveTrades(SeedData.trades());
    }

    final holdings = SeedData.holdings();
    final next = DashboardState(
      section: state.section,
      timeRange: state.timeRange,
      holdings: holdings,
      groups: SeedData.groups(),
      trades: SeedData.trades(),
      accountLabels: SeedData.accounts(),
      portfolioPoints: SeedData.generatePortfolioPoints(
        holdings,
        state.timeRange,
      ),
      statusMessage: '已恢复示例自选基金',
      lastUpdated: DateTime.now(),
    );
    state = next;
  }
}
