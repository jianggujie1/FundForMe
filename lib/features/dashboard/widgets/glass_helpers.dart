import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';

/// Shared formatters for money, percentages, dates and finance colors.
abstract final class AppFormat {
  static final NumberFormat _currency = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _compactCurrency = NumberFormat('#,##0', 'en_US');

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

  static String shortDate(DateTime date) => DateFormat('MM/dd').format(date);

  static String fullDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  static String timeHm(DateTime date) => DateFormat('HH:mm').format(date);

  static String headerDate(DateTime date) {
    const weekdays = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
    final weekday = weekdays[(date.weekday - 1).clamp(0, 6)];
    return '${date.month}月${date.day}日 $weekday';
  }

  /// Monochrome palette used to distinguish avatars and allocation segments.
  static const List<Color> groupPalette = [
    AppColors.ink,
    Color(0xFF4D5159),
    Color(0xFF7A7F89),
    Color(0xFFA6AAB3),
    Color(0xFF3A3D44),
    Color(0xFFC9CDD4),
  ];

  /// Deterministic monochrome tone keyed by fund code or group name.
  static Color badgeColorFor(String key) {
    final hash = key.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return groupPalette[hash % groupPalette.length];
  }
}

/// Soft light canvas with large blurred colour blobs. The blobs give the
/// frosted-glass cards underneath something to refract.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.canvasTop, AppColors.canvasBottom],
              ),
            ),
          ),
          const Positioned(
            top: -140,
            right: -110,
            child: _GlowBlob(size: 360, color: Color(0xFFBFC8DA)),
          ),
          const Positioned(
            top: 220,
            left: -160,
            child: _GlowBlob(size: 380, color: Color(0xFFD8D3E6)),
          ),
          const Positioned(
            bottom: -160,
            right: -80,
            child: _GlowBlob(size: 420, color: Color(0xFFC7D0DE)),
          ),
          const Positioned(
            top: 80,
            left: 80,
            child: _GlowBlob(size: 260, color: Color(0xFFFFFFFF)),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.85),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Frosted glass card. The frosted look comes from a translucent white fill,
/// white highlight border and soft shadow; real backdrop blur is opt-in via
/// [blur] because multiple large [BackdropFilter]s tank scroll and page-switch
/// frame times on mobile and web.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius,
    this.blur = 0,
    this.fill,
    this.border,
    this.shadows,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;

  /// Backdrop blur sigma. Keep at 0 for regular page cards; reserve > 0 for
  /// short-lived overlays (dialogs).
  final double blur;
  final Color? fill;
  final Color? border;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius ?? AppRadii.card);
    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill ?? AppColors.glassFill,
        borderRadius: borderRadius,
        border: Border.all(color: border ?? AppColors.glassBorder, width: 1),
      ),
      child: child,
    );
    if (blur > 0) {
      content = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: content,
      );
    }
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: shadows ?? AppShadows.card,
        ),
        child: ClipRRect(borderRadius: borderRadius, child: content),
      ),
    );
  }
}

/// Card header: title + optional subtitle and leading badge on the left,
/// trailing controls on the right. Title shrinks with ellipsis instead of
/// pushing trailing controls off-screen.
class GlassCardHeader extends StatelessWidget {
  const GlassCardHeader({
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: AppTextStyles.sectionTitle(),
                      maxLines: 1,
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
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: AppTextStyles.labelMuted(fontSize: 12.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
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
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Circular glass icon button (44px touch target) with optional ink fill and
/// loading state.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.filled = false,
    this.loading = false,
    this.size = 44,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool filled;
  final bool loading;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget iconChild = loading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: filled ? Colors.white : AppColors.ink,
            ),
          )
        : Icon(
            icon,
            size: size * 0.46,
            color: filled ? Colors.white : AppColors.ink,
          );

    Widget button = Material(
      color: filled ? AppColors.ink : Colors.white.withValues(alpha: 0.62),
      shape: CircleBorder(
        side: filled
            ? BorderSide.none
            : const BorderSide(color: AppColors.glassBorder),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: loading ? null : onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: iconChild),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }

    return Semantics(
      button: true,
      enabled: onPressed != null && !loading,
      label: tooltip,
      child: Opacity(
        opacity: onPressed == null && !loading ? 0.45 : 1,
        child: button,
      ),
    );
  }
}

/// Pill segmented control with ink-black active segment.
class GlassSegmented<T> extends StatelessWidget {
  const GlassSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.expand = false,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final children = options.map((option) {
      final active = option.value == selected;
      return Semantics(
        button: true,
        selected: active,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: AppRadii.pillRadius,
            onTap: () => onChanged(option.value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(
                horizontal: expand ? 10 : 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: active ? AppColors.ink : Colors.transparent,
                borderRadius: AppRadii.pillRadius,
                boxShadow: active
                    ? [
                        const BoxShadow(
                          color: Color(0x1F0B0D12),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  option.label,
                  maxLines: 1,
                  style: AppTextStyles.tabular(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.inkSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: AppRadii.pillRadius,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final child in children) ...[
            if (expand) Expanded(child: child) else child,
          ],
        ],
      ),
    );
  }
}

/// Frosted dialog shell shared by all modal forms.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.child,
    this.maxWidth = 480,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: SizedBox(
        width: maxWidth,
        child: GlassCard(
          radius: AppRadii.sheet,
          fill: AppColors.glassFillStrong,
          blur: 24,
          shadows: AppShadows.floating,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Monochrome pill identifying a trade type. Direction is conveyed by the
/// icon and label only — red/green stays reserved for profit and loss.
class TradeBadge extends StatelessWidget {
  const TradeBadge({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (type) {
      'sell' => ('卖出', Icons.arrow_upward_rounded),
      'sip' => ('定投', Icons.autorenew_rounded),
      _ => ('买入', Icons.arrow_downward_rounded),
    };
    final filled = type != 'sell';
    final fg = filled ? AppColors.ink : AppColors.inkSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: type == 'buy'
            ? AppColors.ink
            : Colors.white.withValues(alpha: 0.65),
        borderRadius: AppRadii.pillRadius,
        border: type == 'buy'
            ? null
            : Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: type == 'buy' ? Colors.white : fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTextStyles.tabular(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: type == 'buy' ? Colors.white : fg,
            ),
          ),
        ],
      ),
    );
  }
}
