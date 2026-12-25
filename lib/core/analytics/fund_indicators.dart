import 'dart:math' as math;

import '../models/fund_models.dart';

const int defaultMacdFastPeriod = 12;
const int defaultMacdSlowPeriod = 26;
const int defaultMacdSignalPeriod = 9;
const int defaultPercentBPeriod = 20;
const double defaultPercentBMultiplier = 2.0;
const int defaultDrawdownWindow = 120;

class MacdResult {
  const MacdResult({
    required this.dif,
    required this.signal,
    required this.histogram,
  });

  final double dif;
  final double signal;
  final double histogram;
}

class PercentBResult {
  const PercentBResult({
    required this.value,
    required this.upper,
    required this.lower,
  });

  final double value;
  final double upper;
  final double lower;
}

class DrawdownResult {
  const DrawdownResult({
    required this.current,
    required this.max,
    required this.sampleCount,
    required this.window,
  });

  final double current;
  final double max;
  final int sampleCount;
  final int window;

  bool get usedFullWindow => sampleCount == window;
}

class FundIndicators {
  const FundIndicators({
    this.macd,
    this.percentB,
    this.drawdown,
    this.sampleCount = 0,
  });

  final MacdResult? macd;
  final PercentBResult? percentB;
  final DrawdownResult? drawdown;
  final int sampleCount;

  bool get hasAny => macd != null || percentB != null || drawdown != null;
}

/// Computes indicators only from a remote, validated adjusted NAV series.
FundIndicators calculateFundIndicators(NavHistory history) {
  if (!history.canComputeIndicators) return const FundIndicators();
  final values = history.adjustedNav;
  return FundIndicators(
    macd: calculateMacd(values),
    percentB: calculatePercentB(values),
    drawdown: calculateDrawdown(values),
    sampleCount: values.length,
  );
}

/// MACD(12,26,9) using SMA-seeded EMAs.
///
/// Requires at least 34 points so the 9-period signal EMA has 9 DIF values.
MacdResult? calculateMacd(
  List<double> values, {
  int fastPeriod = defaultMacdFastPeriod,
  int slowPeriod = defaultMacdSlowPeriod,
  int signalPeriod = defaultMacdSignalPeriod,
}) {
  if (fastPeriod <= 0 || slowPeriod <= fastPeriod || signalPeriod <= 0) {
    return null;
  }
  if (values.length < slowPeriod + signalPeriod - 1) return null;
  if (!values.every(_isFinitePositive)) return null;

  final fastEma = _emaSeries(values, fastPeriod);
  final slowEma = _emaSeries(values, slowPeriod);
  final difValues = <double>[];
  for (var i = 0; i < values.length; i++) {
    final fast = fastEma[i];
    final slow = slowEma[i];
    if (fast != null && slow != null) {
      difValues.add(fast - slow);
    }
  }
  if (difValues.length < signalPeriod) return null;

  final signalSeries = _emaSeries(difValues, signalPeriod);
  final signal = signalSeries.last;
  if (signal == null) return null;

  final dif = difValues.last;
  return MacdResult(dif: dif, signal: signal, histogram: dif - signal);
}

/// %B = (P - lower) / (upper - lower), with 20-period SMA +/- 2 std dev.
///
/// Returns null when there are fewer than 20 valid observations or when the
/// band width is zero. Values outside 0..1 are preserved.
PercentBResult? calculatePercentB(
  List<double> values, {
  int period = defaultPercentBPeriod,
  double standardDeviationMultiplier = defaultPercentBMultiplier,
}) {
  if (period <= 0 || standardDeviationMultiplier <= 0) return null;
  if (values.length < period) return null;

  final window = values.sublist(values.length - period);
  if (!window.every(_isFinitePositive)) return null;

  final mean = window.reduce((a, b) => a + b) / period;
  var variance = 0.0;
  for (final value in window) {
    final delta = value - mean;
    variance += delta * delta;
  }
  variance /= period;
  final standardDeviation = math.sqrt(variance);

  final upper = mean + standardDeviationMultiplier * standardDeviation;
  final lower = mean - standardDeviationMultiplier * standardDeviation;
  final width = upper - lower;
  if (!width.isFinite || width <= 1e-12) return null;

  return PercentBResult(
    value: (values.last - lower) / width,
    upper: upper,
    lower: lower,
  );
}

/// Current and maximum drawdown over the last [window] observations.
///
/// Values are signed fractions, e.g. -0.10 means -10%. When fewer than
/// [window] observations exist, [DrawdownResult.sampleCount] records the
/// actual sample length. Fewer than two valid observations returns null.
DrawdownResult? calculateDrawdown(
  List<double> values, {
  int window = defaultDrawdownWindow,
}) {
  if (window < 2 || values.length < 2) return null;

  final sampleCount = math.min(window, values.length);
  final sample = values.sublist(values.length - sampleCount);
  if (!sample.every(_isFinitePositive)) return null;

  var peak = sample.first;
  var maxDrawdown = 0.0;
  var currentDrawdown = 0.0;

  for (final value in sample) {
    if (value > peak) peak = value;
    final drawdown = value / peak - 1;
    if (drawdown < maxDrawdown) maxDrawdown = drawdown;
    currentDrawdown = drawdown;
  }

  return DrawdownResult(
    current: currentDrawdown,
    max: maxDrawdown,
    sampleCount: sampleCount,
    window: window,
  );
}

List<double?> _emaSeries(List<double> values, int period) {
  final result = List<double?>.filled(values.length, null);
  if (period <= 0 || values.length < period) return result;

  var sum = 0.0;
  for (var i = 0; i < period; i++) {
    sum += values[i];
  }
  var ema = sum / period;
  result[period - 1] = ema;

  final alpha = 2.0 / (period + 1);
  for (var i = period; i < values.length; i++) {
    ema = ema + alpha * (values[i] - ema);
    result[i] = ema;
  }
  return result;
}

bool _isFinitePositive(double value) => value.isFinite && value > 0;
