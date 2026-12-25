import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/fund_models.dart';

class LocalStore {
  LocalStore({this._preferences});

  static const String _holdingsKey = 'fund_for_me.holdings';
  static const String _groupsKey = 'fund_for_me.groups';
  static const String _tradesKey = 'fund_for_me.trades';
  static const String _accountsKey = 'fund_for_me.accounts';
  static const String _lastUpdatedKey = 'fund_for_me.last_updated_at';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<List<FundHolding>?> readHoldings() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_holdingsKey);
    if (raw == null) return null;
    return _decodeList(raw, FundHolding.fromJson);
  }

  Future<void> writeHoldings(List<FundHolding> holdings) async {
    final prefs = await _prefs();
    final encoded = jsonEncode(holdings.map((e) => e.toJson()).toList());
    await prefs.setString(_holdingsKey, encoded);
  }

  Future<List<WatchGroup>?> readGroups() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_groupsKey);
    if (raw == null) return null;
    return _decodeList(raw, WatchGroup.fromJson);
  }

  Future<void> writeGroups(List<WatchGroup> groups) async {
    final prefs = await _prefs();
    final encoded = jsonEncode(groups.map((e) => e.toJson()).toList());
    await prefs.setString(_groupsKey, encoded);
  }

  Future<List<TradeRecord>?> readTrades() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_tradesKey);
    if (raw == null) return null;
    return _decodeList(raw, TradeRecord.fromJson);
  }

  Future<void> writeTrades(List<TradeRecord> trades) async {
    final prefs = await _prefs();
    final encoded = jsonEncode(trades.map((e) => e.toJson()).toList());
    await prefs.setString(_tradesKey, encoded);
  }

  Future<List<String>?> readAccounts() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_accountsKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeAccounts(List<String> accounts) async {
    final prefs = await _prefs();
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  Future<DateTime?> readLastUpdatedAt() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_lastUpdatedKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> writeLastUpdatedAt(DateTime timestamp) async {
    final prefs = await _prefs();
    await prefs.setString(_lastUpdatedKey, timestamp.toIso8601String());
  }

  Future<String> exportAllJson() async {
    final holdings = await readHoldings() ?? const <FundHolding>[];
    final groups = await readGroups() ?? const <WatchGroup>[];
    final trades = await readTrades() ?? const <TradeRecord>[];
    final accounts = await readAccounts() ?? const <String>[];
    final lastUpdatedAt = await readLastUpdatedAt();

    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'lastUpdatedAt': lastUpdatedAt?.toIso8601String(),
      'holdings': holdings.map((e) => e.toJson()).toList(),
      'groups': groups.map((e) => e.toJson()).toList(),
      'trades': trades.map((e) => e.toJson()).toList(),
      'accounts': accounts,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<bool> importAllJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      final holdingsRaw = decoded['holdings'];
      final groupsRaw = decoded['groups'];
      final tradesRaw = decoded['trades'];

      if (holdingsRaw is! List || groupsRaw is! List || tradesRaw is! List) {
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

      await writeHoldings(holdings);
      await writeGroups(groups);
      await writeTrades(trades);
      final accountsRaw = decoded['accounts'];
      if (accountsRaw is List) {
        await writeAccounts(
          accountsRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false),
        );
      }

      final lastUpdatedRaw = decoded['lastUpdatedAt'] as String?;
      final parsedTime = lastUpdatedRaw != null
          ? DateTime.tryParse(lastUpdatedRaw)
          : null;
      await writeLastUpdatedAt(parsedTime ?? DateTime.now());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearAll() async {
    final prefs = await _prefs();
    await prefs.remove(_holdingsKey);
    await prefs.remove(_groupsKey);
    await prefs.remove(_tradesKey);
    await prefs.remove(_accountsKey);
    await prefs.remove(_lastUpdatedKey);
  }

  static List<T> _decodeList<T>(
    String raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
