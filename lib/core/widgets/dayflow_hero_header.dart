import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../features/notifications/data/notification_service.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../theme/dayflow_theme.dart';
import 'dayflow_user_avatar.dart';

/// Header gradient premium yang dipakai di seluruh tab.
///
/// Struktur visualnya sama dengan hero Home: gradient biru-ungu, glow,
/// tekstur titik, sheen diagonal, brand row (logo + notifikasi + avatar),
/// lalu judul halaman. Widget ini juga bisa menampung konten custom dan
/// kartu yang menimpa bagian bawah header (dipakai Home untuk progress card).
class DayFlowHeroHeader extends StatefulWidget {
  const DayFlowHeroHeader({
    super.key,
    this.title,
    this.subtitle,
    this.child,
    this.trailing,
    this.footer,
    this.overlap,
    this.overlapOffset = 38,
    this.overlapSpace = 0,
    this.headerHeight,
    this.showBrandRow = true,
    this.leading,
    this.onBack,
  });

  /// Judul halaman. Dipakai kalau [child] tidak diisi.
  final String? title;

  /// Subjudul halaman.
  final String? subtitle;

  /// Konten custom di bawah brand row (dipakai Home untuk sapaan).
  final Widget? child;

  /// Aksi di sisi kanan judul, misalnya tombol refresh atau "hari ini".
  final Widget? trailing;

  /// Konten tambahan di bawah judul, misalnya stat chip.
  final Widget? footer;

  /// Kartu yang menimpa bagian bawah header (progress card Home).
  final Widget? overlap;

  /// Seberapa jauh kartu overlap masuk ke header.
  final double overlapOffset;

  /// Ruang tambahan di bawah header untuk kartu overlap.
  final double overlapSpace;

  /// Tinggi header. Default menyesuaikan safe area.
  final double? headerHeight;

  /// Tampilkan brand row (logo, notifikasi, avatar).
  final bool showBrandRow;

  /// Widget di paling kiri, misalnya tombol back atau avatar.
  final Widget? leading;

  /// Jika diisi, tampilkan tombol back glass.
  final VoidCallback? onBack;

  @override
  State<DayFlowHeroHeader> createState() => _DayFlowHeroHeaderState();
}

class _DayFlowHeroHeaderState extends State<DayFlowHeroHeader> {
  final NotificationService _notificationService = NotificationService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _notificationStream =
      _notificationService.watchNotifications();

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProfilePage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final hasFooter = widget.footer != null;
    final headerHeight =
        widget.headerHeight ?? (topPadding + (hasFooter ? 224 : 186));
    final totalHeight = headerHeight + widget.overlapSpace;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: headerHeight,
            decoration: BoxDecoration(
              gradient: DayFlowGradients.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(34),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E3A8A).withValues(alpha: 0.24),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  right: -60,
                  top: -80,
                  child: _glow(
                    230,
                    Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                Positioned(
                  right: -40,
                  bottom: -110,
                  child: _glow(
                    250,
                    DayFlowColors.lavender.withValues(alpha: 0.30),
                  ),
                ),
                Positioned(
                  left: -80,
                  bottom: -130,
                  child: _glow(
                    210,
                    const Color(0xFF60A5FA).withValues(alpha: 0.20),
                  ),
                ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _HeroDotPainter(),
                    ),
                  ),
                ),
                Positioned(
                  top: -120,
                  right: 44,
                  child: Transform.rotate(
                    angle: -0.38,
                    child: Container(
                      width: 90,
                      height: 320,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.12),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    topPadding + 14,
                    20,
                    20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.onBack != null || widget.leading != null) ...[
                        Row(
                          children: [
                            if (widget.onBack != null)
                              _HeroBackButton(onBack: widget.onBack!)
                            else
                              widget.leading!,
                            const SizedBox(width: 12),
                          ],
                        ),
                      ],
                      if (widget.showBrandRow) ...[
                        _HeroBrandRow(
                          unreadStream: _notificationStream,
                          onNotifications: _openNotifications,
                          onProfile: _openProfile,
                        ),
                        const SizedBox(height: 22),
                      ],
                      if (widget.child != null)
                        widget.child!
                      else if (widget.title != null)
                        _HeroTitleBlock(
                          title: widget.title!,
                          subtitle: widget.subtitle,
                          trailing: widget.trailing,
                        ),
                      if (widget.footer != null) ...[
                        const SizedBox(height: 16),
                        widget.footer!,
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.overlap != null)
            Positioned(
              left: 20,
              right: 20,
              top: headerHeight - widget.overlapOffset,
              child: widget.overlap!,
            ),
        ],
      ),
    );
  }
}

class _HeroTitleBlock extends StatelessWidget {
  const _HeroTitleBlock({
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 25,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: Colors.white,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.78),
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

class _HeroBackButton extends StatelessWidget {
  const _HeroBackButton({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onBack,
      tooltip: 'Back',
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        fixedSize: const Size(42, 42),
      ),
      icon: const Icon(
        Icons.arrow_back_rounded,
        color: Colors.white,
        size: 20,
      ),
    );
  }
}

class _HeroBrandRow extends StatelessWidget {
  const _HeroBrandRow({
    required this.unreadStream,
    required this.onNotifications,
    required this.onProfile,
  });

  final Stream<QuerySnapshot<Map<String, dynamic>>> unreadStream;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFDBEAFE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.20),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset(
              'assets/images/dayflow_logo.jpg',
              width: 42,
              height: 42,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                color: const Color(0xFFDBEAFE),
                child: const Text(
                  'D',
                  style: TextStyle(
                    color: Color(0xFF1D4ED8),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DayFlow',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.7,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: unreadStream,
          builder: (context, snapshot) {
            final unread = (snapshot.data?.docs ?? [])
                .where((doc) => doc.data()['read'] != true)
                .length;

            return GestureDetector(
              onTap: onNotifications,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 1,
                      top: 1,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFB7185),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 10),
        _HeroAvatar(onTap: onProfile),
      ],
    );
  }
}

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFF93C5FD)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const ClipOval(
              child: DayFlowUserAvatar(radius: 18),
            ),
          ),
          Positioned(
            right: 1,
            bottom: 1,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _glow(double size, Color color) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ),
    ),
  );
}

class _HeroDotPainter extends CustomPainter {
  const _HeroDotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    const spacing = 18.0;
    final maxX = size.width * 0.62;

    for (double y = 10; y < size.height; y += spacing) {
      for (double x = 10; x < maxX; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.05, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
