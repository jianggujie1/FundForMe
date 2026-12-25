import 'package:flutter_test/flutter_test.dart';
import 'package:fund_for_me/core/analytics/fund_indicators.dart';
import 'package:fund_for_me/core/analytics/nav_series_builder.dart';
import 'package:fund_for_me/core/models/fund_models.dart';

void main() {
  group('calculateMacd', () {
    test('returns zeroed values for a constant series', () {
      final result = calculateMacd(List.filled(40, 1.0));

      expect(result, isNotNull);
      expect(result!.dif, closeTo(0, 1e-12));
      expect(result.signal, closeTo(0, 1e-12));
      expect(result.histogram, closeTo(0, 1e-12));
    });

    test('requires 34 observations for MACD(12,26,9)', () {
      expect(calculateMacd(List.filled(33, 1.0)), isNull);
      expect(calculateMacd(List.filled(34, 1.0)), isNotNull);
    });

    test(
      'reports positive DIF for a rising series and keeps histogram consistent',
      () {
        final values = List.generate(40, (i) => 1.0 + i * 0.01);
        final result = calculateMacd(values);

        expect(result, isNotNull);
        expect(result!.dif, greaterThan(0));
        expect(result.histogram, closeTo(result.dif - result.signal, 1e-12));
      },
    );

    test('rejects non-positive values', () {
      final values = List.filled(40, 1.0)..[10] = 0;
      expect(calculateMacd(values), isNull);
    });
  });

  group('calculatePercentB', () {
    test('matches the 20-period SMA +/- 2 std formula', () {
      final values = [...List.filled(10, 0.95), ...List.filled(10, 1.05)];
      final result = calculatePercentB(values);

      expect(result, isNotNull);
      expect(result!.upper, closeTo(1.10, 1e-12));
      expect(result.lower, closeTo(0.90, 1e-12));
      expect(result.value, closeTo(0.75, 1e-12));
    });

    test('allows readings above 1', () {
      final values = [...List.filled(19, 1.0), 1.5];
      final result = calculatePercentB(values);

      expect(result, isNotNull);
      expect(result!.value, greaterThan(1));
    });

    test('returns null for insufficient data or flat bands', () {
      expect(calculatePercentB(List.filled(19, 1.0)), isNull);
      expect(calculatePercentB(List.filled(20, 1.0)), isNull);
    });
  });

  group('calculateDrawdown', () {
    test('reports current and maximum drawdown with signed fractions', () {
      final result = calculateDrawdown([1.00, 1.20, 0.96, 1.08]);

      expect(result, isNotNull);
      expect(result!.current, closeTo(-0.10, 1e-12));
      expect(result.max, closeTo(-0.20, 1e-12));
      expect(result.sampleCount, 4);
      expect(result.window, defaultDrawdownWindow);
      expect(result.usedFullWindow, isFalse);
    });

    test('does not rewrite a historical drawdown after a new high', () {
      final result = calculateDrawdown([1.00, 1.20, 0.96, 1.08, 1.30]);

      expect(result, isNotNull);
      expect(result!.current, closeTo(0, 1e-12));
      expect(result.max, closeTo(-0.20, 1e-12));
    });

    test('uses a fixed trailing window independent of older history', () {
      final values = [
        1.0,
        0.5,
        0.6,
        0.7,
        0.8,
        0.9,
        1.0,
        1.1,
        1.2,
        1.3,
        ...List.generate(120, (i) => 1.0 + i * 0.01),
      ];
      final result = calculateDrawdown(values);

      expect(result, isNotNull);
      expect(result!.sampleCount, 120);
      expect(result.window, 120);
      expect(result.usedFullWindow, isTrue);
      expect(result.current, closeTo(0, 1e-12));
      expect(result.max, closeTo(0, 1e-12));
    });

    test('returns null for fewer than two valid observations', () {
      expect(calculateDrawdown(const []), isNull);
      expect(calculateDrawdown(const [1.0]), isNull);
      expect(calculateDrawdown(const [1.0, 0.0]), isNull);
    });
  });

  group('calculateFundIndicators', () {
    test('computes indicators from a validated remote history', () {
      final points = List.generate(130, (i) {
        final nav = 1.0 * _pow(1.001, i);
        return NavPoint(
          date: DateTime(2026, 1, 1).add(Duration(days: i)),
          nav: nav,
          changePercent: i == 0 ? 0 : 0.1,
        );
      });
      final history = buildNavHistory(points: points);
      expect(history.canComputeIndicators, isTrue);

      final indicators = calculateFundIndicators(history);

      expect(indicators.sampleCount, 130);
      expect(indicators.macd, isNotNull);
      expect(indicators.macd!.dif, greaterThan(0));
      expect(indicators.percentB, isNotNull);
      expect(indicators.percentB!.value, greaterThan(0.5));
      expect(indicators.drawdown, isNotNull);
      expect(indicators.drawdown!.sampleCount, 120);
      expect(indicators.drawdown!.max, closeTo(0, 1e-9));
    });

    test('returns no indicators for fallback data', () {
      final history = NavHistory.fallback(
        points: List.generate(
          130,
          (i) => NavPoint(
            date: DateTime(2026, 1, 1).add(Duration(days: i)),
            nav: 1.0 + i * 0.01,
            changePercent: 1.0,
          ),
        ),
      );

      final indicators = calculateFundIndicators(history);

      expect(indicators.hasAny, isFalse);
      expect(indicators.sampleCount, 0);
    });

    test('returns no indicators when the latest return is invalid', () {
      final history = buildNavHistory(
        points: [
          NavPoint(date: DateTime(2026, 1, 1), nav: 1.0, changePercent: 0),
          NavPoint(date: DateTime(2026, 1, 2), nav: 1.02),
        ],
      );

      final indicators = calculateFundIndicators(history);

      expect(indicators.hasAny, isFalse);
    });
  });
}

double _pow(double base, int exponent) {
  var result = 1.0;
  for (var i = 0; i < exponent; i++) {
    result *= base;
  }
  return result;
}
