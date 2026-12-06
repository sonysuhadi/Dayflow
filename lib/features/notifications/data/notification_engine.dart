import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';

/// Membuat notifikasi dalam aplikasi untuk obrolan baru dan tenggat tugas.
///
/// Notifikasi hanya bisa dibuat saat aplikasi sedang berjalan. Untuk push
/// notification ketika aplikasi tertutup, diperlukan FCM dan backend.
class NotificationEngine {
  NotificationEngine({NotificationService? service})
      : _service = service ?? NotificationService();

  final NotificationService _service;

  /// Ruang obrolan yang sedang dibuka, supaya pesan yang sedang dibaca
  /// tidak memunculkan notifikasi baru.
  static String? activeChatId;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatSubscription;
  Timer? _deadlineTimer;

  String? _uid;
  final Set<String> _handledMessages = <String>{};

  void start() {
    stop();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _uid = uid;

    _chatSubscription = FirebaseFirestore.instance
        .collection('chats')
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .listen(
      _onChatsChanged,
      onError: (Object error) {
        debugPrint('CHAT NOTIFICATION ERROR: $error');
      },
    );

    unawaited(_checkDeadlines());

    _deadlineTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(_checkDeadlines()),
    );
  }

  void stop() {
    _chatSubscription?.cancel();
    _chatSubscription = null;

    _deadlineTimer?.cancel();
    _deadlineTimer = null;

    _handledMessages.clear();
    _uid = null;
  }

  // ======================================================
  // CHAT NOTIFICATIONS
  // ======================================================

  void _onChatsChanged(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    for (final change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.removed) continue;

      if (change.doc.id == activeChatId) continue;

      final data = change.doc.data();
      if (data == null) continue;

      if (data['lastSenderId'] == _uid) continue;
      if ((data['lastMessage']?.toString() ?? '').isEmpty) continue;

      unawaited(_notifyChat(change.doc.id, data));
    }
  }

  Future<void> _notifyChat(
    String chatId,
    Map<String, dynamic> chatData,
  ) async {
    try {
      final uid = _uid;
      if (uid == null) return;
      if (activeChatId == chatId) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return;

      final messageDoc = snapshot.docs.first;
      final message = messageDoc.data();

      if (message['senderId'] == uid) return;

      final readBy = List<String>.from(message['readBy'] ?? []);
      if (readBy.contains(uid)) return;

      if (!_handledMessages.add(messageDoc.id)) return;

      final sender = message['senderName']?.toString().trim().isNotEmpty == true
          ? message['senderName'].toString().trim()
          : 'Seseorang';

      final isGroup = chatData['type'] == 'group';
      final groupTitle = chatData['title']?.toString() ?? 'Grup';

      await _service.createOnce(
        id: 'chat_${chatId}_${messageDoc.id}',
        title: isGroup ? '$groupTitle • $sender' : '$sender mengirim pesan',
        body: _messagePreview(message),
        type: 'chat',
      );
    } catch (error) {
      debugPrint('CHAT NOTIFICATION ERROR: $error');
    }
  }

  String _messagePreview(Map<String, dynamic> message) {
    final type = message['type']?.toString();

    if (type == 'image') {
      return '📷 Mengirim foto';
    }

    if (type == 'file') {
      final name = message['fileName']?.toString() ?? 'file';
      return '📎 Mengirim file: $name';
    }

    final text = (message['text']?.toString() ?? '').trim();
    if (text.isEmpty) return 'Pesan baru';

    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  // ======================================================
  // DEADLINE NOTIFICATIONS
  // ======================================================

  Future<void> _checkDeadlines() async {
    final uid = _uid;
    if (uid == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .get();

      final now = DateTime.now();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        if (data['isCompleted'] == true) continue;

        final timestamp = data['dueDate'];
        if (timestamp is! Timestamp) continue;

        final raw = timestamp.toDate();
        final hasTime = raw.hour != 0 || raw.minute != 0;
        final due =
            hasTime ? raw : DateTime(raw.year, raw.month, raw.day, 23, 59);

        final difference = due.difference(now);

        // Abaikan tenggat yang masih jauh atau sudah lewat lebih dari sehari.
        if (difference > const Duration(hours: 24)) continue;
        if (difference < const Duration(hours: -24)) continue;

        final title = data['title']?.toString().trim().isNotEmpty == true
            ? data['title'].toString().trim()
            : 'Tugas';

        final baseId = 'deadline_${doc.id}_${due.millisecondsSinceEpoch}';

        if (difference.inMinutes <= 30) {
          final overdue = difference.isNegative;

          await _service.createOnce(
            id: '${baseId}_due',
            title:
                '${overdue ? 'Tenggat terlewat' : 'Tenggat sekarang'}: $title',
            body: overdue
                ? 'Tenggat sudah terlewat (${_formatDateTime(due, hasTime)}).'
                : 'Jatuh tempo ${hasTime ? 'pukul ${_formatTime(due)}' : 'hari ini'}.',
            type: 'task',
          );
        } else {
          await _service.createOnce(
            id: '${baseId}_soon',
            title: 'Tenggat: $title',
            body: 'Jatuh tempo ${_relativeDeadline(due, now, hasTime)}.',
            type: 'task',
          );
        }
      }
    } catch (error) {
      debugPrint('DEADLINE NOTIFICATION ERROR: $error');
    }
  }

  String _relativeDeadline(DateTime due, DateTime now, bool hasTime) {
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final dayDifference = dueDay.difference(today).inDays;
    final timeSuffix = hasTime ? ' pukul ${_formatTime(due)}' : '';

    if (dayDifference == 0) return 'hari ini$timeSuffix';
    if (dayDifference == 1) return 'besok$timeSuffix';

    return '${due.day} ${_months[due.month - 1]} ${due.year}$timeSuffix';
  }

  String _formatDateTime(DateTime date, bool hasTime) {
    final day = '${date.day} ${_months[date.month - 1]} ${date.year}';

    return hasTime ? '$day pukul ${_formatTime(date)}' : day;
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static const List<String> _months = [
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
}
