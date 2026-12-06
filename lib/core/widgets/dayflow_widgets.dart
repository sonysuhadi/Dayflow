import 'package:flutter/material.dart';

import '../theme/dayflow_theme.dart';

/// Header seksi dengan judul, subjudul opsional, dan aksi "See all".
class DayFlowSectionHeader extends StatelessWidget {
  const DayFlowSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTrailingTap,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: DayFlowText.sectionTitle),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: DayFlowColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null)
          GestureDetector(
            onTap: onTrailingTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    trailing!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: DayFlowColors.primary,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 10,
                    color: DayFlowColors.primary,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Kotak ikon dengan gradient dan shadow lembut.
class DayFlowGradientIcon extends StatelessWidget {
  const DayFlowGradientIcon({
    super.key,
    required this.icon,
    this.gradient = DayFlowGradients.button,
    this.size = 44,
    this.iconSize,
    this.shadow = true,
  });

  final IconData icon;
  final Gradient gradient;
  final double size;
  final double? iconSize;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: DayFlowColors.primary.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: iconSize ?? size * 0.46,
      ),
    );
  }
}

/// Efek tekan halus (scale) untuk kartu / tombol custom.
class DayFlowPressable extends StatefulWidget {
  const DayFlowPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = DayFlowRadii.card,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  State<DayFlowPressable> createState() => _DayFlowPressableState();
}

class _DayFlowPressableState extends State<DayFlowPressable> {
  double _scale = 1;

  void _setScale(double value) {
    if (!mounted) return;
    setState(() => _scale = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _setScale(0.97),
      onTapUp: widget.onTap == null ? null : (_) => _setScale(1),
      onTapCancel: widget.onTap == null ? null : () => _setScale(1),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Progress bar dengan animasi dan gradient.
class DayFlowProgressBar extends StatelessWidget {
  const DayFlowProgressBar({
    super.key,
    required this.value,
    this.height = 10,
    this.gradient = DayFlowGradients.progress,
    this.trackColor = const Color(0xFFE8EDF5),
    this.duration = const Duration(milliseconds: 900),
  });

  final double value;
  final double height;
  final Gradient gradient;
  final Color trackColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Stack(
            children: [
              Container(
                height: height,
                color: trackColor,
              ),
              FractionallySizedBox(
                widthFactor: animated == 0 ? 0.0001 : animated,
                alignment: Alignment.centerLeft,
                child: Container(
                  height: height,
                  decoration: BoxDecoration(gradient: gradient),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Checkbox custom dengan animasi gradient.
class DayFlowCheckbox extends StatelessWidget {
  const DayFlowCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
    this.size = 24,
  });

  final bool checked;
  final ValueChanged<bool> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!checked),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: checked ? DayFlowGradients.button : null,
            color: checked ? null : Colors.white,
            borderRadius: BorderRadius.circular(size * 0.32),
            border: Border.all(
              color: checked
                  ? Colors.transparent
                  : DayFlowColors.border.withValues(alpha: 0.9),
              width: 1.5,
            ),
            boxShadow: checked
                ? [
                    BoxShadow(
                      color: DayFlowColors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: checked
              ? Icon(
                  Icons.check_rounded,
                  size: size * 0.62,
                  color: Colors.white,
                )
              : null,
        ),
      ),
    );
  }
}

/// Pill kecil untuk metadata (waktu, prioritas, kategori).
class DayFlowMetaPill extends StatelessWidget {
  const DayFlowMetaPill({
    super.key,
    required this.label,
    this.color = DayFlowColors.muted,
    this.icon,
    this.dot = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(DayFlowRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu putih standar DayFlow.
class DayFlowCard extends StatelessWidget {
  const DayFlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = DayFlowRadii.card,
    this.color = DayFlowColors.surface,
    this.borderColor = DayFlowColors.border,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color borderColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: shadow ? DayFlowShadows.soft : null,
      ),
      child: child,
    );
  }
}

/// Empty state yang elegan.
class DayFlowEmptyState extends StatelessWidget {
  const DayFlowEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return DayFlowCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              gradient: DayFlowGradients.soft,
              shape: BoxShape.circle,
              border: Border.all(
                color: DayFlowColors.primary.withValues(alpha: 0.10),
              ),
            ),
            child: Icon(icon, size: 28, color: DayFlowColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: DayFlowColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: DayFlowColors.muted,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Skeleton loading dengan animasi pulse.
class DayFlowSkeleton extends StatefulWidget {
  const DayFlowSkeleton({
    super.key,
    this.height = 96,
    this.width = double.infinity,
    this.radius = 20,
  });

  final double height;
  final double width;
  final double radius;

  @override
  State<DayFlowSkeleton> createState() => _DayFlowSkeletonState();
}

class _DayFlowSkeletonState extends State<DayFlowSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEFF3F9), Color(0xFFE6ECF5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Tombol gradient reusable.
class DayFlowGradientButton extends StatelessWidget {
  const DayFlowGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 52,
    this.expand = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? const LinearGradient(
                colors: [Color(0xFFCBD5E1), Color(0xFFE2E8F0)],
              )
            : DayFlowGradients.button,
        borderRadius: BorderRadius.circular(16),
        boxShadow: onPressed == null ? null : DayFlowShadows.primary,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );

    return DayFlowPressable(
      onTap: onPressed,
      borderRadius: 16,
      child:
          expand ? SizedBox(width: double.infinity, child: content) : content,
    );
  }
}

/// Header halaman standar (Tasks, Calendar, Files, Chat).
class DayFlowPageHeader extends StatelessWidget {
  const DayFlowPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: DayFlowText.pageTitle),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: DayFlowColors.muted,
                  ),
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

/// Floating action button dengan gradient brand DayFlow.
class DayFlowFab extends StatelessWidget {
  const DayFlowFab({
    super.key,
    this.label,
    required this.icon,
    required this.onPressed,
  });

  /// Kalau null, tombol tampil bulat dengan ikon saja.
  final String? label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isRound = label == null;

    return Container(
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? const LinearGradient(
                colors: [Color(0xFFCBD5E1), Color(0xFFE2E8F0)],
              )
            : DayFlowGradients.button,
        shape: isRound ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isRound ? null : BorderRadius.circular(18),
        boxShadow: onPressed == null ? null : DayFlowShadows.primary,
      ),
      child: Material(
        color: Colors.transparent,
        shape: isRound ? const CircleBorder() : null,
        child: InkWell(
          onTap: onPressed,
          customBorder: isRound ? const CircleBorder() : null,
          borderRadius: isRound ? null : BorderRadius.circular(18),
          child: isRound
              ? Tooltip(
                  message: 'Tambah tugas',
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(icon, size: 26, color: Colors.white),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 19, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        label!,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
