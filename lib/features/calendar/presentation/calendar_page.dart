
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../tasks/data/task_service.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final TaskService _taskService = TaskService();

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  static const Color primary = Color(0xFF2563EB);

  Color get _backgroundColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0F172A)
          : const Color(0xFFF8FAFC);

  Color get _cardColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1E293B)
          : Colors.white;

  Color get _textColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF0F172A);

  Color get _secondaryColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF94A3B8)
          : const Color(0xFF64748B);

  Color get _borderColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF334155)
          : const Color(0xFFE2E8F0);

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Map<DateTime, List<Map<String, dynamic>>> _groupTasks(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final Map<DateTime, List<Map<String, dynamic>>> grouped = {};

    for (final document in documents) {
      final data = document.data();
      final dueDate = data['dueDate'];

      if (dueDate is! Timestamp) continue;

      final date = _dateOnly(dueDate.toDate());

      grouped.putIfAbsent(date, () => []);
      grouped[date]!.add({
        ...data,
        'id': document.id,
      });
    }

    return grouped;
  }

  String _monthName(int month) {
    const months = [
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

    return months[month - 1];
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthName(date.month)} ${date.year}';
  }

  Future<void> _addTask() async {
    final controller = TextEditingController();

    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Tambah Tugas',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: _textColor),
            decoration: InputDecoration(
              hintText: 'Masukkan nama tugas',
              hintStyle: TextStyle(color: _secondaryColor),
              filled: true,
              fillColor: _backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary),
              ),
            ),
            onSubmitted: (value) {
              Navigator.pop(dialogContext, value.trim());
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Batal',
                style: TextStyle(color: _secondaryColor),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (title == null || title.trim().isEmpty) return;

    try {
      await _taskService.addTask(
        title: title,
        category: 'Personal',
        priority: 'Medium',
        dueDate: _selectedDay,
      );

      if (!mounted) return;

      _showMessage('Tugas berhasil ditambahkan');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menambahkan tugas: $e',
        isError: true,
      );
    }
  }

  Future<void> _toggleTask(
    String taskId,
    bool completed,
  ) async {
    try {
      await _taskService.setCompleted(taskId, !completed);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal mengubah status tugas: $e',
        isError: true,
      );
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  void _goToToday() {
    setState(() {
      _focusedDay = DateTime.now();
      _selectedDay = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _taskService.watchTasks(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat kalender:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _secondaryColor),
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: primary),
              );
            }

            final groupedTasks = _groupTasks(snapshot.data!.docs);

            final selectedTasks =
                groupedTasks[_dateOnly(_selectedDay)] ?? [];

            final totalTasks = snapshot.data!.docs.length;

            final completedTasks = snapshot.data!.docs.where(
              (document) => document.data()['isCompleted'] == true,
            ).length;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildHeader(),
                      const SizedBox(height: 24),
                      _buildOverviewCard(
                        totalTasks,
                        completedTasks,
                      ),
                      const SizedBox(height: 24),
                      _buildCalendarCard(groupedTasks),
                      const SizedBox(height: 26),
                      _buildTaskHeader(selectedTasks.length),
                      const SizedBox(height: 15),
                      if (selectedTasks.isEmpty)
                        _buildEmptyState()
                      else
                        ...selectedTasks.map(_buildTaskCard),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Calendar',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Atur dan pantau jadwal tugas kamu.',
                style: TextStyle(
                  fontSize: 13,
                  color: _secondaryColor,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _goToToday,
          tooltip: 'Kembali ke hari ini',
          style: IconButton.styleFrom(
            backgroundColor: _cardColor,
            side: BorderSide(color: _borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(
            Icons.today_rounded,
            color: primary,
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCard(
    int totalTasks,
    int completedTasks,
  ) {
    final pendingTasks = totalTasks - completedTasks;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF2563EB),
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: Colors.white,
                size: 22,
              ),
              const SizedBox(width: 9),
              Text(
                'Task Overview',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$totalTasks',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Total tugas kamu',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _overviewItem(
                  Icons.check_circle_rounded,
                  '$completedTasks',
                  'Selesai',
                ),
              ),
              Container(
                width: 1,
                height: 35,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              Expanded(
                child: _overviewItem(
                  Icons.pending_actions_rounded,
                  '$pendingTasks',
                  'Belum selesai',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewItem(
    IconData icon,
    String value,
    String label,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white.withValues(alpha: 0.9),
          size: 22,
        ),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarCard(
    Map<DateTime, List<Map<String, dynamic>>> groupedTasks,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 15, 12, 12),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: TableCalendar<Map<String, dynamic>>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2035, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) {
          return isSameDay(_selectedDay, day);
        },
        eventLoader: (day) {
          return groupedTasks[_dateOnly(day)] ?? [];
        },
        calendarFormat: CalendarFormat.month,
        startingDayOfWeek: StartingDayOfWeek.monday,
        availableGestures: AvailableGestures.horizontalSwipe,
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          leftChevronIcon: Icon(
            Icons.chevron_left_rounded,
            color: _textColor,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right_rounded,
            color: _textColor,
          ),
          titleTextStyle: TextStyle(
            color: _textColor,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          headerPadding: const EdgeInsets.only(
            bottom: 18,
            top: 5,
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: _secondaryColor,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
          weekendStyle: TextStyle(
            color: _secondaryColor,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          cellMargin: const EdgeInsets.all(4),
          defaultTextStyle: TextStyle(
            color: _textColor,
            fontWeight: FontWeight.w500,
          ),
          weekendTextStyle: TextStyle(
            color: _secondaryColor,
          ),
          todayDecoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          todayTextStyle: const TextStyle(
            color: primary,
            fontWeight: FontWeight.w800,
          ),
          selectedDecoration: const BoxDecoration(
            color: primary,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          markerDecoration: const BoxDecoration(
            color: Color(0xFFF59E0B),
            shape: BoxShape.circle,
          ),
          markersMaxCount: 3,
          markerSize: 5,
          markerMargin: const EdgeInsets.symmetric(horizontal: 1),
        ),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
      ),
    );
  }

  Widget _buildTaskHeader(int taskCount) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daftar Tugas',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _formatDate(_selectedDay),
                style: TextStyle(
                  color: _secondaryColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$taskCount tugas',
            style: const TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: _addTask,
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Tambah'),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    final completed = task['isCompleted'] == true;
    final title = task['title']?.toString() ?? 'Tanpa judul';
    final category = task['category']?.toString() ?? 'Personal';
    final priority = task['priority']?.toString() ?? 'Medium';

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              _toggleTask(task['id'].toString(), completed);
            },
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                completed
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: completed ? Colors.green : primary,
                size: 25,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: _secondaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    _taskTag(
                      category,
                      const Color(0xFF2563EB),
                    ),
                    _taskTag(
                      priority,
                      priority.toLowerCase() == 'high'
                          ? const Color(0xFFEF4444)
                          : priority.toLowerCase() == 'low'
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFF59E0B),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            completed
                ? Icons.check_rounded
                : Icons.arrow_forward_ios_rounded,
            size: 15,
            color: _secondaryColor,
          ),
        ],
      ),
    );
  }

  Widget _taskTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_available_rounded,
              size: 32,
              color: primary,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            'Belum ada tugas',
            style: TextStyle(
              color: _textColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Tidak ada tugas pada tanggal ini.\nTambahkan tugas baru untuk mengatur jadwalmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryColor,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _addTask,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah Tugas'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primary,
              side: const BorderSide(color: primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
