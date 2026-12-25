import 'package:flutter_test/flutter_test.dart';
import 'package:fund_for_me/core/models/fund_models.dart';
import 'package:fund_for_me/data/eastmoney_fund_api.dart';
import 'package:fund_for_me/data/seed_data.dart';

void main() {
  group('FundHolding computed getters & JSON', () {
    final sample = FundHolding(
      code: '110020',
      name: '易方达沪深300ETF联接A',
      account: '支付宝',
      groupName: '核心宽基',
      shares: 1000.0,
      costNav: 1.5000,
      latestNav: 1.6500,
      dayChangePercent: 1.2,
      estimatedChangePercent: 1.0,
      updatedAt: DateTime(2026, 12, 22, 15, 0),
    );

    test('calculates market value, cost basis, profit, and day profit', () {
      expect(sample.marketValue, closeTo(1650.0, 1e-6));
      expect(sample.costBasis, closeTo(1500.0, 1e-6));
      expect(sample.totalProfit, closeTo(150.0, 1e-6));
      expect(sample.totalProfitPercent, closeTo(10.0, 1e-6));
      // dayProfit uses estimatedChangePercent (1.0%) when non-zero
      expect(sample.dayProfit, closeTo(1650.0 - (1650.0 / 1.01), 1e-6));
    });

    test('handles zero cost basis cleanly', () {
      final zeroCost = sample.copyWith(costNav: 0.0);
      expect(zeroCost.totalProfitPercent, 0.0);
    });

    test('round-trips toJson and fromJson', () {
      final json = sample.toJson();
      final decoded = FundHolding.fromJson(json);
      expect(decoded, equals(sample));
    });
  });

  group('Model serialization', () {
    test('WatchGroup toJson/fromJson round-trip', () {
      const group = WatchGroup(
        id: 'g1',
        name: '核心宽基',
        fundCodes: ['110020', '016055'],
      );
      expect(WatchGroup.fromJson(group.toJson()), equals(group));
    });

    test('TradeRecord toJson/fromJson round-trip', () {
      final trade = TradeRecord(
        id: 't1',
        code: '110020',
        fundName: '易方达沪深300ETF联接A',
        type: 'sip',
        amount: 1000.0,
        shares: 500.0,
        nav: 2.0,
        date: DateTime(2026, 12, 20, 14, 0),
        account: '支付宝',
      );
      expect(TradeRecord.fromJson(trade.toJson()), equals(trade));
    });
  });

  group('EastmoneyFundApi parsers', () {
    test('parseJsonpQuote parses valid jsonpgz payload', () {
      const payload =
          'jsonpgz({"fundcode":"110020","name":"易方达沪深300ETF联接A","jzrq":"2026-12-21","dwjz":"2.0245","gsz":"2.0430","gszzl":"0.91","gztime":"2026-12-22 15:00"});';
      final quote = EastmoneyFundApi.parseJsonpQuote(payload);
      expect(quote, isNotNull);
      expect(quote!.code, '110020');
      expect(quote.name, '易方达沪深300ETF联接A');
      expect(quote.navDate, '2026-12-21');
      expect(quote.nav, closeTo(2.0245, 1e-6));
      expect(quote.estimatedNav, closeTo(2.0430, 1e-6));
      expect(quote.estimatedChangePercent, closeTo(0.91, 1e-6));
      expect(quote.updatedAt, DateTime(2026, 12, 22, 15, 0));
    });

    test('parseJsonpQuote returns null on invalid payload', () {
      expect(EastmoneyFundApi.parseJsonpQuote(''), isNull);
      expect(EastmoneyFundApi.parseJsonpQuote('not jsonp'), isNull);
      expect(EastmoneyFundApi.parseJsonpQuote('jsonpgz({bad json});'), isNull);
    });

    test('parsePingzhongNavTrend keeps full history and optional fields', () {
      final trendItems = List.generate(40, (i) {
        final ts = DateTime(
          2026,
          11,
          1,
        ).add(Duration(days: i)).millisecondsSinceEpoch;
        final nav = (1.5 + i * 0.01).toStringAsFixed(4);
        return '{"x":$ts,"y":$nav,"equityReturn":0.25,"unitMoney":""}';
      }).join(',');
      final accItems = List.generate(40, (i) {
        final ts = DateTime(
          2026,
          11,
          1,
        ).add(Duration(days: i)).millisecondsSinceEpoch;
        final acc = (2.0 + i * 0.01).toStringAsFixed(4);
        return '[$ts,$acc]';
      }).join(',');
      final body =
          'var fS_code = "110020";\nvar Data_netWorthTrend = [$trendItems];\nvar Data_ACWorthTrend = [$accItems];';

      final points = EastmoneyFundApi.parsePingzhongNavTrend(body);

      expect(points.length, 40);
      expect(points.last.nav, closeTo(1.89, 1e-4));
      expect(points.last.accNav, closeTo(2.39, 1e-4));
      expect(points.last.changePercent, closeTo(0.25, 1e-4));
      expect(points.last.corporateAction, isNull);
    });

    test('parsePingzhongNavTrend keeps missing fields null', () {
      final ts1 = DateTime(2026, 11, 1).millisecondsSinceEpoch;
      final ts2 = DateTime(2026, 11, 2).millisecondsSinceEpoch;
      final body =
          'var Data_netWorthTrend = ['
          '{"x":$ts1,"y":1.0,"equityReturn":0},'
          '{"x":$ts2,"y":0.9,"unitMoney":"分红：每10份派现金元"}'
          '];';

      final points = EastmoneyFundApi.parsePingzhongNavTrend(body);

      expect(points, hasLength(2));
      expect(points.first.accNav, isNull);
      expect(points.first.changePercent, closeTo(0, 1e-9));
      expect(points.last.accNav, isNull);
      expect(points.last.changePercent, isNull);
      expect(points.last.corporateAction, '分红：每10份派现金元');
    });

    test('parsePingzhongNavTrend skips invalid NAV rows', () {
      final ts1 = DateTime(2026, 11, 1).millisecondsSinceEpoch;
      final ts2 = DateTime(2026, 11, 2).millisecondsSinceEpoch;
      final body =
          'var Data_netWorthTrend = ['
          '{"x":$ts1,"y":0,"equityReturn":0},'
          '{"x":$ts2,"y":1.01,"equityReturn":1.0}'
          '];';

      final points = EastmoneyFundApi.parsePingzhongNavTrend(body);

      expect(points, hasLength(1));
      expect(points.single.nav, closeTo(1.01, 1e-9));
    });

    test('parsePingzhongNavTrend returns empty list on malformed input', () {
      expect(EastmoneyFundApi.parsePingzhongNavTrend('var x = 1;'), isEmpty);
      expect(
        EastmoneyFundApi.parsePingzhongNavTrend(
          'var Data_netWorthTrend = [broken];',
        ),
        isEmpty,
      );
    });
  });

  group('SeedData generation', () {
    test('provides 8 holdings, 4 groups, and realistic trades', () {
      expect(SeedData.holdings().length, 8);
      expect(SeedData.groups().length, 4);
      expect(SeedData.trades(), isNotEmpty);
    });

    test(
      'generatePortfolioPoints is deterministic and ends at current value',
      () {
        final holdings = SeedData.holdings();
        final totalValue = holdings.fold<double>(
          0.0,
          (sum, h) => sum + h.marketValue,
        );

        for (final range in TimeRange.values) {
          final a = SeedData.generatePortfolioPoints(holdings, range);
          final b = SeedData.generatePortfolioPoints(holdings, range);
          expect(a, isNotEmpty);
          expect(a, equals(b));
          expect(a.last.totalValue, closeTo(totalValue, 0.02));
        }
      },
    );

    test('generateFallbackNavHistory ends at latestNav', () {
      final holding = SeedData.holdings().first;
      final points = SeedData.generateFallbackNavHistory(
        holding,
        TimeRange.monthly,
      );
      expect(points, isNotEmpty);
      expect(points.last.nav, closeTo(holding.latestNav, 1e-4));
    });
  });
}
