import 'package:flutter_test/flutter_test.dart';
import 'package:fund_for_me/core/analytics/nav_series_builder.dart';
import 'package:fund_for_me/core/models/fund_models.dart';

void main() {
  group('buildNavHistory', () {
    test('builds and compounds a validated adjusted NAV series', () {
      final history = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          _point(DateTime(2026, 1, 2), 1.02, changePercent: 2.0),
          _point(DateTime(2026, 1, 3), 1.00, changePercent: -1.9608),
        ],
      );

      expect(history.issue, isNull);
      expect(history.adjustedStartIndex, 0);
      expect(history.adjustedNav, hasLength(3));
      expect(history.adjustedNav.first, closeTo(1.0, 1e-12));
      expect(history.adjustedNav[1], closeTo(1.02, 1e-12));
      expect(history.adjustedNav.last, closeTo(1.0, 1e-4));
      expect(history.canComputeIndicators, isTrue);
    });

    test('accepts adjusted return on a dividend day', () {
      final history = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 10.70, changePercent: 0),
          _point(
            DateTime(2026, 1, 2),
            7.771,
            changePercent: 0.6636,
            action: '分红：每10份派现金元',
          ),
        ],
      );

      expect(history.issue, isNull);
      expect(history.adjustedNav.last, closeTo(1.006636, 1e-9));
      expect(history.canComputeIndicators, isTrue);
    });

    test('does not treat a missing daily return as zero', () {
      final history = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          _point(DateTime(2026, 1, 2), 1.05),
        ],
      );

      expect(history.issue, NavDataIssue.missingDailyReturn);
      expect(history.adjustedNav, hasLength(1));
      expect(history.adjustedStartIndex, 1);
      expect(history.canComputeIndicators, isFalse);
    });

    test('uses the validated trailing segment after a source mismatch', () {
      final history = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          // Non-corporate day where a 5% NAV move is reported as 0%.
          _point(DateTime(2026, 1, 2), 1.05, changePercent: 0),
          _point(DateTime(2026, 1, 3), 1.071, changePercent: 2.0),
          _point(DateTime(2026, 1, 4), 1.09242, changePercent: 2.0),
        ],
      );

      expect(history.issue, isNull);
      expect(history.hasDiscardedPrefix, isTrue);
      expect(history.adjustedStartIndex, 1);
      expect(history.adjustedNav, hasLength(3));
      expect(history.adjustedNav.first, closeTo(1.0, 1e-12));
      expect(history.adjustedNav.last, closeTo(1.0404, 1e-9));
      expect(history.adjustedStartDate, DateTime(2026, 1, 2));
      expect(history.canComputeIndicators, isTrue);
    });

    test('sorts points by date and rejects duplicate dates', () {
      final sorted = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 2), 1.01, changePercent: 1.0),
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
        ],
      );
      expect(sorted.issue, isNull);
      expect(sorted.points.first.date, DateTime(2026, 1, 1));
      expect(sorted.adjustedNav.last, closeTo(1.01, 1e-12));

      final duplicate = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          _point(DateTime(2026, 1, 1), 1.01, changePercent: 1.0),
        ],
      );
      expect(duplicate.issue, NavDataIssue.duplicateDate);
      expect(duplicate.canComputeIndicators, isFalse);
    });

    test('rejects non-positive NAV', () {
      final history = buildNavHistory(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          _point(DateTime(2026, 1, 2), 0, changePercent: 0),
        ],
      );

      expect(history.issue, NavDataIssue.invalidNav);
      expect(history.adjustedNav, isEmpty);
      expect(history.canComputeIndicators, isFalse);
    });

    test('fallback history never produces an adjusted series', () {
      final history = NavHistory.fallback(
        points: [
          _point(DateTime(2026, 1, 1), 1.00, changePercent: 0),
          _point(DateTime(2026, 1, 2), 1.01, changePercent: 1.0),
        ],
      );

      expect(history.source, NavHistorySource.fallback);
      expect(history.adjustedNav, isEmpty);
      expect(history.canComputeIndicators, isFalse);
    });

    test('slices display points without changing the full history', () {
      final points = List.generate(
        260,
        (i) => _point(
          DateTime(2026, 1, 1).add(Duration(days: i)),
          1.0,
          changePercent: 0,
        ),
      );
      final history = buildNavHistory(points: points);

      expect(history.points, hasLength(260));
      expect(history.adjustedNav, hasLength(260));
      expect(history.pointsForRange(TimeRange.daily), hasLength(7));
      expect(history.pointsForRange(TimeRange.weekly), hasLength(14));
      expect(history.pointsForRange(TimeRange.monthly), hasLength(30));
      expect(history.pointsForRange(TimeRange.yearly), hasLength(250));
      expect(
        history.pointsForRange(TimeRange.daily).last.date,
        points.last.date,
      );
    });
  });
}

NavPoint _point(
  DateTime date,
  double nav, {
  double? changePercent,
  String? action,
}) {
  return NavPoint(
    date: date,
    nav: nav,
    changePercent: changePercent,
    corporateAction: action,
  );
}
