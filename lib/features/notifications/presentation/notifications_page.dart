import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/dayflow_theme.dart';
import '../data/notification_service.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final NotificationService _service = NotificationService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      _service.watchNotifications();

  bool _unreadOnly = false;
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];

        final unreadCount =
            docs.where((doc) => doc.data()['read'] != true).length;

        final filteredDocs = _unreadOnly
            ? docs.where((doc) => doc.data()['read'] != true).toList()
            : docs;

        return Scaffold(
          backgroundColor: DayFlowColors.background,
          appBar: AppBar(
            backgroundColor: DayFlowColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: const Text(
              'Notifikasi',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: DayFlowColors.ink,
              ),
            ),
            actions: [
              if (unreadCount > 0)
                TextButton(
                  onPressed: _processing ? null : () => _markAllAsRead(docs),
                  child: const Text(
                    'Baca semua',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: _buildBody(
            snapshot,
            docs,
            filteredDocs,
            unreadCount,
          ),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> filteredDocs,
    int unreadCount,
  ) {
    if (snapshot.hasError) {
      return _buildError(snapshot.error.toString());
    }

    if (!snapshot.hasData) {
      return _buildLoading();
    }

    return RefreshIndicator(
      color: DayFlowColors.primary,
      onRefresh: () async {
        await _stream.first;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _buildSummary(docs.length, unreadCount),
          const SizedBox(height: 26),
          _buildSectionHeader(),
          const SizedBox(height: 15),
          _buildFilters(unreadCount),
          const SizedBox(height: 18),
          if (filteredDocs.isEmpty)
            _buildEmptyState()
          else ...[
            ...filteredDocs.map((doc) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildNotificationCard(doc),
              );
            }),
            const SizedBox(height: 12),
            Center(
              child: Text(
                '${filteredDocs.length} notifikasi ditampilkan',
                style: TextStyle(
                  color: DayFlowColors.muted.withValues(alpha: 0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummary(int total, int unread) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: DayFlowGradients.button,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: DayFlowColors.primary.withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  unread == 0 ? 'Semua terbaca' : '$unread belum dibaca',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Tetap terhubung.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            unread == 0
                ? 'Kamu sudah membaca semua notifikasi.'
                : 'Ada $unread aktivitas yang perlu kamu lihat.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _summaryItem('Total aktivitas', '$total'),
              Container(
                width: 1,
                height: 30,
                color: Colors.white.withValues(alpha: 0.25),
                margin: const EdgeInsets.symmetric(horizontal: 22),
              ),
              _summaryItem('Belum dibaca', '$unread'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Aktivitas terbaru',
            style: TextStyle(
              color: DayFlowColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),
        Icon(
          Icons.history_rounded,
          color: DayFlowColors.muted,
          size: 18,
        ),
      ],
    );
  }

  Widget _buildFilters(int unreadCount) {
    return Row(
      children: [
        _filterChip(
          label: 'Semua',
          selected: !_unreadOnly,
          onTap: () => setState(() => _unreadOnly = false),
        ),
        const SizedBox(width: 9),
        _filterChip(
          label: 'Belum dibaca',
          selected: _unreadOnly,
          count: unreadCount,
          onTap: () => setState(() => _unreadOnly = true),
        ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    int? count,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: selected ? DayFlowColors.primary : DayFlowColors.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected ? DayFlowColors.primary : DayFlowColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : DayFlowColors.muted,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : DayFlowColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : DayFlowColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final read = data['read'] == true;
    final title = data['title']?.toString() ?? 'Notifikasi';
    final body = data['body']?.toString() ?? '';
    final type = data['type']?.toString() ?? 'info';

    final color = _colorFor(type);
    final icon = _iconFor(type);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: read ? null : () => _markAsRead(doc.id),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: DayFlowColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: read
                  ? DayFlowColors.border
                  : DayFlowColors.primary.withValues(alpha: 0.23),
              width: read ? 1 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: DayFlowColors.ink,
                              fontSize: 13,
                              height: 1.35,
                              fontWeight:
                                  read ? FontWeight.w600 : FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!read) ...[
                          const SizedBox(width: 7),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: DayFlowColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: DayFlowColors.muted,
                          fontSize: 11.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          _typeLabel(type),
                          style: TextStyle(
                            color: color,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          width: 3,
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: DayFlowColors.muted.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _formatTime(data['createdAt']),
                            style: const TextStyle(
                              color: DayFlowColors.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Opsi notifikasi',
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            size: 20,
                            color: DayFlowColors.muted,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          onSelected: (value) {
                            if (value == 'read' && !read) {
                              _markAsRead(doc.id);
                            } else if (value == 'delete') {
                              _confirmDelete(doc.id);
                            }
                          },
                          itemBuilder: (context) => [
                            if (!read)
                              const PopupMenuItem(
                                value: 'read',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.done_rounded,
                                      size: 18,
                                    ),
                                    SizedBox(width: 10),
                                    Text('Tandai dibaca'),
                                  ],
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Hapus notifikasi',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 42,
      ),
      decoration: BoxDecoration(
        color: DayFlowColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DayFlowColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: DayFlowColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _unreadOnly
                  ? Icons.done_all_rounded
                  : Icons.notifications_none_rounded,
              size: 35,
              color: DayFlowColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _unreadOnly ? 'Tidak ada yang tertunda' : 'Belum ada notifikasi',
            style: const TextStyle(
              color: DayFlowColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _unreadOnly
                ? 'Semua notifikasi sudah kamu baca. Keren!'
                : 'Aktivitas tugas, obrolan, file, dan workspace akan muncul di sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: DayFlowColors.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          if (_unreadOnly) ...[
            const SizedBox(height: 18),
            TextButton(
              onPressed: () => setState(() => _unreadOnly = false),
              child: const Text('Lihat semua notifikasi'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _skeleton(165),
        const SizedBox(height: 25),
        _skeleton(90),
        const SizedBox(height: 12),
        _skeleton(90),
        const SizedBox(height: 12),
        _skeleton(90),
      ],
    );
  }

  Widget _skeleton(double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: DayFlowColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DayFlowColors.border),
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 45,
              color: DayFlowColors.muted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Gagal memuat notifikasi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: DayFlowColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: DayFlowColors.muted,
              ),
            ),
            const SizedBox(height: 15),
            TextButton.icon(
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAsRead(String id) async {
    try {
      await _service.markAsRead(id);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui notifikasi.');
    }
  }

  Future<void> _markAllAsRead(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    if (_processing) return;

    setState(() => _processing = true);

    try {
      await _service.markAllAsRead(docs);
      if (!mounted) return;
      _showMessage('Semua notifikasi sudah dibaca.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui notifikasi.');
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _confirmDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: DayFlowColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Hapus notifikasi?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Notifikasi ini akan dihapus secara permanen.',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.delete(id);
      if (!mounted) return;
      _showMessage('Notifikasi berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus notifikasi.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Color _colorFor(String type) {
    switch (type.toLowerCase()) {
      case 'task':
        return DayFlowColors.success;
      case 'chat':
        return DayFlowColors.secondary;
      case 'workspace':
        return DayFlowColors.accent;
      case 'file':
        return DayFlowColors.info;
      default:
        return DayFlowColors.primary;
    }
  }

  IconData _iconFor(String type) {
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
        return Icons.notifications_active_outlined;
    }
  }

  String _typeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'task':
        return 'TUGAS';
      case 'chat':
        return 'OBROLAN';
      case 'workspace':
        return 'WORKSPACE';
      case 'file':
        return 'FILE';
      default:
        return 'INFORMASI';
    }
  }

  String _formatTime(dynamic value) {
    if (value == null) return 'Waktu tidak tersedia';

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Waktu tidak tersedia';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.isNegative) return 'Baru saja';
    if (difference.inSeconds < 60) return 'Baru saja';
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit lalu';
    }
    if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    }
    if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
