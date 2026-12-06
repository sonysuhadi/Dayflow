import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mime/mime.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'public_profile_service.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String _bucketName = 'dayflow-files';

  String get uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu belum login.');
    }

    return user.uid;
  }

  String get currentName {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu belum login.');
    }

    if (user.displayName?.trim().isNotEmpty == true) {
      return user.displayName!.trim();
    }

    return user.email?.split('@').first ?? 'User';
  }

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  DocumentReference<Map<String, dynamic>> _chat(String chatId) =>
      _chats.doc(chatId);

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _chat(chatId).collection('messages');

  CollectionReference<Map<String, dynamic>> _typing(String chatId) =>
      _chat(chatId).collection('typing');

  // ======================================================
  // AUTHENTICATION
  // ======================================================

  Future<void> _refreshSupabaseAuthToken() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu belum login.');
    }

    // Refresh token Firebase
    await user.getIdToken(true);
  }

  // ======================================================
  // CONVERSATIONS
  // ======================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getConversations() {
    return _chats
        .where('memberIds', arrayContains: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(
    String chatId,
  ) {
    return _messages(chatId).orderBy('createdAt').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTypingUsers(
    String chatId,
  ) {
    return _typing(chatId).where('isTyping', isEqualTo: true).snapshots();
  }

  // ======================================================
  // FIND USER
  // ======================================================

  Future<Map<String, dynamic>> findUser(String identifier) async {
    final input = identifier.trim();

    if (input.isEmpty) {
      throw Exception('Masukkan email, username, atau nomor HP.');
    }

    final profiles = _db.collection('publicProfiles');
    Query<Map<String, dynamic>> query;

    if (input.contains('@')) {
      query = profiles.where(
        'email',
        isEqualTo: input.toLowerCase(),
      );
    } else if (RegExp(r'^[+0-9\s\-()]+$').hasMatch(input)) {
      query = profiles.where(
        'phoneNumber',
        isEqualTo: PublicProfileService.normalizePhone(input),
      );
    } else {
      final username = input.startsWith('@') ? input.substring(1) : input;

      query = profiles.where(
        'usernameLower',
        isEqualTo: username.toLowerCase(),
      );
    }

    final result = await query.limit(1).get();

    if (result.docs.isEmpty) {
      throw Exception('Pengguna tidak ditemukan.');
    }

    final doc = result.docs.first;
    final data = doc.data();

    return {
      'uid': doc.id,
      'name': data['name'] ?? 'User',
      'email': data['email'] ?? '',
    };
  }

  // ======================================================
  // CREATE DIRECT CHAT
  // ======================================================

  Future<String> createDirectChat(String identifier) async {
    final target = await findUser(identifier);
    final targetId = target['uid'] as String;

    if (targetId == uid) {
      throw Exception('Kamu tidak bisa chat dengan diri sendiri.');
    }

    final members = [uid, targetId]..sort();
    final chatId = 'dm_${members.join('_')}';
    final reference = _chat(chatId);

    final snapshot = await reference.get();

    if (!snapshot.exists) {
      await reference.set({
        'type': 'direct',
        'memberIds': members,
        'memberNames': {
          uid: currentName,
          targetId: target['name'],
        },
        'lastMessage': '',
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  // ======================================================
  // CREATE GROUP CHAT
  // ======================================================

  Future<String> createGroupChat({
    required String name,
    required List<String> emails,
  }) async {
    final groupName = name.trim();

    if (groupName.isEmpty) {
      throw Exception('Nama grup wajib diisi.');
    }

    if (emails.isEmpty) {
      throw Exception('Tambahkan minimal satu anggota.');
    }

    final members = <String, String>{
      uid: currentName,
    };

    for (final identifier in emails) {
      if (identifier.trim().isEmpty) continue;

      final user = await findUser(identifier);
      final userId = user['uid'] as String;

      if (userId != uid) {
        members[userId] = user['name'] as String;
      }
    }

    if (members.length < 2) {
      throw Exception('Grup harus memiliki minimal dua anggota.');
    }

    final reference = _chats.doc();

    await reference.set({
      'type': 'group',
      'title': groupName,
      'memberIds': members.keys.toList(),
      'memberNames': members,
      'lastMessage': '',
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return reference.id;
  }

  // ======================================================
  // SEND TEXT MESSAGE
  // ======================================================

  Future<void> sendMessage({
    required String chatId,
    required String text,
    Map<String, dynamic>? replyTo,
  }) async {
    final message = text.trim();

    if (message.isEmpty) return;

    await _sendMessageData(
      chatId: chatId,
      data: {
        'type': 'text',
        'text': message,
        if (replyTo != null) 'replyTo': replyTo,
      },
      lastMessage: message,
    );
  }

  // ======================================================
  // SEND ATTACHMENT - SUPABASE STORAGE
  // ======================================================

  Future<void> sendAttachment({
    required String chatId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required bool isImage,
  }) async {
    if (bytes.isEmpty) {
      throw Exception('File kosong.');
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu belum login.');
    }

    // Refresh token sebelum mengakses Supabase Storage.
    await _refreshSupabaseAuthToken();

    final safeName = fileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final contentType =
        mimeType.isNotEmpty ? mimeType : 'application/octet-stream';

    final path = '${user.uid}/$chatId/${isImage ? 'images' : 'files'}/'
        '${DateTime.now().millisecondsSinceEpoch}_$safeName';

    debugPrint('========== SUPABASE UPLOAD ==========');
    debugPrint('UID: ${user.uid}');
    debugPrint('BUCKET: $_bucketName');
    debugPrint('PATH: $path');
    debugPrint('CONTENT TYPE: $contentType');
    debugPrint('FILE SIZE: ${bytes.length} bytes');

    try {
      await _supabase.storage.from(_bucketName).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: false,
            ),
          );

      debugPrint('SUPABASE UPLOAD SUCCESS: $path');
    } catch (error, stackTrace) {
      debugPrint('SUPABASE UPLOAD ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }

    try {
      await _sendMessageData(
        chatId: chatId,
        data: {
          'type': isImage ? 'image' : 'file',
          'text': '',
          'filePath': path,
          'fileName': safeName,
          'mimeType': contentType,
          'fileSize': bytes.length,
        },
        lastMessage: isImage ? '📷 Foto' : '📎 $safeName',
      );

      debugPrint('FIRESTORE ATTACHMENT MESSAGE SUCCESS');
    } catch (error) {
      debugPrint('FIRESTORE MESSAGE ERROR: $error');

      // Hapus file jika pesan gagal disimpan.
      try {
        await _supabase.storage.from(_bucketName).remove([path]);

        debugPrint('UPLOAD CLEANUP SUCCESS');
      } catch (cleanupError) {
        debugPrint('UPLOAD CLEANUP ERROR: $cleanupError');
      }

      rethrow;
    }
  }

  // ======================================================
  // GET ATTACHMENT URL
  // ======================================================

  Future<String> getAttachmentUrl(String path) async {
    final cleanPath = path.trim().replaceAll('\n', '').replaceAll('\r', '');

    if (cleanPath.isEmpty) {
      throw Exception('Path lampiran kosong.');
    }

    final url = _supabase.storage.from(_bucketName).getPublicUrl(cleanPath);

    debugPrint('ATTACHMENT PATH: [$cleanPath]');
    debugPrint('ATTACHMENT URL: [$url]');

    return url;
  }

  // ======================================================
  // EDIT MESSAGE
  // ======================================================

  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String text,
  }) async {
    final message = text.trim();

    if (message.isEmpty) {
      throw Exception('Pesan tidak boleh kosong.');
    }

    final reference = _messages(chatId).doc(messageId);
    final snapshot = await reference.get();

    if (!snapshot.exists) {
      throw Exception('Pesan tidak ditemukan.');
    }

    final data = snapshot.data()!;

    if (data['senderId'] != uid) {
      throw Exception('Kamu hanya bisa mengedit pesan sendiri.');
    }

    if (data['type'] != 'text') {
      throw Exception('Hanya pesan teks yang bisa diedit.');
    }

    await reference.update({
      'text': message,
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  // ======================================================
  // DELETE MESSAGE
  // ======================================================

  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    final reference = _messages(chatId).doc(messageId);
    final snapshot = await reference.get();

    if (!snapshot.exists) return;

    final data = snapshot.data()!;

    if (data['senderId'] != uid) {
      throw Exception('Kamu hanya bisa menghapus pesan sendiri.');
    }

    final path = data['filePath']?.toString();

    await reference.delete();

    if (path != null && path.isNotEmpty) {
      try {
        await _supabase.storage.from(_bucketName).remove([path]);
      } catch (error) {
        debugPrint('DELETE STORAGE ERROR: $error');
      }
    }
  }

  // ======================================================
  // READ RECEIPT
  // ======================================================

  Future<void> markMessageRead({
    required String chatId,
    required String messageId,
  }) async {
    await _messages(chatId).doc(messageId).update({
      'readBy': FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> markMessagesRead(
    String chatId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> messages,
  ) async {
    final batch = _db.batch();
    var hasUpdates = false;

    for (final message in messages) {
      final data = message.data();

      if (data['senderId'] == uid) continue;

      final readBy = List<String>.from(data['readBy'] ?? []);

      if (!readBy.contains(uid)) {
        batch.update(message.reference, {
          'readBy': FieldValue.arrayUnion([uid]),
        });

        hasUpdates = true;
      }
    }

    if (hasUpdates) {
      await batch.commit();
    }
  }

  // ======================================================
  // TYPING INDICATOR
  // ======================================================

  Future<void> setTyping(String chatId, bool isTyping) async {
    await _typing(chatId).doc(uid).set({
      'uid': uid,
      'name': currentName,
      'isTyping': isTyping,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ======================================================
  // INTERNAL SEND MESSAGE
  // ======================================================

  Future<void> _sendMessageData({
    required String chatId,
    required Map<String, dynamic> data,
    required String lastMessage,
  }) async {
    final chatReference = _chat(chatId);
    final messageReference = _messages(chatId).doc();

    final batch = _db.batch();

    batch.set(messageReference, {
      ...data,
      'senderId': uid,
      'senderName': currentName,
      'createdAt': FieldValue.serverTimestamp(),
      'readBy': [uid],
    });

    batch.update(chatReference, {
      'lastMessage': lastMessage,
      'lastSenderId': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ======================================================
  // MIME TYPE
  // ======================================================

  String detectMimeType(String fileName) {
    return lookupMimeType(fileName) ?? 'application/octet-stream';
  }
}
