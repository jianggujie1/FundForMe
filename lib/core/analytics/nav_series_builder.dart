import '../models/fund_models.dart';

/// Allowed difference between source daily growth (in percentage points) and
/// the unit-NAV daily change on days without a corporate action.
const double navReturnTolerancePercent = 0.02;

/// Builds a displayable history plus its validated adjusted NAV series.
///
/// The adjusted series is only built for remote data. It uses the longest
/// validated trailing segment so early source anomalies do not contaminate
/// current indicator calculations. The raw points are always retained for
/// display.
NavHistory buildNavHistory({
  required List<NavPoint> points,
  NavHistorySource source = NavHistorySource.remote,
}) {
  if (points.isEmpty) return const NavHistory.empty();

  final sorted = [...points]..sort((a, b) => a.date.compareTo(b.date));
  final immutablePoints = List<NavPoint>.unmodifiable(sorted);

  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i].date == sorted[i - 1].date) {
      return NavHistory(
        points: immutablePoints,
        source: source,
        adjustedNav: const [],
        adjustedStartIndex: 0,
        issue: NavDataIssue.duplicateDate,
      );
    }
  }

  for (final point in sorted) {
    if (!point.nav.isFinite || point.nav <= 0) {
      return NavHistory(
        points: immutablePoints,
        source: source,
        adjustedNav: const [],
        adjustedStartIndex: 0,
        issue: NavDataIssue.invalidNav,
      );
    }
  }

  if (sorted.length < 2) {
    return NavHistory(
      points: immutablePoints,
      source: source,
      adjustedNav: const [1.0],
      adjustedStartIndex: 0,
      issue: NavDataIssue.insufficientHistory,
    );
  }

  var adjusted = <double>[1.0];
  var startIndex = 0;
  NavDataIssue? lastFailure;

  for (var i = 1; i < sorted.length; i++) {
    final previous = sorted[i - 1];
    final current = sorted[i];
    final dailyReturn = current.changePercent;

    NavDataIssue? failure;
    final factor = dailyReturn == null ? null : 1 + dailyReturn / 100;

    if (dailyReturn == null || !dailyReturn.isFinite) {
      failure = NavDataIssue.missingDailyReturn;
    } else if (factor == null || !factor.isFinite || factor <= 0) {
      failure = NavDataIssue.invalidNav;
    } else if (current.corporateAction == null) {
      final unitNavReturnPercent = (current.nav / previous.nav - 1) * 100;
      if ((dailyReturn - unitNavReturnPercent).abs() >
          navReturnTolerancePercent) {
        failure = NavDataIssue.inconsistentDailyReturn;
      }
    }

    if (failure != null) {
      lastFailure = failure;
      adjusted = <double>[1.0];
      startIndex = i;
      continue;
    }

    adjusted.add(adjusted.last * factor!);
  }

  final hasUsableSuffix = adjusted.length >= 2;
  return NavHistory(
    points: immutablePoints,
    source: source,
    adjustedNav: List<double>.unmodifiable(adjusted),
    adjustedStartIndex: startIndex,
    issue: hasUsableSuffix
        ? null
        : (lastFailure ?? NavDataIssue.insufficientHistory),
  );
}
