import '../core/analytics/nav_series_builder.dart';
import '../core/data/fund_data_source.dart';
import '../core/models/fund_models.dart';
import 'eastmoney_fund_api.dart';
import 'local_store.dart';
import 'seed_data.dart';

class FundRepository implements FundDataSource {
  FundRepository({LocalStore? store, EastmoneyFundApi? api})
    : _store = store ?? LocalStore(),
      _api = api ?? EastmoneyFundApi();

  final LocalStore _store;
  final EastmoneyFundApi _api;

  @override
  Future<List<FundQuote>> searchFunds(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final remote = await _api.searchFunds(trimmed);
    if (remote.isNotEmpty) return remote;

    // Fallback to local/seed holdings when offline or rate-limited.
    final local = await loadHoldings();
    final lower = trimmed.toLowerCase();
    final now = DateTime.now();
    return local
        .where(
          (h) =>
              h.code.toLowerCase().contains(lower) ||
              h.name.toLowerCase().contains(lower),
        )
        .map(
          (h) => FundQuote(
            code: h.code,
            name: h.name,
            nav: h.latestNav,
            navDate:
                '${h.updatedAt.year}-${h.updatedAt.month.toString().padLeft(2, '0')}-${h.updatedAt.day.toString().padLeft(2, '0')}',
            estimatedNav: h.latestNav,
            estimatedChangePercent: h.estimatedChangePercent,
            dayChangePercent: h.dayChangePercent,
            updatedAt: now,
            category: h.groupName,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<FundQuote?> fetchRealtimeQuote(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;
    return _api.fetchRealtimeQuote(trimmed);
  }

  @override
  Future<NavHistory> fetchNavHistory(String code) async {
    final remote = await _api.fetchNavHistory(code);
    if (remote.isEmpty) return const NavHistory.empty();
    return buildNavHistory(points: remote);
  }

  @override
  Future<List<FundHolding>> loadHoldings() async {
    final saved = await _store.readHoldings();
    if (saved != null) return saved;

    final seed = SeedData.holdings();
    await _store.writeHoldings(seed);
    await _store.writeLastUpdatedAt(DateTime.now());
    return seed;
  }

  @override
  Future<void> saveHoldings(List<FundHolding> holdings) async {
    await _store.writeHoldings(holdings);
    await _store.writeLastUpdatedAt(DateTime.now());
  }

  @override
  Future<List<WatchGroup>> loadGroups() async {
    final saved = await _store.readGroups();
    if (saved != null) return saved;

    final seed = SeedData.groups();
    await _store.writeGroups(seed);
    return seed;
  }

  @override
  Future<void> saveGroups(List<WatchGroup> groups) async {
    await _store.writeGroups(groups);
  }

  @override
  Future<List<TradeRecord>> loadTrades() async {
    final saved = await _store.readTrades();
    if (saved != null) return saved;

    final seed = SeedData.trades();
    await _store.writeTrades(seed);
    return seed;
  }

  @override
  Future<void> saveTrades(List<TradeRecord> trades) async {
    await _store.writeTrades(trades);
  }

  @override
  Future<List<String>> loadAccounts() async {
    final saved = await _store.readAccounts();
    if (saved != null) return saved;

    final seed = SeedData.accounts();
    await _store.writeAccounts(seed);
    return seed;
  }

  @override
  Future<void> saveAccounts(List<String> accounts) async {
    await _store.writeAccounts(accounts);
  }

  Future<DateTime?> loadLastUpdatedAt() => _store.readLastUpdatedAt();

  Future<String> exportAllJson() => _store.exportAllJson();

  Future<bool> importAllJson(String raw) => _store.importAllJson(raw);

  Future<void> resetToSeedData() async {
    await _store.clearAll();
    await _store.writeHoldings(SeedData.holdings());
    await _store.writeGroups(SeedData.groups());
    await _store.writeTrades(SeedData.trades());
    await _store.writeAccounts(SeedData.accounts());
    await _store.writeLastUpdatedAt(DateTime.now());
  }
}
