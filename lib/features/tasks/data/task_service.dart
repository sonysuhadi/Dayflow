import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TaskService {
  TaskService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Silakan login terlebih dahulu.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('users').doc(_uid).collection('tasks');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTasks() =>
      _tasks.orderBy('createdAt', descending: true).snapshots();

  Future<void> addTask({
    required String title,
    String description = '',
    String category = 'Personal',
    String priority = 'Medium',
    DateTime? dueDate,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw ArgumentError('Judul tugas wajib diisi.');
    await _tasks.add({
      'title': cleanTitle,
      'description': description.trim(),
      'category': category,
      'priority': priority,
      'isCompleted': false,
      'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTask(String id, Map<String, dynamic> changes) async {
    await _tasks
        .doc(id)
        .update({...changes, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> setCompleted(String id, bool completed) =>
      updateTask(id, {'isCompleted': completed});

  Future<void> deleteTask(String id) => _tasks.doc(id).delete();
}
