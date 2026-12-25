import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fund_for_me/core/analytics/nav_series_builder.dart';
import 'package:fund_for_me/core/models/fund_models.dart';
import 'package:fund_for_me/features/dashboard/widgets/fund_indicators_panel.dart';

void main() {
  testWidgets('renders indicator tiles for a validated remote history', (
    tester,
  ) async {
    final history = _risingHistory(130);
    expect(history.canComputeIndicators, isTrue);

    await _pumpPanel(tester, history);

    expect(find.text('指标观察'), findsOneWidget);
    expect(find.text('复权日序列 · 130 期'), findsOneWidget);
    expect(find.text('趋势方向'), findsOneWidget);
    expect(find.text('波段位置'), findsOneWidget);
    expect(find.text('回撤深度'), findsOneWidget);
    expect(find.text('DIF'), findsOneWidget);
    expect(find.text('柱值'), findsOneWidget);
    expect(find.text('%B'), findsOneWidget);
    expect(find.text('当前'), findsOneWidget);
    expect(find.text('最大'), findsOneWidget);
    expect(find.textContaining('固定观察区间 120 个净值观测'), findsOneWidget);
    expect(find.textContaining('不构成交易信号'), findsOneWidget);
  });

  testWidgets('shows unavailable state for empty and fallback histories', (
    tester,
  ) async {
    await _pumpPanel(tester, const NavHistory.empty());
    expect(find.text('选择基金加载真实净值后查看指标'), findsOneWidget);
    expect(find.text('趋势方向'), findsNothing);

    final fallback = NavHistory.fallback(
      points: [
        NavPoint(date: DateTime(2026, 1, 1), nav: 1.0, changePercent: 0),
        NavPoint(date: DateTime(2026, 1, 2), nav: 1.01, changePercent: 1.0),
      ],
    );
    await _pumpPanel(tester, fallback);

    expect(find.text('当前为模拟示例，不计算指标'), findsOneWidget);
    expect(find.text('趋势方向'), findsNothing);

    final invalid = buildNavHistory(
      points: [
        NavPoint(date: DateTime(2026, 1, 1), nav: 1.0, changePercent: 0),
        NavPoint(date: DateTime(2026, 1, 2), nav: 1.02),
      ],
    );
    await _pumpPanel(tester, invalid);

    expect(find.text('净值日增长率缺失，暂不计算指标'), findsOneWidget);
    expect(find.text('趋势方向'), findsNothing);
  });

  testWidgets('stacks tiles without overflow at narrow width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpPanel(tester, _risingHistory(130));

    expect(find.text('趋势方向'), findsOneWidget);
    expect(find.text('波段位置'), findsOneWidget);
    expect(find.text('回撤深度'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows per-indicator insufficiency and actual drawdown sample', (
    tester,
  ) async {
    final history = _risingHistory(25);

    await _pumpPanel(tester, history);

    expect(find.text('至少需要 34 个有效观测'), findsOneWidget);
    expect(find.text('回撤深度'), findsOneWidget);
    expect(find.textContaining('实际样本 25 个观测（不足 120）'), findsOneWidget);
  });
}

Future<void> _pumpPanel(WidgetTester tester, NavHistory history) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: FundIndicatorsPanel(history: history),
        ),
      ),
    ),
  );
}

NavHistory _risingHistory(int count) {
  var nav = 1.0;
  final points = <NavPoint>[];
  for (var i = 0; i < count; i++) {
    if (i > 0) nav *= 1.001;
    points.add(
      NavPoint(
        date: DateTime(2026, 1, 1).add(Duration(days: i)),
        nav: nav,
        changePercent: i == 0 ? 0 : 0.1,
      ),
    );
  }
  return buildNavHistory(points: points);
}
