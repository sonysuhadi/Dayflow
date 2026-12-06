import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/theme/dayflow_theme.dart';
import '../../../core/widgets/dayflow_widgets.dart';
import '../../tasks/data/task_service.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final TaskService _taskService = TaskService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _tasksStream =
      _taskService.watchTasks();

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  static const Color primary = Color(0xFF2563EB);

  Color get _backgroundColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF0F172A)
      : const Color(0xFFF8FAFC);

  Color get _cardColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1E293B)
      : Colors.white;

  Color get _textColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFF1F5F9)
      : const Color(0xFF0F172A);

  Color get _secondaryColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF94A3B8)
      : const Color(0xFF64748B);

  Color get _borderColor => Theme.of(context).brightness == Brightness.dark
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

  Future<void> _addSchedule() async {
    String title = '';
    String type = 'Task';
    TimeOfDay? time;

    const typeOptions = <(String, String, IconData)>[
      ('Tugas', 'Task', Icons.task_alt_rounded),
      ('Meeting', 'Meeting', Icons.groups_rounded),
      ('Acara', 'Event', Icons.celebration_rounded),
      ('Pribadi', 'Personal', Icons.person_rounded),
    ];

    Color typeColor(String value) {
      switch (value) {
        case 'Meeting':
          return const Color(0xFF6366F1);
        case 'Event':
          return const Color(0xFFEC4899);
        case 'Personal':
          return const Color(0xFF0EA5E9);
        default:
          return primary;
      }
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final canSubmit = title.trim().isNotEmpty;
            final timeLabel = time == null
                ? 'Pilih waktu (opsional)'
                : '${time!.hour.toString().padLeft(2, '0')}:'
                    '${time!.minute.toString().padLeft(2, '0')}';

            return Container(
              decoration: const BoxDecoration(
                color: DayFlowColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: DayFlowColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: DayFlowGradients.soft,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color:
                                  DayFlowColors.primary.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Icon(
                            Icons.event_available_rounded,
                            color: DayFlowColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 13),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tambah jadwal',
                                style: TextStyle(
                                  fontSize: 19,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: DayFlowColors.ink,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Tugas, meeting, atau acara di tanggal ini.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: DayFlowColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Navigator.pop(sheetContext),
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: DayFlowColors.surfaceMuted,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: DayFlowColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: DayFlowColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 15,
                            color: DayFlowColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(_selectedDay),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: DayFlowColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'JENIS JADWAL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: DayFlowColors.muted,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: typeOptions.map((option) {
                        final selected = type == option.$2;
                        final color = typeColor(option.$2);

                        return InkWell(
                          onTap: () => setSheetState(() => type = option.$2),
                          borderRadius: BorderRadius.circular(99),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? color.withValues(alpha: 0.12)
                                  : DayFlowColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: selected
                                    ? color.withValues(alpha: 0.55)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  option.$3,
                                  size: 15,
                                  color: selected ? color : DayFlowColors.muted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  option.$1,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        selected ? color : DayFlowColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'NAMA JADWAL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: DayFlowColors.muted,
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      onChanged: (value) => setSheetState(() => title = value),
                      style: const TextStyle(
                        fontSize: 14,
                        color: DayFlowColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Contoh: Meeting desain mingguan',
                        hintStyle: const TextStyle(
                          color: DayFlowColors.muted,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.edit_calendar_rounded,
                          color: DayFlowColors.muted,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: DayFlowColors.surfaceMuted,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: DayFlowColors.primary,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'WAKTU',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: DayFlowColors.muted,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: sheetContext,
                                initialTime:
                                    time ?? const TimeOfDay(hour: 9, minute: 0),
                              );

                              if (picked != null && sheetContext.mounted) {
                                setSheetState(() => time = picked);
                              }
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: DayFlowColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    color: DayFlowColors.muted,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      timeLabel,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: time == null
                                            ? DayFlowColors.muted
                                            : DayFlowColors.ink,
                                        fontWeight: time == null
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (time != null) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => setSheetState(() => time = null),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 46,
                              height: 52,
                              decoration: BoxDecoration(
                                color: DayFlowColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: DayFlowColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: DayFlowColors.muted,
                              side: const BorderSide(
                                color: DayFlowColors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                            ),
                            child: const Text(
                              'Batal',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DayFlowGradientButton(
                            label: 'Simpan jadwal',
                            icon: Icons.check_rounded,
                            height: 52,
                            onPressed: canSubmit
                                ? () => Navigator.pop(sheetContext, true)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != true || !mounted) return;

    final due = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
    );

    try {
      await _taskService.addTask(
        title: title,
        category: type,
        priority: 'Medium',
        dueDate: due,
      );

      if (!mounted) return;

      _showMessage('Jadwal berhasil ditambahkan');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menambahkan jadwal: $e',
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
          stream: _tasksStream,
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

            final selectedTasks = groupedTasks[_dateOnly(_selectedDay)] ?? [];

            final totalTasks = snapshot.data!.docs.length;

            final completedTasks = snapshot.data!.docs
                .where(
                  (document) => document.data()['isCompleted'] == true,
                )
                .length;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 130),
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
    return DayFlowPageHeader(
      title: 'Kalender',
      subtitle: 'Atur tugas, meeting, dan acara kamu.',
      trailing: IconButton(
        onPressed: _goToToday,
        tooltip: 'Kembali ke hari ini',
        style: IconButton.styleFrom(
          backgroundColor: _cardColor,
          side: BorderSide(color: _borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(
          Icons.today_rounded,
          color: DayFlowColors.primary,
        ),
      ),
    );
  }

  Widget _buildOverviewCard(
    int totalTasks,
    int completedTasks,
  ) {
    final pendingTasks = totalTasks - completedTasks;
    final progress = totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: DayFlowGradients.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: DayFlowShadows.primary,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -46,
            top: -60,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            left: -50,
            bottom: -70,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: DayFlowColors.lavender.withValues(alpha: 0.22),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Ringkasan Jadwal',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(
                          DayFlowRadii.pill,
                        ),
                      ),
                      child: Text(
                        '$completedTasks/$totalTasks done',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '$totalTasks',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Total jadwal kamu',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                DayFlowProgressBar(
                  value: progress,
                  height: 8,
                  gradient: const LinearGradient(
                    colors: [
                      Colors.white,
                      Color(0xFFE9D5FF),
                      Color(0xFFC4B5FD),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  trackColor: Colors.white.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 16),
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
                      color: Colors.white.withValues(alpha: 0.22),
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
          color: Colors.white.withValues(alpha: 0.85),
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
                'Daftar Jadwal',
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
            '$taskCount jadwal',
            style: const TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: _addSchedule,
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

    final dueTimestamp = task['dueDate'];
    final dueDate = dueTimestamp is Timestamp ? dueTimestamp.toDate() : null;
    final hasTime =
        dueDate != null && (dueDate.hour != 0 || dueDate.minute != 0);
    final timeLabel = hasTime
        ? '${dueDate.hour.toString().padLeft(2, '0')}:'
            '${dueDate.minute.toString().padLeft(2, '0')}'
        : null;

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
                    decoration: completed ? TextDecoration.lineThrough : null,
                    decorationColor: _secondaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    _taskTag(
                      _categoryLabel(category),
                      _categoryColor(category),
                    ),
                    if (timeLabel != null)
                      _taskTag(
                        timeLabel,
                        const Color(0xFF0EA5E9),
                      )
                    else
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
            completed ? Icons.check_rounded : Icons.arrow_forward_ios_rounded,
            size: 15,
            color: _secondaryColor,
          ),
        ],
      ),
    );
  }

  String _categoryLabel(String value) {
    switch (value) {
      case 'Task':
        return 'Tugas';
      case 'Event':
        return 'Acara';
      case 'Personal':
        return 'Pribadi';
      case 'Academic':
        return 'Akademik';
      case 'Work':
        return 'Kerja';
      case 'Other':
        return 'Lainnya';
      default:
        return value;
    }
  }

  Color _categoryColor(String value) {
    switch (value) {
      case 'Meeting':
        return const Color(0xFF6366F1);
      case 'Event':
        return const Color(0xFFEC4899);
      case 'Personal':
        return const Color(0xFF0EA5E9);
      case 'Academic':
        return const Color(0xFF16A34A);
      default:
        return primary;
    }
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
            'Belum ada jadwal',
            style: TextStyle(
              color: _textColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Tidak ada jadwal pada tanggal ini.\n'
            'Tambahkan tugas, meeting, atau acara baru.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryColor,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _addSchedule,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah Jadwal'),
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
