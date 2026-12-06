import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? get _collection {
    final uid = _uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('notifications');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchNotifications() {
    final collection = _collection;
    if (collection == null) return const Stream.empty();

    return collection
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  Future<void> createOnce({
    required String id,
    required String title,
    required String body,
    required String type,
  }) async {
    final collection = _collection;
    if (collection == null) return;

    final reference = collection.doc(id);
    final snapshot = await reference.get();

    if (snapshot.exists) return;

    await reference.set({
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAsRead(String id) async {
    await _collection?.doc(id).update({'read': true});
  }

  /// Menandai notifikasi obrolan milik [chatId] sebagai sudah dibaca.
  Future<void> markChatNotificationsRead(String chatId) async {
    final collection = _collection;
    if (collection == null) return;

    final prefix = 'chat_${chatId}_';
    final snapshot =
        await collection.orderBy('createdAt', descending: true).limit(50).get();

    final batch = _firestore.batch();
    var hasUpdates = false;

    for (final doc in snapshot.docs) {
      if (!doc.id.startsWith(prefix)) continue;
      if (doc.data()['read'] == true) continue;

      batch.update(doc.reference, {'read': true});
      hasUpdates = true;
    }

    if (hasUpdates) await batch.commit();
  }

  Future<void> markAllAsRead(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> notifications,
  ) async {
    final collection = _collection;
    if (collection == null) return;

    final batch = _firestore.batch();
    for (final notification in notifications) {
      if (notification.data()['read'] != true) {
        batch.update(notification.reference, {'read': true});
      }
    }
    await batch.commit();
  }

  Future<void> delete(String id) async {
    await _collection?.doc(id).delete();
  }
}
