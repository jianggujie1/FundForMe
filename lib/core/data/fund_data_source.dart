import '../models/fund_models.dart';

/// Shared contract for fund market data and local portfolio persistence.
abstract class FundDataSource {
  Future<List<FundQuote>> searchFunds(String query);

  Future<FundQuote?> fetchRealtimeQuote(String code);

  Future<NavHistory> fetchNavHistory(String code);

  Future<List<FundHolding>> loadHoldings();

  Future<void> saveHoldings(List<FundHolding> holdings);

  Future<List<WatchGroup>> loadGroups();

  Future<void> saveGroups(List<WatchGroup> groups);

  Future<List<TradeRecord>> loadTrades();

  Future<void> saveTrades(List<TradeRecord> trades);

  Future<List<String>> loadAccounts();

  Future<void> saveAccounts(List<String> accounts);
}
