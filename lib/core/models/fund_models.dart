import 'package:flutter/foundation.dart';

enum TimeRange {
  daily,
  weekly,
  monthly,
  yearly;

  String get label => switch (this) {
    TimeRange.daily => '日',
    TimeRange.weekly => '周',
    TimeRange.monthly => '月',
    TimeRange.yearly => '年',
  };
}

@immutable
class FundQuote {
  const FundQuote({
    required this.code,
    required this.name,
    required this.nav,
    required this.navDate,
    required this.estimatedNav,
    required this.estimatedChangePercent,
    required this.dayChangePercent,
    required this.updatedAt,
    required this.category,
  });

  final String code;
  final String name;
  final double nav;
  final String navDate;
  final double estimatedNav;
  final double estimatedChangePercent;
  final double dayChangePercent;
  final DateTime updatedAt;
  final String category;

  FundQuote copyWith({
    String? code,
    String? name,
    double? nav,
    String? navDate,
    double? estimatedNav,
    double? estimatedChangePercent,
    double? dayChangePercent,
    DateTime? updatedAt,
    String? category,
  }) {
    return FundQuote(
      code: code ?? this.code,
      name: name ?? this.name,
      nav: nav ?? this.nav,
      navDate: navDate ?? this.navDate,
      estimatedNav: estimatedNav ?? this.estimatedNav,
      estimatedChangePercent:
          estimatedChangePercent ?? this.estimatedChangePercent,
      dayChangePercent: dayChangePercent ?? this.dayChangePercent,
      updatedAt: updatedAt ?? this.updatedAt,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'nav': nav,
    'navDate': navDate,
    'estimatedNav': estimatedNav,
    'estimatedChangePercent': estimatedChangePercent,
    'dayChangePercent': dayChangePercent,
    'updatedAt': updatedAt.toIso8601String(),
    'category': category,
  };

  factory FundQuote.fromJson(Map<String, dynamic> json) => FundQuote(
    code: json['code'] as String? ?? '',
    name: json['name'] as String? ?? '',
    nav: (json['nav'] as num?)?.toDouble() ?? 0.0,
    navDate: json['navDate'] as String? ?? '',
    estimatedNav: (json['estimatedNav'] as num?)?.toDouble() ?? 0.0,
    estimatedChangePercent:
        (json['estimatedChangePercent'] as num?)?.toDouble() ?? 0.0,
    dayChangePercent: (json['dayChangePercent'] as num?)?.toDouble() ?? 0.0,
    updatedAt:
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    category: json['category'] as String? ?? '',
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FundQuote &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          name == other.name &&
          nav == other.nav &&
          navDate == other.navDate &&
          estimatedNav == other.estimatedNav &&
          estimatedChangePercent == other.estimatedChangePercent &&
          dayChangePercent == other.dayChangePercent &&
          updatedAt == other.updatedAt &&
          category == other.category;

  @override
  int get hashCode => Object.hash(
    code,
    name,
    nav,
    navDate,
    estimatedNav,
    estimatedChangePercent,
    dayChangePercent,
    updatedAt,
    category,
  );
}

@immutable
class NavPoint {
  const NavPoint({
    required this.date,
    required this.nav,
    this.accNav,
    this.changePercent,
    this.corporateAction,
  });

  final DateTime date;
  final double nav;

  /// Cumulative NAV when disclosed. Never fabricate this from unit NAV.
  final double? accNav;

  /// Daily NAV growth rate in percentage points, e.g. 0.54 means +0.54%.
  /// Source-adjusted for dividends and share splits.
  final double? changePercent;

  /// Source-provided note for a dividend/split day, when present.
  final String? corporateAction;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'nav': nav,
    'accNav': accNav,
    'changePercent': changePercent,
    'corporateAction': corporateAction,
  };

  factory NavPoint.fromJson(Map<String, dynamic> json) => NavPoint(
    date:
        DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    nav: (json['nav'] as num?)?.toDouble() ?? 0.0,
    accNav: (json['accNav'] as num?)?.toDouble(),
    changePercent: (json['changePercent'] as num?)?.toDouble(),
    corporateAction: switch (json['corporateAction']) {
      final String value when value.trim().isNotEmpty => value.trim(),
      _ => null,
    },
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NavPoint &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          nav == other.nav &&
          accNav == other.accNav &&
          changePercent == other.changePercent &&
          corporateAction == other.corporateAction;

  @override
  int get hashCode =>
      Object.hash(date, nav, accNav, changePercent, corporateAction);
}

enum NavHistorySource { remote, fallback }

enum NavDataIssue {
  empty,
  duplicateDate,
  invalidNav,
  missingDailyReturn,
  inconsistentDailyReturn,
  insufficientHistory,
}

@immutable
class NavHistory {
  const NavHistory({
    required this.points,
    required this.source,
    required this.adjustedNav,
    required this.adjustedStartIndex,
    this.issue,
  });

  const NavHistory.empty()
    : points = const [],
      source = NavHistorySource.remote,
      adjustedNav = const [],
      adjustedStartIndex = 0,
      issue = NavDataIssue.empty;

  const NavHistory.fallback({required this.points})
    : source = NavHistorySource.fallback,
      adjustedNav = const [],
      adjustedStartIndex = 0,
      issue = null;

  final List<NavPoint> points;
  final NavHistorySource source;

  /// Adjusted NAV aligned with [points] starting at [adjustedStartIndex].
  ///
  /// Empty for fallback or invalid remote series. Non-empty series use the
  /// longest validated trailing segment of source daily returns.
  final List<double> adjustedNav;
  final int adjustedStartIndex;
  final NavDataIssue? issue;

  bool get hasAdjustedSeries =>
      adjustedNav.isNotEmpty &&
      adjustedNav.length == points.length - adjustedStartIndex;

  bool get canComputeIndicators =>
      source == NavHistorySource.remote &&
      issue == null &&
      hasAdjustedSeries &&
      adjustedNav.length >= 2;

  bool get hasDiscardedPrefix => adjustedStartIndex > 0;

  DateTime? get adjustedStartDate =>
      hasAdjustedSeries ? points[adjustedStartIndex].date : null;

  List<NavPoint> pointsForRange(TimeRange range) {
    final limit = switch (range) {
      TimeRange.daily => 7,
      TimeRange.weekly => 14,
      TimeRange.monthly => 30,
      TimeRange.yearly => 250,
    };
    if (points.length <= limit) return points;
    return points.sublist(points.length - limit);
  }
}

@immutable
class FundHolding {
  const FundHolding({
    required this.code,
    required this.name,
    required this.account,
    required this.groupName,
    required this.shares,
    required this.costNav,
    required this.latestNav,
    required this.dayChangePercent,
    required this.estimatedChangePercent,
    required this.updatedAt,
  });

  final String code;
  final String name;
  final String account;
  final String groupName;
  final double shares;
  final double costNav;
  final double latestNav;
  final double dayChangePercent;
  final double estimatedChangePercent;
  final DateTime updatedAt;

  double get marketValue => shares * latestNav;

  double get costBasis => shares * costNav;

  double get totalProfit => marketValue - costBasis;

  double get totalProfitPercent =>
      costBasis == 0 ? 0.0 : (totalProfit / costBasis) * 100;

  double get dayProfit {
    final pct = estimatedChangePercent != 0
        ? estimatedChangePercent
        : dayChangePercent;
    final denominator = 1 + (pct / 100);
    if (denominator == 0) return 0.0;
    return marketValue - (marketValue / denominator);
  }

  FundHolding copyWith({
    String? code,
    String? name,
    String? account,
    String? groupName,
    double? shares,
    double? costNav,
    double? latestNav,
    double? dayChangePercent,
    double? estimatedChangePercent,
    DateTime? updatedAt,
  }) {
    return FundHolding(
      code: code ?? this.code,
      name: name ?? this.name,
      account: account ?? this.account,
      groupName: groupName ?? this.groupName,
      shares: shares ?? this.shares,
      costNav: costNav ?? this.costNav,
      latestNav: latestNav ?? this.latestNav,
      dayChangePercent: dayChangePercent ?? this.dayChangePercent,
      estimatedChangePercent:
          estimatedChangePercent ?? this.estimatedChangePercent,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'account': account,
    'groupName': groupName,
    'shares': shares,
    'costNav': costNav,
    'latestNav': latestNav,
    'dayChangePercent': dayChangePercent,
    'estimatedChangePercent': estimatedChangePercent,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory FundHolding.fromJson(Map<String, dynamic> json) => FundHolding(
    code: json['code'] as String? ?? '',
    name: json['name'] as String? ?? '',
    account: json['account'] as String? ?? '',
    groupName: json['groupName'] as String? ?? '',
    shares: (json['shares'] as num?)?.toDouble() ?? 0.0,
    costNav: (json['costNav'] as num?)?.toDouble() ?? 0.0,
    latestNav: (json['latestNav'] as num?)?.toDouble() ?? 0.0,
    dayChangePercent: (json['dayChangePercent'] as num?)?.toDouble() ?? 0.0,
    estimatedChangePercent:
        (json['estimatedChangePercent'] as num?)?.toDouble() ?? 0.0,
    updatedAt:
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FundHolding &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          name == other.name &&
          account == other.account &&
          groupName == other.groupName &&
          shares == other.shares &&
          costNav == other.costNav &&
          latestNav == other.latestNav &&
          dayChangePercent == other.dayChangePercent &&
          estimatedChangePercent == other.estimatedChangePercent &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    code,
    name,
    account,
    groupName,
    shares,
    costNav,
    latestNav,
    dayChangePercent,
    estimatedChangePercent,
    updatedAt,
  );
}

@immutable
class WatchGroup {
  const WatchGroup({
    required this.id,
    required this.name,
    required this.fundCodes,
  });

  final String id;
  final String name;
  final List<String> fundCodes;

  WatchGroup copyWith({String? id, String? name, List<String>? fundCodes}) {
    return WatchGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      fundCodes: fundCodes ?? this.fundCodes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'fundCodes': fundCodes,
  };

  factory WatchGroup.fromJson(Map<String, dynamic> json) => WatchGroup(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    fundCodes:
        (json['fundCodes'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList(growable: false) ??
        const [],
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WatchGroup &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          listEquals(fundCodes, other.fundCodes);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(fundCodes));
}

@immutable
class TradeRecord {
  const TradeRecord({
    required this.id,
    required this.code,
    required this.fundName,
    required this.type,
    required this.amount,
    required this.shares,
    required this.nav,
    required this.date,
    required this.account,
    this.appliedToHoldings = false,
  });

  final String id;
  final String code;
  final String fundName;

  /// One of: `'buy'`, `'sell'`, `'sip'`.
  final String type;
  final double amount;
  final double shares;
  final double nav;
  final DateTime date;
  final String account;

  /// Whether this trade has been folded into the current holding position.
  /// Legacy/seed records are display-only history and stay false.
  final bool appliedToHoldings;

  TradeRecord copyWith({
    String? id,
    String? code,
    String? fundName,
    String? type,
    double? amount,
    double? shares,
    double? nav,
    DateTime? date,
    String? account,
    bool? appliedToHoldings,
  }) {
    return TradeRecord(
      id: id ?? this.id,
      code: code ?? this.code,
      fundName: fundName ?? this.fundName,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      shares: shares ?? this.shares,
      nav: nav ?? this.nav,
      date: date ?? this.date,
      account: account ?? this.account,
      appliedToHoldings: appliedToHoldings ?? this.appliedToHoldings,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'fundName': fundName,
    'type': type,
    'amount': amount,
    'shares': shares,
    'nav': nav,
    'date': date.toIso8601String(),
    'account': account,
    'appliedToHoldings': appliedToHoldings,
  };

  factory TradeRecord.fromJson(Map<String, dynamic> json) => TradeRecord(
    id: json['id'] as String? ?? '',
    code: json['code'] as String? ?? '',
    fundName: json['fundName'] as String? ?? '',
    type: json['type'] as String? ?? 'buy',
    amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    shares: (json['shares'] as num?)?.toDouble() ?? 0.0,
    nav: (json['nav'] as num?)?.toDouble() ?? 0.0,
    date:
        DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    account: json['account'] as String? ?? '',
    appliedToHoldings: json['appliedToHoldings'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TradeRecord &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          code == other.code &&
          fundName == other.fundName &&
          type == other.type &&
          amount == other.amount &&
          shares == other.shares &&
          nav == other.nav &&
          date == other.date &&
          account == other.account &&
          appliedToHoldings == other.appliedToHoldings;

  @override
  int get hashCode => Object.hash(
    id,
    code,
    fundName,
    type,
    amount,
    shares,
    nav,
    date,
    account,
    appliedToHoldings,
  );
}

@immutable
class PortfolioPoint {
  const PortfolioPoint({
    required this.date,
    required this.label,
    required this.totalValue,
    required this.profit,
    required this.changePercent,
  });

  final DateTime date;
  final String label;
  final double totalValue;
  final double profit;
  final double changePercent;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'label': label,
    'totalValue': totalValue,
    'profit': profit,
    'changePercent': changePercent,
  };

  factory PortfolioPoint.fromJson(Map<String, dynamic> json) => PortfolioPoint(
    date:
        DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    label: json['label'] as String? ?? '',
    totalValue: (json['totalValue'] as num?)?.toDouble() ?? 0.0,
    profit: (json['profit'] as num?)?.toDouble() ?? 0.0,
    changePercent: (json['changePercent'] as num?)?.toDouble() ?? 0.0,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PortfolioPoint &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          label == other.label &&
          totalValue == other.totalValue &&
          profit == other.profit &&
          changePercent == other.changePercent;

  @override
  int get hashCode =>
      Object.hash(date, label, totalValue, profit, changePercent);
}
