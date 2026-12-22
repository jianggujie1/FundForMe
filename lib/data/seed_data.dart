import 'dart:math' as math;

import '../core/models/fund_models.dart';

class SeedData {
  SeedData._();

  static const String allAccountsLabel = '全部账户';
  static const List<String> defaultAccounts = [
    allAccountsLabel,
    '支付宝',
    '天天基金',
  ];

  static final DateTime _baseTime = DateTime(2026, 12, 22, 15, 0);

  static List<WatchGroup> groups() => const [
        WatchGroup(
          id: 'grp_core',
          name: '核心宽基',
          fundCodes: ['110020', '016055', '160632'],
        ),
        WatchGroup(
          id: 'grp_tech',
          name: '科技成长',
          fundCodes: ['011612', '161005'],
        ),
        WatchGroup(
          id: 'grp_dividend',
          name: '红利低波',
          fundCodes: ['007466', '005827'],
        ),
        WatchGroup(
          id: 'grp_bond',
          name: '债券底仓',
          fundCodes: ['270048'],
        ),
      ];

  static List<FundHolding> holdings() => [
        FundHolding(
          code: '110020',
          name: '易方达沪深300ETF联接A',
          account: '支付宝',
          groupName: '核心宽基',
          shares: 18500.0,
          costNav: 1.8250,
          latestNav: 2.0430,
          dayChangePercent: 0.86,
          estimatedChangePercent: 0.92,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '011612',
          name: '华夏科创50ETF联接A',
          account: '天天基金',
          groupName: '科技成长',
          shares: 24200.0,
          costNav: 0.7850,
          latestNav: 0.8920,
          dayChangePercent: 1.74,
          estimatedChangePercent: 1.88,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '016055',
          name: '博时纳斯达克100ETF联接A',
          account: '支付宝',
          groupName: '核心宽基',
          shares: 11200.0,
          costNav: 1.4620,
          latestNav: 1.7840,
          dayChangePercent: 0.58,
          estimatedChangePercent: 0.64,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '007466',
          name: '华泰柏瑞红利低波ETF联接A',
          account: '支付宝',
          groupName: '红利低波',
          shares: 15600.0,
          costNav: 1.2840,
          latestNav: 1.4120,
          dayChangePercent: -0.24,
          estimatedChangePercent: -0.18,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '005827',
          name: '易方达蓝筹精选混合',
          account: '天天基金',
          groupName: '红利低波',
          shares: 7800.0,
          costNav: 2.1560,
          latestNav: 1.9840,
          dayChangePercent: -0.62,
          estimatedChangePercent: -0.45,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '161005',
          name: '富国天惠成长混合',
          account: '天天基金',
          groupName: '科技成长',
          shares: 6500.0,
          costNav: 2.4100,
          latestNav: 2.6950,
          dayChangePercent: 1.12,
          estimatedChangePercent: 1.05,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '270048',
          name: '广发纯债债券A',
          account: '支付宝',
          groupName: '债券底仓',
          shares: 26000.0,
          costNav: 1.1280,
          latestNav: 1.1860,
          dayChangePercent: 0.08,
          estimatedChangePercent: 0.05,
          updatedAt: _baseTime,
        ),
        FundHolding(
          code: '160632',
          name: '鹏华中证酒指数A',
          account: '天天基金',
          groupName: '核心宽基',
          shares: 9400.0,
          costNav: 0.9150,
          latestNav: 0.8420,
          dayChangePercent: -0.95,
          estimatedChangePercent: -0.82,
          updatedAt: _baseTime,
        ),
      ];

  static List<TradeRecord> trades() => [
        TradeRecord(
          id: 'tr_001',
          code: '110020',
          fundName: '易方达沪深300ETF联接A',
          type: 'sip',
          amount: 1000.0,
          shares: 489.48,
          nav: 2.0430,
          date: DateTime(2026, 12, 18, 14, 30),
          account: '支付宝',
        ),
        TradeRecord(
          id: 'tr_002',
          code: '011612',
          fundName: '华夏科创50ETF联接A',
          type: 'buy',
          amount: 3000.0,
          shares: 3424.66,
          nav: 0.8760,
          date: DateTime(2026, 12, 15, 13, 45),
          account: '天天基金',
        ),
        TradeRecord(
          id: 'tr_003',
          code: '016055',
          fundName: '博时纳斯达克100ETF联接A',
          type: 'sip',
          amount: 800.0,
          shares: 451.47,
          nav: 1.7720,
          date: DateTime(2026, 12, 12, 10, 0),
          account: '支付宝',
        ),
        TradeRecord(
          id: 'tr_004',
          code: '007466',
          fundName: '华泰柏瑞红利低波ETF联接A',
          type: 'buy',
          amount: 5000.0,
          shares: 3536.07,
          nav: 1.4140,
          date: DateTime(2026, 12, 8, 14, 15),
          account: '支付宝',
        ),
        TradeRecord(
          id: 'tr_005',
          code: '160632',
          fundName: '鹏华中证酒指数A',
          type: 'sell',
          amount: 2000.0,
          shares: 2350.18,
          nav: 0.8510,
          date: DateTime(2026, 12, 4, 14, 50),
          account: '天天基金',
        ),
        TradeRecord(
          id: 'tr_006',
          code: '270048',
          fundName: '广发纯债债券A',
          type: 'buy',
          amount: 8000.0,
          shares: 6762.47,
          nav: 1.1830,
          date: DateTime(2026, 11, 28, 11, 20),
          account: '支付宝',
        ),
        TradeRecord(
          id: 'tr_007',
          code: '161005',
          fundName: '富国天惠成长混合',
          type: 'sip',
          amount: 1200.0,
          shares: 449.94,
          nav: 2.6670,
          date: DateTime(2026, 11, 20, 14, 0),
          account: '天天基金',
        ),
        TradeRecord(
          id: 'tr_008',
          code: '005827',
          fundName: '易方达蓝筹精选混合',
          type: 'buy',
          amount: 4000.0,
          shares: 2004.01,
          nav: 1.9960,
          date: DateTime(2026, 11, 12, 13, 30),
          account: '天天基金',
        ),
      ];

  /// Deterministic portfolio time series ending at the current holdings value.
  static List<PortfolioPoint> generatePortfolioPoints(
    List<FundHolding> holdings,
    TimeRange range,
  ) {
    final currentValue = holdings.fold<double>(
      0.0,
      (sum, item) => sum + item.marketValue,
    );
    final costBasis = holdings.fold<double>(
      0.0,
      (sum, item) => sum + item.costBasis,
    );

    final (count, amplitude, stepDuration) = switch (range) {
      TimeRange.daily => (8, 0.008, const Duration(minutes: 45)),
      TimeRange.weekly => (7, 0.022, const Duration(days: 1)),
      TimeRange.monthly => (12, 0.048, const Duration(days: 2)),
      TimeRange.yearly => (12, 0.145, const Duration(days: 30)),
    };

    if (currentValue <= 0) {
      return List.generate(count, (i) {
        final date = _baseTime.subtract(stepDuration * (count - 1 - i));
        return PortfolioPoint(
          date: date,
          label: _formatLabel(date, range, i, count),
          totalValue: 0.0,
          profit: 0.0,
          changePercent: 0.0,
        );
      });
    }

    final points = <PortfolioPoint>[];
    double? previousValue;

    for (var i = 0; i < count; i++) {
      final date = _baseTime.subtract(stepDuration * (count - 1 - i));
      final t = count == 1 ? 1.0 : i / (count - 1);

      double value;
      if (i == count - 1) {
        value = currentValue;
      } else {
        final trend = (t - 1.0) * amplitude * 0.65;
        final wave1 = math.sin(i * 1.15 + range.index * 0.9) * amplitude * 0.42;
        final wave2 = math.cos(i * 2.05 + range.index * 0.5) * amplitude * 0.22;
        final factor = (1.0 + trend + wave1 + wave2).clamp(0.75, 1.25);
        value = currentValue * factor;
      }

      final roundedValue = double.parse(value.toStringAsFixed(2));
      final profit = double.parse((roundedValue - costBasis).toStringAsFixed(2));
      final changePercent = previousValue == null || previousValue == 0
          ? 0.0
          : double.parse(
              (((roundedValue - previousValue) / previousValue) * 100)
                  .toStringAsFixed(2),
            );
      previousValue = roundedValue;

      points.add(
        PortfolioPoint(
          date: date,
          label: _formatLabel(date, range, i, count),
          totalValue: roundedValue,
          profit: profit,
          changePercent: changePercent,
        ),
      );
    }

    return points;
  }

  /// Deterministic fallback NAV history ending at [holding.latestNav].
  static List<NavPoint> generateFallbackNavHistory(
    FundHolding holding,
    TimeRange range,
  ) {
    final (count, volatility, stepDays) = switch (range) {
      TimeRange.daily => (7, 0.012, 1),
      TimeRange.weekly => (14, 0.025, 1),
      TimeRange.monthly => (24, 0.055, 1),
      TimeRange.yearly => (24, 0.16, 15),
    };

    final seed = holding.code.codeUnits.fold<int>(0, (a, b) => a * 31 + b);
    final phase = (seed % 360) * (math.pi / 180.0);
    final targetNav = holding.latestNav > 0 ? holding.latestNav : 1.0;

    final points = <NavPoint>[];
    double? previousNav;

    for (var i = 0; i < count; i++) {
      final date = _baseTime.subtract(Duration(days: stepDays * (count - 1 - i)));
      final t = count == 1 ? 1.0 : i / (count - 1);

      double nav;
      if (i == count - 1) {
        nav = targetNav;
      } else {
        final drift = (t - 1.0) * volatility * 0.55;
        final wave = math.sin(phase + i * 0.7) * volatility * 0.45 +
            math.cos(phase * 0.5 + i * 1.4) * volatility * 0.2;
        nav = (targetNav * (1.0 + drift + wave)).clamp(0.1, double.infinity);
      }

      final roundedNav = double.parse(nav.toStringAsFixed(4));
      final accNav = double.parse((roundedNav * 1.18).toStringAsFixed(4));
      final changePercent = previousNav == null || previousNav == 0
          ? holding.dayChangePercent
          : double.parse(
              (((roundedNav - previousNav) / previousNav) * 100)
                  .toStringAsFixed(2),
            );
      previousNav = roundedNav;

      points.add(
        NavPoint(
          date: date,
          nav: roundedNav,
          accNav: accNav,
          changePercent: changePercent,
        ),
      );
    }

    return points;
  }

  static String _formatLabel(
    DateTime date,
    TimeRange range,
    int index,
    int count,
  ) {
    return switch (range) {
      TimeRange.daily =>
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
      TimeRange.weekly => const [
          '周一',
          '周二',
          '周三',
          '周四',
          '周五',
          '周六',
          '周日',
        ][index % 7],
      TimeRange.monthly => '${date.month}/${date.day}',
      TimeRange.yearly => '${date.month}月',
    };
  }
}
