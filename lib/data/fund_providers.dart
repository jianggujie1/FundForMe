import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/fund_data_source.dart';
import '../core/models/fund_models.dart';
import 'fund_repository.dart';
import 'seed_data.dart';

enum NavSection {
  overview,
  holdings,
  trades,
  sip,
  calendar,
  settings,
}

@immutable
class DashboardState {
  const DashboardState({
    this.section = NavSection.overview,
    this.selectedAccount = SeedData.allAccountsLabel,
    this.selectedGroupId,
    this.searchQuery = '',
    this.timeRange = TimeRange.monthly,
    this.selectedFundCode,
    this.holdings = const [],
    this.groups = const [],
    this.trades = const [],
    this.portfolioPoints = const [],
    this.selectedFundNav = const [],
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
  final List<PortfolioPoint> portfolioPoints;
  final List<NavPoint> selectedFundNav;
  final bool isLoading;
  final bool isRefreshing;
  final String? statusMessage;
  final DateTime lastUpdated;

  List<String> get accounts {
    final set = <String>{SeedData.allAccountsLabel};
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

    return holdings.where((h) {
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
    }).toList(growable: false);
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
    List<PortfolioPoint>? portfolioPoints,
    List<NavPoint>? selectedFundNav,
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
      portfolioPoints: portfolioPoints ?? this.portfolioPoints,
      selectedFundNav: selectedFundNav ?? this.selectedFundNav,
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
      portfolioPoints:
          SeedData.generatePortfolioPoints(seedHoldings, TimeRange.monthly),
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
      DateTime lastUpdated = DateTime.now();
      final source = _source;
      if (source is FundRepository) {
        lastUpdated = await source.loadLastUpdatedAt() ?? lastUpdated;
      }

      final next = state.copyWith(
        holdings: holdings,
        groups: groups,
        trades: trades,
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
    final next = state.copyWith(timeRange: range);
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        range,
      ),
    );
    final selectedCode = state.selectedFundCode;
    if (selectedCode != null && selectedCode.isNotEmpty) {
      Future.microtask(() => _loadSelectedFundNav(selectedCode, range));
    }
  }

  Future<void> selectFund(String? code) async {
    if (code == null || code.isEmpty) {
      state = state.copyWith(
        clearSelectedFundCode: true,
        selectedFundNav: const [],
      );
      return;
    }

    final holding = state.holdings.cast<FundHolding?>().firstWhere(
          (h) => h?.code == code,
          orElse: () => null,
        );
    final previewNav = holding != null
        ? SeedData.generateFallbackNavHistory(holding, state.timeRange)
        : const <NavPoint>[];

    state = state.copyWith(
      selectedFundCode: code,
      selectedFundNav: previewNav,
    );
    await _loadSelectedFundNav(code, state.timeRange);
  }

  Future<void> _loadSelectedFundNav(String code, TimeRange range) async {
    final nav = await _source.fetchNavHistory(code, range: range);
    if (state.selectedFundCode == code && state.timeRange == range) {
      state = state.copyWith(selectedFundNav: nav);
    }
  }

  Future<void> refreshQuotes() async {
    if (state.isRefreshing) return;
    state = state.copyWith(
      isRefreshing: true,
      statusMessage: '正在同步最新估值…',
    );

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

  Future<void> addHolding(FundHolding holding) async {
    final existingIndex =
        state.holdings.indexWhere((h) => h.code == holding.code);
    final updatedHoldings = [...state.holdings];
    if (existingIndex >= 0) {
      updatedHoldings[existingIndex] = holding;
    } else {
      updatedHoldings.add(holding);
    }

    await _source.saveHoldings(updatedHoldings);

    // Ensure matching group includes this fund code.
    final updatedGroups = state.groups.map((group) {
      if (group.name == holding.groupName &&
          !group.fundCodes.contains(holding.code)) {
        return group.copyWith(fundCodes: [...group.fundCodes, holding.code]);
      }
      return group;
    }).toList(growable: false);
    await _source.saveGroups(updatedGroups);

    final next = state.copyWith(
      holdings: updatedHoldings,
      groups: updatedGroups,
      lastUpdated: DateTime.now(),
      statusMessage: '已保存持仓 ${holding.name}',
    );
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
  }

  Future<void> removeHolding(String code) async {
    final updatedHoldings =
        state.holdings.where((h) => h.code != code).toList(growable: false);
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
      selectedFundNav:
          state.selectedFundCode == code ? const [] : state.selectedFundNav,
      lastUpdated: DateTime.now(),
      statusMessage: '已移除持仓 $code',
    );
    state = next.copyWith(
      portfolioPoints: SeedData.generatePortfolioPoints(
        next.filteredHoldings,
        next.timeRange,
      ),
    );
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
    final updatedTrades = [trade, ...state.trades];
    await _source.saveTrades(updatedTrades);
    state = state.copyWith(
      trades: updatedTrades,
      lastUpdated: DateTime.now(),
      statusMessage: '已记录交易 ${trade.fundName}',
    );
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

      await _source.saveHoldings(holdings);
      await _source.saveGroups(groups);
      await _source.saveTrades(trades);

      final next = state.copyWith(
        holdings: holdings,
        groups: groups,
        trades: trades,
        clearSelectedFundCode: true,
        selectedFundNav: const [],
        lastUpdated: DateTime.now(),
        statusMessage: '已成功导入 ${holdings.length} 条持仓数据',
      );
      state = next.copyWith(
        portfolioPoints: SeedData.generatePortfolioPoints(
          next.filteredHoldings,
          next.timeRange,
        ),
      );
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
      portfolioPoints:
          SeedData.generatePortfolioPoints(holdings, state.timeRange),
      statusMessage: '已恢复示例持仓数据',
      lastUpdated: DateTime.now(),
    );
    state = next;
  }
}
