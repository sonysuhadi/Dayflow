import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/notifications/data/notification_engine.dart';
import '../../features/notifications/data/notification_service.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/tasks/presentation/tasks_page.dart';
import '../../features/calendar/presentation/calendar_page.dart';
import '../../features/files/presentation/files_page.dart';
import '../../features/chat/presentation/chat_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../theme/dayflow_theme.dart';
import 'dayflow_user_avatar.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _headerVisible = true;

  late final List<Widget> _pages;

  final NotificationService _notificationService = NotificationService();
  final NotificationEngine _notificationEngine = NotificationEngine();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _notificationStream =
      _notificationService.watchNotifications().asBroadcastStream();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notificationSub;

  final Set<String> _seenNotificationIds = <String>{};
  bool _notificationSeenReady = false;

  @override
  void initState() {
    super.initState();

    _pages = [
      DashboardPage(onOpenTab: _openTab),
      const TasksPage(),
      const CalendarPage(),
      const FilesPage(),
      const ChatPage(),
    ];

    _notificationEngine.start();
    _notificationSub = _notificationStream.listen(_onNotifications);
  }

  void _onNotifications(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (!_notificationSeenReady) {
      _seenNotificationIds.addAll(snapshot.docs.map((doc) => doc.id));
      _notificationSeenReady = true;
      return;
    }

    for (final doc in snapshot.docs) {
      if (!_seenNotificationIds.add(doc.id)) continue;

      final data = doc.data();
      if (data['read'] == true) continue;

      _showNotificationBanner(
        title: data['title']?.toString() ?? 'Notifikasi',
        body: data['body']?.toString() ?? '',
        type: data['type']?.toString() ?? 'info',
      );
    }
  }

  void _showNotificationBanner({
    required String title,
    required String body,
    required String type,
  }) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          backgroundColor: DayFlowColors.ink,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _notificationIcon(type),
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  IconData _notificationIcon(String type) {
    switch (type.toLowerCase()) {
      case 'task':
        return Icons.task_alt_rounded;
      case 'chat':
        return Icons.chat_bubble_outline_rounded;
      case 'workspace':
        return Icons.groups_2_outlined;
      case 'file':
        return Icons.folder_open_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    _notificationEngine.stop();
    super.dispose();
  }

  void _openTab(int index) {
    if (index < 0 || index >= _pages.length || !mounted) return;

    if (_index == index && _headerVisible) return;

    setState(() {
      _index = index;
      _headerVisible = true;
    });
  }

  bool _handleScroll(ScrollNotification notification) {
    if (_index == 0) return false;
    if (notification.depth != 0) return false;
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification.metrics.pixels <= 0) {
      if (!_headerVisible && mounted) {
        setState(() => _headerVisible = true);
      }
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;

      if (delta > 3 && _headerVisible) {
        setState(() => _headerVisible = false);
      } else if (delta < -3 && !_headerVisible) {
        setState(() => _headerVisible = true);
      }
    }

    return false;
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProfilePage(),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final topPadding = MediaQuery.paddingOf(context).top;

    const headerHeight = 76.0;
    const headerBottomGap = 12.0;
    const headerTotalHeight = headerHeight + headerBottomGap;

    final showShellHeader = _index != 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _index == 0
            ? Brightness.light
            : (isDark ? Brightness.light : Brightness.dark),
        statusBarBrightness: _index == 0
            ? Brightness.dark
            : (isDark ? Brightness.dark : Brightness.light),
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _handleScroll,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOutCubic,
                height: !showShellHeader
                    ? 0
                    : topPadding + (_headerVisible ? headerTotalHeight : 0),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: topPadding + headerTotalHeight,
                    maxHeight: topPadding + headerTotalHeight,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        bottom: headerBottomGap,
                      ),
                      child: SizedBox(
                        height: topPadding + headerHeight,
                        child: ColoredBox(
                          color: theme.scaffoldBackgroundColor,
                          child: Padding(
                            padding: EdgeInsets.only(top: topPadding),
                            child: _buildPlainHeader(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [
                    _pages[0],
                    for (var i = 1; i < _pages.length; i++)
                      MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: _pages[i],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: 10,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 18,
                sigmaY: 18,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B).withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : const Color(0xFFE8EDF5),
                  ),
                  boxShadow: DayFlowShadows.floating,
                ),
                child: Row(
                  children: [
                    _navItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Beranda',
                      index: 0,
                      isDark: isDark,
                    ),
                    _navItem(
                      icon: Icons.check_circle_outline_rounded,
                      activeIcon: Icons.check_circle_rounded,
                      label: 'Tugas',
                      index: 1,
                      isDark: isDark,
                    ),
                    _navItem(
                      icon: Icons.calendar_month_outlined,
                      activeIcon: Icons.calendar_month_rounded,
                      label: 'Kalender',
                      index: 2,
                      isDark: isDark,
                    ),
                    _navItem(
                      icon: Icons.folder_open_outlined,
                      activeIcon: Icons.folder_rounded,
                      label: 'File',
                      index: 3,
                      isDark: isDark,
                    ),
                    _navItem(
                      icon: Icons.chat_bubble_outline_rounded,
                      activeIcon: Icons.chat_bubble_rounded,
                      label: 'Obrolan',
                      index: 4,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlainHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? Colors.white : DayFlowColors.ink;
    final surface = Theme.of(context).colorScheme.surface;
    final scaffold = Theme.of(context).scaffoldBackgroundColor;

    final border = DayFlowColors.border.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: surface,
              border: Border.all(color: border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/dayflow_logo.jpg',
                width: 42,
                height: 42,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    color: DayFlowColors.surfaceMuted,
                    child: const Text(
                      'D',
                      style: TextStyle(
                        color: DayFlowColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'DayFlow',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: ink,
              ),
            ),
          ),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _notificationStream,
            builder: (context, snapshot) {
              final unread = (snapshot.data?.docs ?? [])
                  .where((doc) => doc.data()['read'] != true)
                  .length;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scaffold,
                      border: Border.all(color: border),
                    ),
                    child: IconButton(
                      tooltip: 'Notifikasi',
                      style: IconButton.styleFrom(
                        foregroundColor: ink,
                        fixedSize: const Size(42, 42),
                        minimumSize: const Size(42, 42),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: _openNotifications,
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        size: 21,
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: DayFlowColors.danger,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: scaffold,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          unread > 9 ? '9+' : '$unread',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            height: 1.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openProfile,
              customBorder: const CircleBorder(),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surface,
                  border: Border.all(color: border),
                ),
                child: DayFlowUserAvatar(
                  radius: 18,
                  background: surface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    required bool isDark,
  }) {
    final selected = _index == index;

    final inactiveColor = isDark ? Colors.white60 : DayFlowColors.muted;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: () => _openTab(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                gradient: selected ? DayFlowGradients.button : null,
                borderRadius: BorderRadius.circular(17),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: DayFlowColors.primary.withValues(
                            alpha: 0.20,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      selected ? activeIcon : icon,
                      key: ValueKey(selected),
                      size: 22,
                      color: selected ? Colors.white : inactiveColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? Colors.white : inactiveColor,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
