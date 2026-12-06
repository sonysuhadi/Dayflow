import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/dayflow_theme.dart';
import '../../../core/widgets/dayflow_widgets.dart';
import '../data/task_service.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final TaskService _service = TaskService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _tasksStream =
      _service.watchTasks();

  String _filter = 'All';

  static const Color blue = Color(0xFF2563EB);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFEF4444);
  static const Color orange = Color(0xFFF59E0B);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _cardColor => _isDark ? const Color(0xFF1E293B) : Colors.white;

  Color get _borderColor =>
      _isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE8EDF4);

  // ============================================================
  // CREATE / EDIT TASK BOTTOM SHEET
  // ============================================================

  Future<void> _showTaskDialog({
    String? id,
    Map<String, dynamic>? existing,
  }) async {
    final titleController = TextEditingController(
      text: existing?['title'] as String? ?? '',
    );

    final descriptionController = TextEditingController(
      text: existing?['description'] as String? ?? '',
    );

    String category = existing?['category'] as String? ?? 'Personal';

    String priority = existing?['priority'] as String? ?? 'Medium';

    DateTime? dueDate = (existing?['dueDate'] as Timestamp?)?.toDate();

    final isEditing = id != null;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final dark = _isDark;

            final surface = dark ? const Color(0xFF172033) : Colors.white;

            final fieldColor =
                dark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.90,
              ),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),

                  // Drag handle
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: dark ? Colors.white24 : const Color(0xFFD5DCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      22,
                      16,
                      18,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF3B82F6),
                                Color(0xFF2563EB),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.add_task_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Edit tugas' : 'Buat tugas baru',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isEditing
                                    ? 'Perbarui detail tugasmu'
                                    : 'Tambahkan sesuatu untuk harimu',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext, false),
                          style: IconButton.styleFrom(
                            backgroundColor: fieldColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: _borderColor,
                  ),

                  // Form content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        22,
                        22,
                        22,
                        22 +
                            MediaQuery.of(context).viewInsets.bottom +
                            MediaQuery.of(context).padding.bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SheetSectionLabel(
                            title: 'Nama tugas',
                            subtitle: 'Apa yang ingin kamu selesaikan?',
                          ),
                          const SizedBox(height: 10),

                          TextField(
                            controller: titleController,
                            autofocus: !isEditing,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _inputDecoration(
                              'mis. Menyelesaikan tugas proyek',
                              Icons.edit_note_rounded,
                            ),
                          ),

                          const SizedBox(height: 22),

                          const _SheetSectionLabel(
                            title: 'Deskripsi',
                            subtitle: 'Tambahkan detail (opsional)',
                          ),
                          const SizedBox(height: 10),

                          TextField(
                            controller: descriptionController,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(fontSize: 13),
                            decoration: _inputDecoration(
                              'Tulis deskripsi singkat...',
                              Icons.notes_rounded,
                            ),
                          ),

                          const SizedBox(height: 24),

                          const _SheetSectionLabel(
                            title: 'Kategori',
                            subtitle: 'Kelompokkan tugasmu',
                          ),
                          const SizedBox(height: 12),

                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: [
                              _TaskChoiceChip(
                                label: 'Pribadi',
                                icon: Icons.person_outline_rounded,
                                selected: category == 'Personal',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Personal';
                                  });
                                },
                              ),
                              _TaskChoiceChip(
                                label: 'Akademik',
                                icon: Icons.school_outlined,
                                selected: category == 'Academic',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Academic';
                                  });
                                },
                              ),
                              _TaskChoiceChip(
                                label: 'Kerja',
                                icon: Icons.work_outline_rounded,
                                selected: category == 'Work',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Work';
                                  });
                                },
                              ),
                              _TaskChoiceChip(
                                label: 'Rapat',
                                icon: Icons.groups_outlined,
                                selected: category == 'Meeting',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Meeting';
                                  });
                                },
                              ),
                              _TaskChoiceChip(
                                label: 'Acara',
                                icon: Icons.celebration_outlined,
                                selected: category == 'Event',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Event';
                                  });
                                },
                              ),
                              _TaskChoiceChip(
                                label: 'Lainnya',
                                icon: Icons.grid_view_rounded,
                                selected: category == 'Other',
                                onTap: () {
                                  setSheetState(() {
                                    category = 'Other';
                                  });
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          const _SheetSectionLabel(
                            title: 'Prioritas',
                            subtitle: 'Seberapa penting tugas ini?',
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: _PriorityChoice(
                                  label: 'Rendah',
                                  color: green,
                                  selected: priority == 'Low',
                                  onTap: () {
                                    setSheetState(() {
                                      priority = 'Low';
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _PriorityChoice(
                                  label: 'Sedang',
                                  color: orange,
                                  selected: priority == 'Medium',
                                  onTap: () {
                                    setSheetState(() {
                                      priority = 'Medium';
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _PriorityChoice(
                                  label: 'Tinggi',
                                  color: red,
                                  selected: priority == 'High',
                                  onTap: () {
                                    setSheetState(() {
                                      priority = 'High';
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          Row(
                            children: [
                              const Expanded(
                                child: _SheetSectionLabel(
                                  title: 'Tenggat',
                                  subtitle: 'Kapan ini harus diselesaikan?',
                                ),
                              ),
                              if (dueDate != null)
                                TextButton(
                                  onPressed: () {
                                    setSheetState(() => dueDate = null);
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: red,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Hapus'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: fieldColor,
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: _borderColor,
                              ),
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: () async {
                                    final now = DateTime.now();
                                    final initialDate = dueDate ??
                                        DateTime(
                                          now.year,
                                          now.month,
                                          now.day,
                                          9,
                                        );

                                    final pickedDate = await showDatePicker(
                                      context: sheetContext,
                                      initialDate: initialDate,
                                      firstDate: DateTime(now.year - 5),
                                      lastDate: DateTime(2100),
                                    );

                                    if (pickedDate == null ||
                                        !sheetContext.mounted) {
                                      return;
                                    }

                                    final initialTime = dueDate != null
                                        ? TimeOfDay.fromDateTime(dueDate!)
                                        : const TimeOfDay(hour: 9, minute: 0);

                                    final pickedTime = await showTimePicker(
                                      context: sheetContext,
                                      initialTime: initialTime,
                                    );

                                    if (!sheetContext.mounted) return;

                                    setSheetState(() {
                                      dueDate = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        pickedTime?.hour ?? initialTime.hour,
                                        pickedTime?.minute ??
                                            initialTime.minute,
                                      );
                                    });
                                  },
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(13),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: blue.withValues(alpha: 0.11),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.calendar_month_rounded,
                                            color: blue,
                                            size: 21,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Tanggal',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.4,
                                                  color: AppTheme.muted,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                dueDate == null
                                                    ? 'Pilih tanggal'
                                                    : _formatDeadlineDate(
                                                        dueDate!,
                                                      ),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: dueDate == null
                                                      ? AppTheme.muted
                                                      : null,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: AppTheme.muted,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  color: _borderColor.withValues(alpha: 0.7),
                                ),
                                InkWell(
                                  onTap: dueDate == null
                                      ? null
                                      : () async {
                                          final current = dueDate!;

                                          final picked = await showTimePicker(
                                            context: sheetContext,
                                            initialTime: TimeOfDay.fromDateTime(
                                              current,
                                            ),
                                          );

                                          if (picked == null ||
                                              !sheetContext.mounted) {
                                            return;
                                          }

                                          setSheetState(() {
                                            dueDate = DateTime(
                                              current.year,
                                              current.month,
                                              current.day,
                                              picked.hour,
                                              picked.minute,
                                            );
                                          });
                                        },
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(13),
                                  ),
                                  child: Opacity(
                                    opacity: dueDate == null ? 0.55 : 1,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF8B5CF6)
                                                  .withValues(alpha: 0.11),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.schedule_rounded,
                                              color: Color(0xFF8B5CF6),
                                              size: 21,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'Jam',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.4,
                                                    color: AppTheme.muted,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  dueDate == null
                                                      ? 'Pilih tanggal dulu'
                                                      : _formatTaskTime(
                                                          dueDate!),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: dueDate == null
                                                        ? AppTheme.muted
                                                        : null,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            dueDate == null
                                                ? Icons.lock_clock_rounded
                                                : Icons.chevron_right_rounded,
                                            color: AppTheme.muted,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Submit button
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF3B82F6),
                                    Color(0xFF2563EB),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: blue.withValues(
                                      alpha: 0.23,
                                    ),
                                    blurRadius: 15,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  if (titleController.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Judul tugas wajib diisi.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  Navigator.pop(
                                    sheetContext,
                                    true,
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: Icon(
                                  isEditing
                                      ? Icons.save_rounded
                                      : Icons.add_rounded,
                                  size: 19,
                                ),
                                label: Text(
                                  isEditing ? 'Simpan perubahan' : 'Buat tugas',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result == true && titleController.text.trim().isNotEmpty) {
      try {
        if (id == null) {
          await _service.addTask(
            title: titleController.text.trim(),
            description: descriptionController.text.trim(),
            category: category,
            priority: priority,
            dueDate: dueDate,
          );
        } else {
          await _service.updateTask(id, {
            'title': titleController.text.trim(),
            'description': descriptionController.text.trim(),
            'category': category,
            'priority': priority,
            'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate!),
          });
        }
      } catch (e) {
        if (mounted) {
          _message('Gagal menyimpan tugas: $e');
        }
      }
    }

    titleController.dispose();
    descriptionController.dispose();
  }

  InputDecoration _inputDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 12,
        color: AppTheme.muted,
      ),
      prefixIcon: Icon(
        icon,
        size: 19,
        color: AppTheme.muted,
      ),
      filled: true,
      fillColor: _isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: blue,
          width: 1.5,
        ),
      ),
    );
  }

  // ============================================================
  // DELETE TASK
  // ============================================================

  Future<void> _deleteTask(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Hapus tugas?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Tugas ini akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _service.deleteTask(id);
    } catch (e) {
      if (mounted) {
        _message('Gagal menghapus: $e');
      }
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return red;
      case 'low':
        return green;
      default:
        return orange;
    }
  }

  // ============================================================
  // MAIN PAGE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: 62 + (bottomInset < 10 ? 10 : bottomInset),
        ),
        child: DayFlowFab(
          onPressed: () => _showTaskDialog(),
          icon: Icons.add_rounded,
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _tasksStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Tidak dapat memuat tugas.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          final completed = docs
              .where(
                (doc) => doc.data()['isCompleted'] == true,
              )
              .length;

          final active = docs.length - completed;

          final visible = docs.where((doc) {
            final done = doc.data()['isCompleted'] == true;

            if (_filter == 'Active') return !done;
            if (_filter == 'Completed') return done;

            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 130),
            children: [
              const DayFlowPageHeader(
                title: 'Tugas Saya',
                subtitle: 'Tetap terorganisir dan selesaikan semua.',
              ),
              const SizedBox(height: 24),
              // Statistics
              Row(
                children: [
                  _StatCard(
                    label: 'Total tugas',
                    value: '${docs.length}',
                    icon: Icons.list_alt_rounded,
                    color: blue,
                    cardColor: _cardColor,
                    borderColor: _borderColor,
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    label: 'Selesai',
                    value: '$completed',
                    icon: Icons.check_circle_rounded,
                    color: green,
                    cardColor: _cardColor,
                    borderColor: _borderColor,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Progress
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: blue.withValues(
                    alpha: _isDark ? 0.15 : 0.07,
                  ),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: blue.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 39,
                      height: 39,
                      decoration: BoxDecoration(
                        color: blue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.pending_actions_rounded,
                        color: blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tugas sedang berjalan',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$active tasks remaining',
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${docs.isEmpty ? 0 : (completed / docs.length * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: blue,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              DayFlowProgressBar(
                value: docs.isEmpty ? 0 : completed / docs.length,
                height: 8,
                gradient: DayFlowGradients.button,
                trackColor: blue.withValues(alpha: 0.10),
              ),

              const SizedBox(height: 27),

              // Task list header
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Aktivitas kamu',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Text(
                    '${visible.length} tasks',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Filter
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    _FilterButton(
                      label: 'Semua',
                      count: docs.length,
                      selected: _filter == 'All',
                      onTap: () {
                        setState(() => _filter = 'All');
                      },
                    ),
                    _FilterButton(
                      label: 'Aktif',
                      count: active,
                      selected: _filter == 'Active',
                      onTap: () {
                        setState(() => _filter = 'Active');
                      },
                    ),
                    _FilterButton(
                      label: 'Selesai',
                      count: completed,
                      selected: _filter == 'Completed',
                      onTap: () {
                        setState(() => _filter = 'Completed');
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Tasks
              if (visible.isEmpty)
                _EmptyTasks(
                  filter: _filter,
                  onAdd: () => _showTaskDialog(),
                  cardColor: _cardColor,
                  borderColor: _borderColor,
                )
              else
                ...visible.map((doc) {
                  final task = doc.data();
                  final done = task['isCompleted'] == true;

                  final due = (task['dueDate'] as Timestamp?)?.toDate();

                  final priority = task['priority'] as String? ?? 'Medium';

                  return _TaskItem(
                    title: task['title'] as String? ?? 'Tanpa judul',
                    category: task['category'] as String? ?? 'Personal',
                    priority: priority,
                    priorityColor: _priorityColor(priority),
                    dueDate: due,
                    completed: done,
                    cardColor: _cardColor,
                    borderColor: _borderColor,
                    onToggle: (value) async {
                      try {
                        await _service.setCompleted(
                          doc.id,
                          value,
                        );
                      } catch (e) {
                        if (mounted) {
                          _message(
                            'Gagal memperbarui tugas: $e',
                          );
                        }
                      }
                    },
                    onTap: () => _showTaskDialog(
                      id: doc.id,
                      existing: task,
                    ),
                    onEdit: () => _showTaskDialog(
                      id: doc.id,
                      existing: task,
                    ),
                    onDelete: () => _deleteTask(doc.id),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// FORM HELPER WIDGETS
// ============================================================

class _SheetSectionLabel extends StatelessWidget {
  const _SheetSectionLabel({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.muted,
          ),
        ),
      ],
    );
  }
}

class _TaskChoiceChip extends StatelessWidget {
  const _TaskChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF2563EB).withValues(alpha: 0.10)
              : dark
                  ? const Color(0xFF0F172A)
                  : Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected
                ? const Color(0xFF2563EB)
                : const Color(0xFF64748B).withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? const Color(0xFF2563EB) : AppTheme.muted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFF2563EB)
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityChoice extends StatelessWidget {
  const _PriorityChoice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: color.withValues(
            alpha: selected ? 0.13 : 0.06,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.18),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STATISTIC CARD
// ============================================================

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.cardColor,
    required this.borderColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color cardColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: color,
                size: 21,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// FILTER BUTTON
// ============================================================

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: selected ? DayFlowGradients.button : null,
            color: selected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white70 : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TASK ITEM
// ============================================================

class _TaskItem extends StatelessWidget {
  const _TaskItem({
    required this.title,
    required this.category,
    required this.priority,
    required this.priorityColor,
    required this.dueDate,
    required this.completed,
    required this.cardColor,
    required this.borderColor,
    required this.onToggle,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final String category;
  final String priority;
  final Color priorityColor;
  final DateTime? dueDate;
  final bool completed;
  final Color cardColor;
  final Color borderColor;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String get _categoryLabel {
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

  String get _priorityLabel {
    switch (priority.toLowerCase()) {
      case 'high':
        return 'Tinggi';
      case 'low':
        return 'Rendah';
      default:
        return 'Sedang';
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hasTime =
        dueDate != null && (dueDate!.hour != 0 || dueDate!.minute != 0);
    final isOverdue = !completed &&
        dueDate != null &&
        (hasTime
            ? dueDate!.isBefore(now)
            : DateTime(
                dueDate!.year,
                dueDate!.month,
                dueDate!.day,
              ).isBefore(
                DateTime(
                  now.year,
                  now.month,
                  now.day,
                ),
              ));

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: DayFlowShadows.soft,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 14, 7, 14),
          child: Row(
            children: [
              DayFlowCheckbox(
                checked: completed,
                onChanged: onToggle,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        decoration:
                            completed ? TextDecoration.lineThrough : null,
                        color: completed
                            ? AppTheme.muted
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _categoryLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.muted,
                          ),
                        ),
                        Container(
                          width: 3,
                          height: 3,
                          decoration: const BoxDecoration(
                            color: AppTheme.muted,
                            shape: BoxShape.circle,
                          ),
                        ),
                        _Tag(
                          label: _priorityLabel,
                          color: priorityColor,
                        ),
                      ],
                    ),
                    if (dueDate != null) ...[
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 12,
                            color: isOverdue
                                ? const Color(0xFFEF4444)
                                : AppTheme.muted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${_formatDeadlineDate(dueDate!)}'
                            '${hasTime ? ' · ${_formatTaskTime(dueDate!)}' : ''}'
                            '${isOverdue ? ' · Terlambat' : ''}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isOverdue
                                  ? const Color(0xFFEF4444)
                                  : AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi tugas',
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppTheme.muted,
                ),
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('Edit tugas'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFEF4444),
                          size: 19,
                        ),
                        SizedBox(width: 10),
                        Text('Hapus tugas'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PRIORITY TAG
// ============================================================

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY TASK STATE
// ============================================================

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks({
    required this.filter,
    required this.onAdd,
    required this.cardColor,
    required this.borderColor,
  });

  final String filter;
  final VoidCallback onAdd;
  final Color cardColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final title = filter == 'Completed'
        ? 'Belum ada tugas yang selesai'
        : filter == 'Active'
            ? 'Semua tugas selesai!'
            : 'Daftar tugas kamu kosong';

    final subtitle = filter == 'Completed'
        ? 'Tugas yang selesai akan muncul di sini.'
        : filter == 'Active'
            ? 'Kamu tidak punya tugas tersisa.'
            : 'Mulai atur harimu dengan membuat tugas.';

    return Container(
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              color: Color(0xFF2563EB),
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.muted,
              fontSize: 12,
            ),
          ),
          if (filter != 'Completed') ...[
            const SizedBox(height: 17),
            DayFlowGradientButton(
              label: 'Buat tugas',
              icon: Icons.add_rounded,
              height: 44,
              expand: false,
              onPressed: onAdd,
            ),
          ],
        ],
      ),
    );
  }
}

const List<String> _deadlineMonths = [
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

String _formatDeadlineDate(DateTime date) {
  return '${date.day} ${_deadlineMonths[date.month - 1]} ${date.year}';
}

String _formatTaskTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
