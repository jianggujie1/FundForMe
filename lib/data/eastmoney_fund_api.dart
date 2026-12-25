import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/models/fund_models.dart';

class EastmoneyFundApi {
  EastmoneyFundApi({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 10),
              headers: const {
                'User-Agent':
                    'Mozilla/5.0 (X11; Linux aarch64) AppleWebKit/537.36 '
                    '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                'Referer': 'http://fund.eastmoney.com/',
              },
            ),
          );

  final Dio _dio;

  Future<List<FundQuote>> searchFunds(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final response = await _dio.get<dynamic>(
        'https://fundsuggest.eastmoney.com/FundSearch/api/FundSearchAPI.ashx',
        queryParameters: {'m': '1', 'key': trimmed},
      );

      final dynamic raw = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (raw is! Map<String, dynamic>) return const [];

      final datas = raw['Datas'];
      if (datas is! List) return const [];

      final now = DateTime.now();
      final results = <FundQuote>[];
      for (final item in datas) {
        if (item is! Map<String, dynamic>) continue;
        final code = (item['CODE'] ?? '').toString().trim();
        final name = (item['NAME'] ?? '').toString().trim();
        if (code.isEmpty || name.isEmpty) continue;

        final baseInfo = item['FundBaseInfo'];
        double nav = 0.0;
        String navDate = '';
        String category = (item['CATEGORYDESC'] ?? '').toString().trim();

        if (baseInfo is Map<String, dynamic>) {
          nav = _toDouble(baseInfo['DWJZ']);
          navDate = (baseInfo['FSRQ'] ?? '').toString().trim();
          final ftype = (baseInfo['FTYPE'] ?? '').toString().trim();
          if (ftype.isNotEmpty) {
            category = ftype;
          }
        }

        results.add(
          FundQuote(
            code: code,
            name: name,
            nav: nav,
            navDate: navDate,
            estimatedNav: nav,
            estimatedChangePercent: 0.0,
            dayChangePercent: 0.0,
            updatedAt: now,
            category: category,
          ),
        );
      }
      return results;
    } catch (_) {
      return const [];
    }
  }

  Future<FundQuote?> fetchRealtimeQuote(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;

    try {
      final response = await _dio.get<String>(
        'https://fundgz.1234567.com.cn/js/$trimmed.js',
        options: Options(responseType: ResponseType.plain),
      );
      final body = response.data;
      if (body == null || body.isEmpty) return null;
      return parseJsonpQuote(body);
    } catch (_) {
      return null;
    }
  }

  Future<List<NavPoint>> fetchNavHistory(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final response = await _dio.get<String>(
        'https://fund.eastmoney.com/pingzhongdata/$trimmed.js',
        options: Options(responseType: ResponseType.plain),
      );
      final body = response.data;
      if (body == null || body.isEmpty) return const [];
      return parsePingzhongNavTrend(body);
    } catch (_) {
      return const [];
    }
  }

  /// Parses an Eastmoney JSONP quote payload like `jsonpgz({...});`.
  static FundQuote? parseJsonpQuote(String body) {
    final match = RegExp(r'jsonpgz\s*\(\s*(\{[\s\S]*?\})\s*\)\s*;?')
        .firstMatch(body.trim());
    if (match == null) return null;

    final jsonText = match.group(1);
    if (jsonText == null || jsonText.isEmpty) return null;

    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map<String, dynamic>) return null;

      final code = (decoded['fundcode'] ?? '').toString().trim();
      final name = (decoded['name'] ?? '').toString().trim();
      if (code.isEmpty) return null;

      final nav = _toDouble(decoded['dwjz']);
      final navDate = (decoded['jzrq'] ?? '').toString().trim();
      final estimatedNav = _toDouble(decoded['gsz'], fallback: nav);
      final estimatedChange = _toDouble(decoded['gszzl']);
      final gzTimeRaw = (decoded['gztime'] ?? '').toString().trim();

      return FundQuote(
        code: code,
        name: name,
        nav: nav,
        navDate: navDate,
        estimatedNav: estimatedNav,
        estimatedChangePercent: estimatedChange,
        dayChangePercent: 0.0,
        updatedAt: _parseGzTime(gzTimeRaw),
        category: '',
      );
    } catch (_) {
      return null;
    }
  }

  /// Parses `Data_netWorthTrend = [...];` (and optional `Data_ACWorthTrend`)
  /// from an Eastmoney pingzhongdata JavaScript payload.
  ///
  /// The full history is returned; range slicing is a presentation concern.
  /// Missing fields stay null and are never replaced with 0 or unit NAV.
  static List<NavPoint> parsePingzhongNavTrend(String body) {
    final netMatch = RegExp(r'Data_netWorthTrend\s*=\s*(\[[\s\S]*?\])\s*;')
        .firstMatch(body);
    if (netMatch == null) return const [];

    final netJsonText = netMatch.group(1);
    if (netJsonText == null || netJsonText.isEmpty) return const [];

    try {
      final decodedNet = jsonDecode(netJsonText);
      if (decodedNet is! List) return const [];

      final accByTimestamp = <int, double>{};
      final accMatch = RegExp(r'Data_ACWorthTrend\s*=\s*(\[[\s\S]*?\])\s*;')
          .firstMatch(body);
      final accJsonText = accMatch?.group(1);
      if (accJsonText != null && accJsonText.isNotEmpty) {
        try {
          final decodedAcc = jsonDecode(accJsonText);
          if (decodedAcc is List) {
            for (final pair in decodedAcc) {
              if (pair is List && pair.length >= 2) {
                final ts = _toInt(pair[0]);
                final val = _toNullableDouble(pair[1]);
                if (ts != null && val != null && val > 0) {
                  accByTimestamp[ts] = val;
                }
              }
            }
          }
        } catch (_) {
          // Optional accumulated NAV data; ignore malformed payload.
        }
      }

      final points = <NavPoint>[];
      for (final item in decodedNet) {
        if (item is! Map<String, dynamic>) continue;
        final ts = _toInt(item['x']);
        final nav = _toNullableDouble(item['y']);
        if (ts == null || ts <= 0 || nav == null || nav <= 0) continue;

        final actionRaw = item['unitMoney'];
        final action = actionRaw is String && actionRaw.trim().isNotEmpty
            ? actionRaw.trim()
            : null;

        points.add(
          NavPoint(
            date: DateTime.fromMillisecondsSinceEpoch(ts),
            nav: nav,
            accNav: accByTimestamp[ts],
            changePercent: _toNullableDouble(item['equityReturn']),
            corporateAction: action,
          ),
        );
      }

      return points;
    } catch (_) {
      return const [];
    }
  }

  static double _toDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    final parsed = double.tryParse(value.toString().trim());
    return parsed ?? fallback;
  }

  static double? _toNullableDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final parsed = value.toDouble();
      return parsed.isFinite ? parsed : null;
    }
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    return parsed != null && parsed.isFinite ? parsed : null;
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static DateTime _parseGzTime(String raw) {
    if (raw.isEmpty) return DateTime.now();
    final normalized = raw.replaceAll(' ', 'T');
    return DateTime.tryParse(normalized) ?? DateTime.now();
  }
}
