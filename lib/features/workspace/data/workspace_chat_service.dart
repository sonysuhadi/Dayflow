
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkspaceChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Kamu belum login.');
    }
    return user.uid;
  }

  String get _senderName {
    final user = _auth.currentUser!;
    return user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : user.email?.split('@').first ?? 'User';
  }

  CollectionReference<Map<String, dynamic>> _messages(
    String workspaceId,
  ) {
    return _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('messages');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(
    String workspaceId,
  ) {
    return _messages(workspaceId)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> sendMessage({
    required String workspaceId,
    required String text,
  }) async {
    final message = text.trim();

    if (message.isEmpty) return;

    await _messages(workspaceId).add({
      'text': message,
      'senderId': _uid,
      'senderName': _senderName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessage({
    required String workspaceId,
    required String messageId,
  }) async {
    final reference = _messages(workspaceId).doc(messageId);
    final snapshot = await reference.get();

    if (!snapshot.exists) {
      throw Exception('Pesan tidak ditemukan.');
    }

    if (snapshot.data()?['senderId'] != _uid) {
      throw Exception('Kamu hanya dapat menghapus pesan sendiri.');
    }

    await reference.delete();
  }
}
