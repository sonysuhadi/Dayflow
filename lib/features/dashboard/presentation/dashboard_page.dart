
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../tasks/data/task_service.dart';
import '../../workspace/presentation/workspace_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static final TaskService _taskService = TaskService();

  static const Color blue = Color(0xFF2563EB);
  static const Color teal = Color(0xFF0D9488);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color amber = Color(0xFFEA8A24);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFDC5555);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final name = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim().split(' ').first
        : 'there';

    final now = DateTime.now();

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    final date = '${months[now.month - 1]} ${now.day}, ${now.year}';

    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    final background = isDark
        ? const Color(0xFF111318)
        : const Color(0xFFF7F8FA);

    final foreground = isDark
        ? const Color(0xFFF1F3F5)
        : const Color(0xFF20242C);

    final muted = isDark
        ? const Color(0xFF9CA3AF)
        : const Color(0xFF7B8492);

    final surface = isDark
        ? const Color(0xFF1B1F26)
        : Colors.white;

    final border = isDark
        ? const Color(0xFF303640)
        : const Color(0xFFE7E9ED);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _taskService.watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load dashboard.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: blue),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        final total = docs.length;

        final completed = docs.where(
          (doc) => doc.data()['isCompleted'] == true,
        ).length;

        final active = total - completed;

        final progress = total == 0 ? 0.0 : completed / total;

        final todayTasks = docs.where((doc) {
          final data = doc.data();

          if (data['isCompleted'] == true) return false;

          final dueDate = data['dueDate'];

          if (dueDate is! Timestamp) return false;

          final taskDate = dueDate.toDate();

          return taskDate.year == now.year &&
              taskDate.month == now.month &&
              taskDate.day == now.day;
        }).toList();

        return Container(
          color: background,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
            children: [
              // HEADER
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          date.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$greeting, $name',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                            color: foreground,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Here is your overview for today.',
                          style: TextStyle(
                            fontSize: 13,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _IconBox(
                    icon: Icons.wb_sunny_outlined,
                    color: amber,
                    isDark: isDark,
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // TASK PROGRESS
              _SectionTitle(
                title: 'Task progress',
                trailing: '$completed / $total completed',
                color: foreground,
                muted: muted,
              ),

              const SizedBox(height: 13),

              _ProgressPanel(
                progress: progress,
                completed: completed,
                total: total,
                surface: surface,
                border: border,
                foreground: foreground,
                muted: muted,
                isDark: isDark,
              ),

              const SizedBox(height: 30),

              // SHORTCUTS
              _SectionTitle(
                title: 'Shortcuts',
                color: foreground,
              ),

              const SizedBox(height: 13),

              Row(
                children: [
                  Expanded(
                    child: _Shortcut(
                      icon: Icons.add_rounded,
                      label: 'New task',
                      color: blue,
                      background: const Color(0xFFEAF1FF),
                      onTap: () => _showMessage(
                        context,
                        'Add a new task from the Tasks menu.',
                      ),
                      foreground: foreground,
                      border: border,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Shortcut(
                      icon: Icons.folder_outlined,
                      label: 'My files',
                      color: teal,
                      background: const Color(0xFFE5F5F2),
                      onTap: () => _showMessage(
                        context,
                        'Open Files to manage your documents.',
                      ),
                      foreground: foreground,
                      border: border,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Shortcut(
                      icon: Icons.groups_outlined,
                      label: 'Workspace',
                      color: violet,
                      background: const Color(0xFFF0EAFE),
                      onTap: () => _openWorkspace(context),
                      foreground: foreground,
                      border: border,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // TODAY'S TASKS
              _SectionTitle(
                title: "Today's tasks",
                trailing: '${todayTasks.length}',
                color: foreground,
                muted: muted,
              ),

              const SizedBox(height: 13),

              if (todayTasks.isEmpty)
                _EmptyTasks(
                  surface: surface,
                  border: border,
                  foreground: foreground,
                  muted: muted,
                )
              else
                ...todayTasks.take(5).map((doc) {
                  final task = doc.data();

                  final title =
                      task['title'] as String? ?? 'Untitled';

                  final category =
                      task['category']?.toString() ?? 'Personal';

                  final priority =
                      task['priority']?.toString() ?? 'Medium';

                  final priorityColor =
                      priority.toLowerCase() == 'high'
                          ? red
                          : priority.toLowerCase() == 'low'
                              ? green
                              : amber;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _TaskRow(
                      title: title,
                      category: category,
                      priority: priority,
                      priorityColor: priorityColor,
                      surface: surface,
                      border: border,
                      foreground: foreground,
                      muted: muted,
                    ),
                  );
                }),

              const SizedBox(height: 30),

              // OVERVIEW
              _SectionTitle(
                title: 'Overview',
                color: foreground,
              ),

              const SizedBox(height: 13),

              Row(
                children: [
                  Expanded(
                    child: _StatPanel(
                      label: 'Active tasks',
                      value: active,
                      color: amber,
                      background: const Color(0xFFFFF3E1),
                      surface: surface,
                      border: border,
                      foreground: foreground,
                      muted: muted,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatPanel(
                      label: 'Completed',
                      value: completed,
                      color: green,
                      background: const Color(0xFFE5F6EA),
                      surface: surface,
                      border: border,
                      foreground: foreground,
                      muted: muted,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // WORKSPACE
              _SectionTitle(
                title: 'Workspace',
                color: foreground,
              ),

              const SizedBox(height: 13),

              _WorkspacePanel(
                onTap: () => _openWorkspace(context),
                surface: surface,
                border: border,
                foreground: foreground,
                muted: muted,
                isDark: isDark,
              ),
            ],
          ),
        );
      },
    );
  }

  static void _openWorkspace(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const WorkspacePage(),
      ),
    );
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

// SECTION TITLE

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.color,
    this.trailing,
    this.muted,
  });

  final String title;
  final String? trailing;
  final Color color;
  final Color? muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: color,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: muted ?? DashboardPage.blue,
            ),
          ),
      ],
    );
  }
}

// ICON BOX

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 43,
      height: 43,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

// PROGRESS PANEL

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({
    required this.progress,
    required this.completed,
    required this.total,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
    required this.isDark,
  });

  final double progress;
  final int completed;
  final int total;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.5,
                  color: DashboardPage.blue,
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  '$completed of $total tasks',
                  style: TextStyle(
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark
                  ? const Color(0xFF343B46)
                  : const Color(0xFFE8EDF5),
              color: DashboardPage.blue,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 14,
                color: DashboardPage.green,
              ),
              const SizedBox(width: 6),
              Text(
                total == 0
                    ? 'No tasks created yet.'
                    : '$completed completed · $total total tasks',
                style: TextStyle(
                  fontSize: 11,
                  color: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// SHORTCUT

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
    required this.foreground,
    required this.border,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 15,
            horizontal: 5,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? background.withValues(alpha: 0.10)
                : background,
            border: Border.all(
              color: isDark
                  ? color.withValues(alpha: 0.25)
                  : background,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 23, color: color),
              const SizedBox(height: 9),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// TASK ROW

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.title,
    required this.category,
    required this.priority,
    required this.priorityColor,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
  });

  final String title;
  final String category;
  final String priority;
  final Color priorityColor;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 37,
            decoration: BoxDecoration(
              color: priorityColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  category,
                  style: TextStyle(
                    fontSize: 11,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: priorityColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              priority,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: priorityColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// STAT PANEL

class _StatPanel extends StatelessWidget {
  const _StatPanel({
    required this.label,
    required this.value,
    required this.color,
    required this.background,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
    required this.isDark,
  });

  final String label;
  final int value;
  final Color color;
  final Color background;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isDark
                  ? background.withValues(alpha: 0.13)
                  : background,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              label == 'Completed'
                  ? Icons.check_circle_outline
                  : Icons.pending_actions_outlined,
              color: color,
              size: 19,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: foreground,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}

// EMPTY TASKS

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks({
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
  });

  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 27,
        horizontal: 18,
      ),
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 28,
            color: DashboardPage.teal,
          ),
          const SizedBox(height: 11),
          Text(
            'No tasks for today',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Your schedule is clear.',
            style: TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}

// WORKSPACE PANEL

class _WorkspacePanel extends StatelessWidget {
  const _WorkspacePanel({
    required this.onTap,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
    required this.isDark,
  });

  final VoidCallback onTap;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: surface,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF8B5CF6).withValues(alpha: 0.15)
                      : const Color(0xFFF0EAFE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.folder_shared_outlined,
                  size: 22,
                  color: DashboardPage.violet,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shared workspace',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage your team and shared files.',
                      style: TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
