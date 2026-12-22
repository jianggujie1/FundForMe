import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';

/// Shared Bento card container, section headers, and number formatters.
abstract final class BentoFormat {
  static final NumberFormat _currency = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _compactCurrency =
      NumberFormat('#,##0', 'en_US');

  static String money(double value, {bool showSign = false}) {
    final abs = _currency.format(value.abs());
    if (value < 0) return '-¥$abs';
    if (showSign && value > 0) return '+¥$abs';
    return '¥$abs';
  }

  static String moneyCompact(double value, {bool showSign = false}) {
    final abs = _compactCurrency.format(value.abs());
    if (value < 0) return '-¥$abs';
    if (showSign && value > 0) return '+¥$abs';
    return '¥$abs';
  }

  static String nav(double value) => value.toStringAsFixed(4);

  static String shares(double value) => _currency.format(value);

  static String percent(double value, {bool showSign = true}) {
    final sign = showSign && value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  /// Chinese fund convention: positive = red, negative = green, zero = muted.
  static Color changeColor(double value) {
    if (value > 0.0001) return AppColors.up;
    if (value < -0.0001) return AppColors.down;
    return AppColors.muted;
  }

  static Color changeSoftColor(double value) {
    if (value > 0.0001) return AppColors.upSoft;
    if (value < -0.0001) return AppColors.downSoft;
    return AppColors.subtleFill;
  }

  static String shortDate(DateTime date) =>
      DateFormat('MM/dd').format(date);

  static String fullDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  static String timeHm(DateTime date) =>
      DateFormat('HH:mm').format(date);

  static String headerDate(DateTime date) {
    const weekdays = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
    final weekday = weekdays[(date.weekday - 1).clamp(0, 6)];
    return '${date.month}月${date.day}日 $weekday';
  }

  /// Deterministic soft badge palette keyed by fund code or group name.
  static const List<Color> groupPalette = [
    AppColors.accent,
    AppColors.accentLight,
    AppColors.ink,
    Color(0xFFC9CED8),
    Color(0xFF34B3A0),
    Color(0xFFF59E6C),
  ];

  static Color badgeColorFor(String key) {
    final hash = key.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return groupPalette[hash % (groupPalette.length - 1 == 0 ? 1 : groupPalette.length)];
  }
}

class BentoCard extends StatelessWidget {
  const BentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius ?? AppRadii.cardRadius,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );
  }
}

class BentoCardHeader extends StatelessWidget {
  const BentoCardHeader({
    super.key,
    required this.title,
    this.trailing,
    this.leadingBadge,
    this.subtitle,
  });

  final String title;
  final Widget? trailing;
  final Widget? leadingBadge;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.drag_indicator_rounded,
          size: 16,
          color: Color(0xFFC2C6CE),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: AppTextStyles.sectionTitle(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (leadingBadge != null) ...[
                    const SizedBox(width: 8),
                    leadingBadge!,
                  ],
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppTextStyles.labelMuted(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Text(
        '$count',
        style: AppTextStyles.tabular(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}
