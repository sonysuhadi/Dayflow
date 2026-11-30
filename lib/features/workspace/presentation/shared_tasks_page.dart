
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/shared_task_service.dart';

class SharedTasksPage extends StatefulWidget {
  final String workspaceId;
  final String workspaceName;

  const SharedTasksPage({
    super.key,
    required this.workspaceId,
    required this.workspaceName,
  });

  @override
  State<SharedTasksPage> createState() => _SharedTasksPageState();
}

class _SharedTasksPageState extends State<SharedTasksPage> {
  final SharedTaskService _service = SharedTaskService();

  static const Color primary = Color(0xFF4F46E5);

  String _filter = 'all';

  Future<void> _showCreateDialog() async {
    try {
      final members = await _service.getMembers(
        widget.workspaceId,
      );

      if (!mounted) return;

      final titleController = TextEditingController();
      final descriptionController = TextEditingController();

      String priority = 'medium';
      String? assigneeId;
      String? assigneeName;
      DateTime? dueDate;
      bool loading = false;

      try {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return StatefulBuilder(
              builder: (context, setDialogState) {
                return AlertDialog(
                  title: const Text('Buat Shared Task'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Nama tugas',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Deskripsi',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: priority,
                          decoration: const InputDecoration(
                            labelText: 'Prioritas',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'low',
                              child: Text('Low'),
                            ),
                            DropdownMenuItem(
                              value: 'medium',
                              child: Text('Medium'),
                            ),
                            DropdownMenuItem(
                              value: 'high',
                              child: Text('High'),
                            ),
                          ],
                          onChanged: loading
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setDialogState(
                                      () => priority = value,
                                    );
                                  }
                                },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String?>(
                          initialValue: assigneeId,
                          decoration: const InputDecoration(
                            labelText: 'Penanggung jawab',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Belum ditentukan'),
                            ),
                            ...members.map((member) {
                              return DropdownMenuItem<String?>(
                                value: member['uid'] as String,
                                child: Text(
                                  (member['name'] ??
                                          member['email'] ??
                                          'Anggota')
                                      .toString(),
                                ),
                              );
                            }),
                          ],
                          onChanged: loading
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    assigneeId = value;

                                    final selected = members.where(
                                      (member) =>
                                          member['uid'] == value,
                                    );

                                    assigneeName = selected.isEmpty
                                        ? null
                                        : (selected.first['name'] ??
                                                selected.first['email'] ??
                                                'Anggota')
                                            .toString();
                                  });
                                },
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: loading
                              ? null
                              : () async {
                                  final picked = await showDatePicker(
                                    context: dialogContext,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime(2100),
                                    initialDate: DateTime.now(),
                                  );

                                  if (picked != null &&
                                      dialogContext.mounted) {
                                    setDialogState(
                                      () => dueDate = picked,
                                    );
                                  }
                                },
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            dueDate == null
                                ? 'Pilih tenggat'
                                : '${dueDate!.day}/${dueDate!.month}/${dueDate!.year}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: loading
                          ? null
                          : () => Navigator.pop(dialogContext),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: loading
                          ? null
                          : () async {
                              final title =
                                  titleController.text.trim();

                              if (title.isEmpty) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Nama tugas wajib diisi.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setDialogState(() => loading = true);

                              try {
                                await _service.createTask(
                                  workspaceId: widget.workspaceId,
                                  title: title,
                                  description:
                                      descriptionController.text.trim(),
                                  priority: priority,
                                  assigneeId: assigneeId,
                                  assigneeName: assigneeName,
                                  dueDate: dueDate,
                                );

                                if (!dialogContext.mounted) return;

                                Navigator.pop(dialogContext);

                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Shared Task berhasil dibuat.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!dialogContext.mounted) return;

                                setDialogState(
                                  () => loading = false,
                                );

                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Gagal membuat tugas: $e',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Simpan'),
                    ),
                  ],
                );
              },
            );
          },
        );
      } finally {
        titleController.dispose();
        descriptionController.dispose();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka form tugas: $e'),
        ),
      );
    }
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  Future<void> _changeStatus(
    String taskId,
    String status,
  ) async {
    try {
      await _service.updateStatus(
        workspaceId: widget.workspaceId,
        taskId: taskId,
        status: status,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status: $e'),
        ),
      );
    }
  }

  Future<void> _deleteTask(String taskId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus tugas?'),
          content: const Text(
            'Tugas ini akan dihapus dari Workspace.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    try {
      await _service.deleteTask(
        workspaceId: widget.workspaceId,
        taskId: taskId,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus tugas: $e'),
        ),
      );
    }
  }

  Widget _filterChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) {
          setState(() => _filter = value);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Shared Tasks'),
            Text(
              widget.workspaceName,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dayflow_shared_tasks_add_fab',
        onPressed: _showCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tugas'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('all', 'Semua'),
                  _filterChip('todo', 'To Do'),
                  _filterChip('inProgress', 'In Progress'),
                  _filterChip('completed', 'Completed'),
                ],
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.getTasks(widget.workspaceId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Terjadi kesalahan: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final tasks = snapshot.data?.docs.where((doc) {
                      if (_filter == 'all') return true;

                      return doc.data()['status'] == _filter;
                    }).toList() ??
                    [];

                if (tasks.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.task_alt,
                          size: 56,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada tugas di Workspace ini',
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    90,
                  ),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final doc = tasks[index];
                    final data = doc.data();

                    final status =
                        (data['status'] ?? 'todo').toString();

                    final priority =
                        (data['priority'] ?? 'medium').toString();

                    final dueDate = data['dueDate'] as Timestamp?;

                    final createdBy =
                        data['createdBy'] == currentUid;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (data['title'] ?? 'Tanpa judul')
                                        .toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                if (createdBy)
                                  IconButton(
                                    tooltip: 'Hapus tugas',
                                    onPressed: () {
                                      _deleteTask(doc.id);
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                  ),
                              ],
                            ),

                            if ((data['description'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                data['description'].toString(),
                              ),
                            ],

                            const SizedBox(height: 12),

                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Chip(
                                  label: Text(
                                    priority.toUpperCase(),
                                  ),
                                  labelStyle: TextStyle(
                                    color: _priorityColor(priority),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  visualDensity:
                                      VisualDensity.compact,
                                ),
                                Chip(
                                  label: Text(
                                    'PIC: ${data['assigneeName'] ?? 'Belum ditentukan'}',
                                  ),
                                  visualDensity:
                                      VisualDensity.compact,
                                ),
                                if (dueDate != null)
                                  Chip(
                                    avatar: const Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                    ),
                                    label: Text(
                                      '${dueDate.toDate().day}/${dueDate.toDate().month}/${dueDate.toDate().year}',
                                    ),
                                    visualDensity:
                                        VisualDensity.compact,
                                  ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            DropdownButtonFormField<String>(
                              initialValue: status,
                              decoration: const InputDecoration(
                                labelText: 'Status tugas',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'todo',
                                  child: Text('To Do'),
                                ),
                                DropdownMenuItem(
                                  value: 'inProgress',
                                  child: Text('In Progress'),
                                ),
                                DropdownMenuItem(
                                  value: 'completed',
                                  child: Text('Completed'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  _changeStatus(doc.id, value);
                                }
                              },
                            ),

                            const SizedBox(height: 4),

                            Text(
                              createdBy
                                  ? 'Dibuat oleh: Kamu'
                                  : 'Dibuat oleh: Anggota Workspace',
                              style:
                                  Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
