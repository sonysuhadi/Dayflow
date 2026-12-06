import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/dayflow_theme.dart';
import '../../../core/widgets/dayflow_hero_header.dart';
import '../../../core/widgets/dayflow_widgets.dart';
import '../../tasks/data/task_service.dart';
import '../../workspace/presentation/workspace_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.onOpenTab});

  /// Callback untuk berpindah tab dari MainShell.
  final ValueChanged<int>? onOpenTab;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TaskService _taskService = TaskService();

  // Stream dibuat sekali supaya StreamBuilder tidak berlangganan ulang
  // setiap kali widget di-rebuild.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _tasksStream =
      _taskService.watchTasks();

  void _openTab(int index) => widget.onOpenTab?.call(index);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Selamat pagi'
        : now.hour < 17
            ? 'Selamat siang'
            : 'Selamat sore';

    final rawName = user?.displayName?.trim() ?? '';
    final firstName = rawName.isEmpty ? '' : rawName.split(' ').first;
    final greetingLine =
        firstName.isEmpty ? '$greeting 👋' : '$greeting, $firstName 👋';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _tasksStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _DashboardError(error: snapshot.error);
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _DashboardLoading();
        }

        final docs = snapshot.data?.docs ?? [];
        final tasks = docs
            .map((doc) => _TaskEntry(id: doc.id, data: doc.data()))
            .toList();

        final total = tasks.length;
        final completed = tasks.where((task) => task.completed).length;
        final active = total - completed;
        final progress = total == 0 ? 0.0 : completed / total;

        final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
        final inProgress = tasks.where((task) {
          if (task.completed) return false;
          final due = task.dueDate;
          return due != null && !due.isAfter(endOfToday);
        }).length;
        final todo = active - inProgress;

        final today = DateTime(now.year, now.month, now.day);

        final todayTasks = tasks.where((task) {
          final due = task.dueDate;
          return due != null &&
              due.year == now.year &&
              due.month == now.month &&
              due.day == now.day;
        }).toList()
          ..sort((a, b) {
            if (a.completed != b.completed) return a.completed ? 1 : -1;
            return (a.dueDate ?? now).compareTo(b.dueDate ?? now);
          });

        final upcoming = tasks.where((task) {
          final due = task.dueDate;
          if (due == null || task.completed) return false;
          return DateTime(due.year, due.month, due.day).isAfter(today);
        }).toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

        final activity = _buildActivity(tasks);

        return ColoredBox(
          color: DayFlowColors.background,
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            children: [
              _HomeHero(
                date: _formatHeroDate(now),
                greeting: greetingLine,
                progress: progress,
                completed: completed,
                inProgress: inProgress,
                todo: todo,
                total: total,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DayFlowSectionHeader(title: 'Pintasan Cepat'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ShortcutCard(
                            icon: Icons.add_rounded,
                            label: 'Tugas Baru',
                            accent: DayFlowColors.primary,
                            background: const LinearGradient(
                              colors: [Color(0xFFEAF2FF), Color(0xFFDCE9FF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            onTap: () => _openTab(1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ShortcutCard(
                            icon: Icons.folder_rounded,
                            label: 'File Saya',
                            accent: const Color(0xFF10B981),
                            background: const LinearGradient(
                              colors: [Color(0xFFE7FBF2), Color(0xFFD3F6E6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            onTap: () => _openTab(3),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ShortcutCard(
                            icon: Icons.groups_rounded,
                            label: 'Workspace',
                            accent: DayFlowColors.accent,
                            background: const LinearGradient(
                              colors: [Color(0xFFF3ECFF), Color(0xFFE8DBFF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            onTap: () => _openWorkspace(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    DayFlowSectionHeader(
                      title: 'Tugas Hari Ini',
                      trailing: 'Lihat semua',
                      onTrailingTap: () => _openTab(1),
                    ),
                    const SizedBox(height: 14),
                    if (todayTasks.isEmpty)
                      DayFlowEmptyState(
                        icon: Icons.event_available_rounded,
                        title: 'Tidak ada tugas hari ini',
                        subtitle:
                            'Jadwalmu sedang kosong. Tambahkan tugas agar harimu tetap terarah.',
                        action: DayFlowGradientButton(
                          label: 'Tambah tugas',
                          icon: Icons.add_rounded,
                          height: 42,
                          expand: false,
                          onPressed: () => _openTab(1),
                        ),
                      )
                    else
                      _TodayTimeline(
                        tasks: todayTasks.take(5).toList(),
                        onTap: () => _openTab(1),
                        onToggle: (task, value) async {
                          try {
                            await _taskService.setCompleted(
                              task.id,
                              value,
                            );
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal memperbarui tugas: $error',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    const SizedBox(height: 18),
                    DayFlowSectionHeader(
                      title: 'Jadwal Mendatang',
                      subtitle: upcoming.isEmpty
                          ? 'Tidak ada jadwal mendatang'
                          : '${upcoming.length} jadwal mendatang',
                      trailing: 'Lihat semua',
                      onTrailingTap: () => _openTab(2),
                    ),
                    const SizedBox(height: 14),
                    if (upcoming.isEmpty)
                      const DayFlowEmptyState(
                        icon: Icons.event_note_rounded,
                        title: 'Tidak ada jadwal mendatang',
                        subtitle:
                            'Jadwal dengan tenggat mendatang akan muncul di sini.',
                      )
                    else
                      _UpcomingTimeline(
                        tasks: upcoming.take(4).toList(),
                        onTap: () => _openTab(2),
                      ),
                    const SizedBox(height: 28),
                    const DayFlowSectionHeader(
                      title: 'Aktivitas Terbaru',
                      subtitle: 'Pergerakan tugas terbarumu',
                    ),
                    const SizedBox(height: 14),
                    if (activity.isEmpty)
                      const DayFlowEmptyState(
                        icon: Icons.history_rounded,
                        title: 'Belum ada aktivitas',
                        subtitle:
                            'Buat atau selesaikan tugas, aktivitasmu akan muncul di sini.',
                      )
                    else
                      _ActivityTimeline(items: activity, now: now),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static List<_ActivityEntry> _buildActivity(List<_TaskEntry> tasks) {
    final entries = <_ActivityEntry>[];

    for (final task in tasks) {
      final created = task.createdAt;
      final updated = task.updatedAt;

      if (task.completed) {
        final time = updated ?? created;
        if (time != null) {
          entries.add(
            _ActivityEntry(
              icon: Icons.check_rounded,
              color: DayFlowColors.success,
              title: 'Tugas selesai',
              subtitle: task.title,
              time: time,
            ),
          );
        }
      } else if (created != null) {
        entries.add(
          _ActivityEntry(
            icon: Icons.add_rounded,
            color: DayFlowColors.primary,
            title: 'Tugas dibuat',
            subtitle: task.title,
            time: created,
          ),
        );
      }
    }

    entries.sort((a, b) => b.time.compareTo(a.time));
    return entries.take(4).toList();
  }

  static void _openWorkspace(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const WorkspacePage(),
      ),
    );
  }
}

// ============================================================
// DATA MODELS
// ============================================================

class _TaskEntry {
  const _TaskEntry({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  String get title {
    final value = data['title']?.toString().trim() ?? '';
    return value.isEmpty ? 'Tugas tanpa judul' : value;
  }

  String get category => data['category']?.toString() ?? 'Personal';

  String get categoryLabel {
    switch (category) {
      case 'Task':
        return 'Tugas';
      case 'Event':
        return 'Acara';
      case 'Meeting':
        return 'Rapat';
      case 'Personal':
        return 'Pribadi';
      case 'Academic':
        return 'Akademik';
      case 'Work':
        return 'Kerja';
      case 'Other':
        return 'Lainnya';
      default:
        return category;
    }
  }

  String get priority => data['priority']?.toString() ?? 'Medium';

  bool get completed => data['isCompleted'] == true;

  DateTime? get dueDate => (data['dueDate'] as Timestamp?)?.toDate();

  DateTime? get createdAt => (data['createdAt'] as Timestamp?)?.toDate();

  DateTime? get updatedAt => (data['updatedAt'] as Timestamp?)?.toDate();
}

class _ActivityEntry {
  const _ActivityEntry({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final DateTime time;
}

// ============================================================
// HOME HERO (GRADIENT HEADER + PROGRESS CARD)
// ============================================================

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.date,
    required this.greeting,
    required this.progress,
    required this.completed,
    required this.inProgress,
    required this.todo,
    required this.total,
  });

  final String date;
  final String greeting;
  final double progress;
  final int completed;
  final int inProgress;
  final int todo;
  final int total;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.viewPaddingOf(context).top;

    return DayFlowHeroHeader(
      headerHeight: topPadding + 210,
      overlapSpace: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: Colors.white.withValues(alpha: 0.72),
              ),
              const SizedBox(width: 6),
              Text(
                date,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            greeting,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 25,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Yuk produktif hari ini!',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
      overlap: _ProgressCard(
        progress: progress,
        completed: completed,
        inProgress: inProgress,
        todo: todo,
        total: total,
      ),
    );
  }
}

// ============================================================
// PROGRESS CARD
// ============================================================

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.progress,
    required this.completed,
    required this.inProgress,
    required this.todo,
    required this.total,
  });

  final double progress;
  final int completed;
  final int inProgress;
  final int todo;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: DayFlowColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: DayFlowColors.border.withValues(alpha: 0.7),
        ),
        boxShadow: DayFlowShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Progres Tugas',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: DayFlowColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '$completed / $total completed',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: DayFlowColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _GradientRing(
                value: progress,
                size: 84,
                label: '$percent%',
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendRow(
                      color: DayFlowColors.success,
                      label: 'Selesai',
                      count: completed,
                    ),
                    const SizedBox(height: 9),
                    _LegendRow(
                      color: DayFlowColors.primary,
                      label: 'Sedang Berjalan',
                      count: inProgress,
                    ),
                    const SizedBox(height: 9),
                    _LegendRow(
                      color: const Color(0xFF94A3B8),
                      label: 'Akan Dikerjakan',
                      count: todo,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DayFlowProgressBar(
                  value: progress,
                  height: 8,
                  gradient: DayFlowGradients.button,
                  trackColor: const Color(0xFFE8EDF5),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: DayFlowColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GradientRing extends StatelessWidget {
  const _GradientRing({
    required this.value,
    required this.size,
    required this.label,
  });

  final double value;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return CustomPaint(
            painter: _RingPainter(progress: animated),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: DayFlowColors.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = const Color(0xFFE8EDF5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    canvas.drawCircle(center, radius, track);

    if (progress <= 0) return;

    final arcPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [
          DayFlowColors.primary,
          DayFlowColors.secondary,
          DayFlowColors.accent,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$count $label',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: DayFlowColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SHORTCUT CARD
// ============================================================

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.label,
    required this.accent,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final Gradient background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DayFlowPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          gradient: background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accent.withValues(alpha: 0.08),
          ),
          boxShadow: DayFlowShadows.soft,
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: DayFlowColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TODAY TASK CARD
// ============================================================

class _TodayTimeline extends StatelessWidget {
  const _TodayTimeline({
    required this.tasks,
    required this.onToggle,
    required this.onTap,
  });

  final List<_TaskEntry> tasks;
  final void Function(_TaskEntry task, bool value) onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(tasks.length, (index) {
        final task = tasks[index];
        final last = index == tasks.length - 1;
        final accent = _priorityColor(task.priority);
        final due = task.dueDate;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 46,
                child: Column(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: DayFlowGradients.soft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: DayFlowColors.primary.withValues(alpha: 0.12),
                        ),
                      ),
                      child: DayFlowCheckbox(
                        checked: task.completed,
                        size: 22,
                        onChanged: (value) => onToggle(task, value),
                      ),
                    ),
                    if (!last)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: DayFlowColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 0 : 12),
                  child: DayFlowPressable(
                    onTap: onTap,
                    borderRadius: 18,
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: DayFlowColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: task.completed
                              ? DayFlowColors.border.withValues(alpha: 0.55)
                              : DayFlowColors.border.withValues(alpha: 0.85),
                        ),
                        boxShadow: task.completed ? null : DayFlowShadows.soft,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: task.completed
                                        ? DayFlowColors.muted
                                        : DayFlowColors.ink,
                                    decoration: task.completed
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: DayFlowColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  due == null
                                      ? task.categoryLabel
                                      : '${_formatTime(due)} · ${task.categoryLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: DayFlowColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _PriorityPill(
                            priority: task.priority,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
    required this.priority,
    required this.color,
  });

  final String priority;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _priorityLabel(priority),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

// ============================================================
// UPCOMING TIMELINE
// ============================================================

class _UpcomingTimeline extends StatelessWidget {
  const _UpcomingTimeline({
    required this.tasks,
    required this.onTap,
  });

  final List<_TaskEntry> tasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(tasks.length, (index) {
        final task = tasks[index];
        final due = task.dueDate!;
        final last = index == tasks.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 52,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: DayFlowColors.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: DayFlowColors.border.withValues(alpha: 0.8),
                        ),
                        boxShadow: DayFlowShadows.soft,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            color:
                                DayFlowColors.primary.withValues(alpha: 0.08),
                            child: Text(
                              _shortMonth(due.month).toUpperCase(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: DayFlowColors.primary,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(
                              '${due.day}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                height: 1,
                                color: DayFlowColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!last)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: DayFlowColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 0 : 12),
                  child: DayFlowPressable(
                    onTap: onTap,
                    borderRadius: 18,
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: DayFlowColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: DayFlowColors.border.withValues(alpha: 0.85),
                        ),
                        boxShadow: DayFlowShadows.soft,
                      ),
                      child: Row(
                        children: [
                          const DayFlowGradientIcon(
                            icon: Icons.event_rounded,
                            gradient: DayFlowGradients.violet,
                            size: 36,
                            iconSize: 17,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DayFlowColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_formatTime(due)} · ${task.categoryLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: DayFlowColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: DayFlowColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ============================================================
// ACTIVITY TIMELINE
// ============================================================

class _ActivityTimeline extends StatelessWidget {
  const _ActivityTimeline({required this.items, required this.now});

  final List<_ActivityEntry> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return DayFlowCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final last = index == items.length - 1;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.icon, size: 17, color: item.color),
                  ),
                  if (!last)
                    Container(
                      width: 2,
                      height: 28,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: DayFlowColors.border,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 10 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: DayFlowColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: DayFlowColors.muted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _relativeTime(item.time, now),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: DayFlowColors.muted.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// LOADING & ERROR
// ============================================================

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;

    return ColoredBox(
      color: DayFlowColors.background,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, topPadding + 18, 20, 130),
        children: const [
          DayFlowSkeleton(height: 66, radius: 18),
          SizedBox(height: 22),
          DayFlowSkeleton(height: 168, radius: 24),
          SizedBox(height: 28),
          DayFlowSkeleton(height: 92, radius: 20),
          SizedBox(height: 14),
          DayFlowSkeleton(height: 92, radius: 20),
          SizedBox(height: 14),
          DayFlowSkeleton(height: 92, radius: 20),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DayFlowColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DayFlowCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DayFlowGradientIcon(
                  icon: Icons.cloud_off_rounded,
                  gradient: DayFlowGradients.danger,
                  size: 52,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Gagal memuat dasbor',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DayFlowColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: DayFlowColors.muted,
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

// ============================================================
// HELPERS
// ============================================================

Color _priorityColor(String priority) {
  switch (priority.toLowerCase()) {
    case 'high':
      return DayFlowColors.danger;
    case 'low':
      return DayFlowColors.primary;
    default:
      return DayFlowColors.warning;
  }
}

String _priorityLabel(String priority) {
  switch (priority.toLowerCase()) {
    case 'high':
      return 'Tinggi';
    case 'low':
      return 'Rendah';
    default:
      return 'Sedang';
  }
}

const List<String> _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatHeroDate(DateTime date) {
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

String _shortMonth(int month) => _shortMonths[month - 1];

String _formatTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _relativeTime(DateTime date, DateTime now) {
  final diff = now.difference(date);

  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays == 1) return 'Kemarin';
  if (diff.inDays < 7) return '${diff.inDays} hr lalu';

  return '${date.day} ${_shortMonth(date.month)} ${date.year}';
}
